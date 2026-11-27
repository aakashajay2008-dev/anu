-- NET Literature Hub | Migration 0002 | Role helpers + Row Level Security
-- Model:
--   * anon/authenticated read PUBLISHED content only
--   * students read/write only their own rows
--   * admin/editor (via user_roles) write content
--   * answer keys and attempt scoring are reachable only through SECURITY DEFINER RPCs (0003)

-- ---------------------------------------------------------------------------
-- Role helpers (SECURITY DEFINER so they can read user_roles despite RLS)
-- ---------------------------------------------------------------------------
create or replace function public.has_role(r app_role) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.user_roles where user_id = auth.uid() and role = r)
$$;

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.user_roles
                 where user_id = auth.uid() and role in ('admin', 'editor'))
$$;

revoke all on function public.has_role(app_role) from public;
revoke all on function public.is_staff() from public;
grant execute on function public.has_role(app_role) to anon, authenticated;
grant execute on function public.is_staff() to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Enable RLS everywhere (deny by default)
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'profiles','user_roles','syllabus_sources','syllabus_nodes','lessons','lesson_sections','flashcards',
    'lesson_sources','lesson_revisions','authors','movements','critics','theorists','works','concepts','terms',
    'relations','exam_sessions','exam_settings','questions','question_options','question_keys','tests',
    'test_questions','test_attempts','attempt_answers','bookmarks','notes','progress','study_plans','error_reports'
  ] loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Always-public reference data (syllabus structure is public so gaps are visible honestly)
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['syllabus_sources','syllabus_nodes','exam_sessions','exam_settings','relations'] loop
    execute format('create policy "public read %1$s" on public.%1$I for select to anon, authenticated using (true)', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Published-only content
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['lessons','authors','movements','critics','theorists','works','concepts','terms','questions','tests'] loop
    execute format('create policy "public read published %1$s" on public.%1$I for select to anon, authenticated
                    using (is_published or public.is_staff())', t);
  end loop;
end $$;

-- Child tables inherit visibility from their parent (the subquery is itself subject to RLS).
create policy "read sections of visible lessons" on public.lesson_sections for select to anon, authenticated
  using (exists (select 1 from public.lessons l where l.id = lesson_id));
create policy "read flashcards of visible lessons" on public.flashcards for select to anon, authenticated
  using (exists (select 1 from public.lessons l where l.id = lesson_id));
create policy "read sources of visible lessons" on public.lesson_sources for select to anon, authenticated
  using (exists (select 1 from public.lessons l where l.id = lesson_id));
create policy "read options of visible questions" on public.question_options for select to anon, authenticated
  using (exists (select 1 from public.questions q where q.id = question_id));
create policy "read questions of visible tests" on public.test_questions for select to anon, authenticated
  using (exists (select 1 from public.tests t where t.id = test_id));

-- ---------------------------------------------------------------------------
-- Staff write access (admin or editor)
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'syllabus_sources','syllabus_nodes','lessons','lesson_sections','flashcards','lesson_sources',
    'authors','movements','critics','theorists','works','concepts','terms','relations','exam_sessions',
    'questions','question_options','tests','test_questions'
  ] loop
    execute format('create policy "staff write %1$s" on public.%1$I for all to authenticated
                    using (public.is_staff()) with check (public.is_staff())', t);
  end loop;
end $$;

-- Answer keys: staff only. No policy for anyone else = no access.
create policy "staff manage question_keys" on public.question_keys for all to authenticated
  using (public.is_staff()) with check (public.is_staff());

-- Revision history: staff read (rows are written by a SECURITY DEFINER trigger).
create policy "staff read lesson_revisions" on public.lesson_revisions for select to authenticated
  using (public.is_staff());

-- Marking rules: admin only.
create policy "admin write exam_settings" on public.exam_settings for all to authenticated
  using (public.has_role('admin')) with check (public.has_role('admin'));

-- ---------------------------------------------------------------------------
-- Roles: users can see their own; ONLY admins can grant/revoke. No self-assignment path exists.
-- Bootstrap the first admin from the Supabase SQL editor (see SETUP.md).
-- ---------------------------------------------------------------------------
create policy "read own roles" on public.user_roles for select to authenticated
  using (user_id = auth.uid());
create policy "admin manage roles" on public.user_roles for all to authenticated
  using (public.has_role('admin')) with check (public.has_role('admin'));

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------
create policy "read own profile" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_staff());
create policy "update own profile" on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- ---------------------------------------------------------------------------
-- Personal study data: strictly own rows
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['bookmarks','notes','progress','study_plans'] loop
    execute format('create policy "own rows %1$s" on public.%1$I for all to authenticated
                    using (user_id = auth.uid()) with check (user_id = auth.uid())', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Attempts: read-only for the owner. Writes happen ONLY inside RPCs (so scores cannot be forged).
-- ---------------------------------------------------------------------------
create policy "read own attempts" on public.test_attempts for select to authenticated
  using (user_id = auth.uid());
create policy "read own attempt answers" on public.attempt_answers for select to authenticated
  using (exists (select 1 from public.test_attempts a where a.id = attempt_id and a.user_id = auth.uid()));

revoke insert, update, delete on public.test_attempts   from anon, authenticated;
revoke insert, update, delete on public.attempt_answers from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Error reports: anyone may report; length-limited; only staff triage
-- ---------------------------------------------------------------------------
create policy "anyone can report errors" on public.error_reports for insert to anon, authenticated
  with check (
    (user_id is null or user_id = auth.uid())
    and status = 'open'
    and length(message) between 5 and 2000);
create policy "read own or staff reports" on public.error_reports for select to authenticated
  using (user_id = auth.uid() or public.is_staff());
create policy "staff update reports" on public.error_reports for update to authenticated
  using (public.is_staff()) with check (public.is_staff());
create policy "staff delete reports" on public.error_reports for delete to authenticated
  using (public.is_staff());

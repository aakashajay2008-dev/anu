-- NET Literature Hub | Migration 0003 | Syllabus helpers, honest completion views,
-- global search, server-side scoring RPCs, weak-topic report, lesson revision history.

-- ---------------------------------------------------------------------------
-- Syllabus tree helpers
-- ---------------------------------------------------------------------------
create or replace function public.syllabus_descendants(p_node uuid) returns setof uuid
language sql stable as $$
  with recursive t as (
    select id from public.syllabus_nodes where id = p_node
    union all
    select n.id from public.syllabus_nodes n join t on n.parent_id = t.id)
  select id from t
$$;

-- Top-level unit (depth 0 ancestor) of any node; used for per-unit analytics.
create or replace function public.syllabus_unit_of(p_node uuid) returns uuid
language sql stable as $$
  with recursive up as (
    select id, parent_id from public.syllabus_nodes where id = p_node
    union all
    select n.id, n.parent_id from public.syllabus_nodes n join up on n.id = up.parent_id)
  select id from up where parent_id is null
$$;

-- ---------------------------------------------------------------------------
-- Honest completion views (security_invoker: the caller's RLS applies)
-- A node's status is the BEST status among its lessons, or not_started if it has none.
-- ---------------------------------------------------------------------------
create or replace view public.syllabus_node_coverage with (security_invoker = true) as
select
  n.id, n.paper, n.code, n.title, n.parent_id, n.depth, n.sort_order, n.is_sample,
  not exists (select 1 from public.syllabus_nodes c where c.parent_id = n.id) as is_leaf,
  coalesce((select max(l.status) from public.lessons l where l.syllabus_node_id = n.id),
           'not_started'::content_status)                                       as content_status,
  (select count(*) from public.lessons l where l.syllabus_node_id = n.id)        as lesson_count,
  (select count(*) from public.questions q
     where q.syllabus_node_id = n.id and q.is_published)                         as question_count,
  (select count(*) from public.questions q
     where q.syllabus_node_id = n.id and q.is_published
       and q.category = 'verified_official')                                     as official_pyq_count
from public.syllabus_nodes n;

-- Flags: no lesson, or fewer than 5 published questions (threshold documented here on purpose).
create or replace view public.syllabus_gaps with (security_invoker = true) as
select c.*,
       (c.lesson_count = 0)       as flag_no_lesson,
       (c.question_count < 5)     as flag_low_questions
from public.syllabus_node_coverage c
where c.is_leaf and not c.is_sample and (c.lesson_count = 0 or c.question_count < 5);

-- Per-paper progress over LEAF topics only. "Complete" = verified or published.
-- Never rounds up: an empty or pending syllabus can never show 100%.
create or replace view public.syllabus_progress_summary with (security_invoker = true) as
select
  paper,
  count(*)                                                     as total_topics,
  count(*) filter (where content_status = 'not_started')       as not_started,
  count(*) filter (where content_status = 'drafted')           as drafted,
  count(*) filter (where content_status = 'verified')          as verified,
  count(*) filter (where content_status = 'published')         as published,
  case when count(*) = 0 then 0
       else round(100.0 * count(*) filter (where content_status in ('verified', 'published')) / count(*), 1)
  end                                                          as pct_verified_or_published,
  case when count(*) = 0 then 0
       else round(100.0 * count(*) filter (where content_status <> 'not_started') / count(*), 1)
  end                                                          as pct_started
from public.syllabus_node_coverage
where is_leaf and not is_sample
group by paper;

-- ---------------------------------------------------------------------------
-- Global search (SECURITY INVOKER: anon only ever sees published rows)
-- ---------------------------------------------------------------------------
create or replace function public.global_search(
  p_query text,
  p_types text[] default null,
  p_limit int default 20
) returns table (
  entity_type text, entity_id uuid, title text, snippet text, url_path text, badge text, rank real
)
language plpgsql stable as $$
declare
  q tsquery;
  lim int := greatest(1, least(coalesce(p_limit, 20), 50));
  s  text := trim(coalesce(p_query, ''));
begin
  if length(s) < 2 then return; end if;
  q := websearch_to_tsquery('english', s);

  return query
  select * from (
    select 'lesson'::text, l.id, l.title, left(coalesce(l.summary, ''), 200),
           '/lessons/' || l.slug,
           case when l.is_sample then 'Sample lesson'
                when l.status in ('verified', 'published') then 'Lesson'
                else 'Lesson (draft, unverified)' end,
           greatest(ts_rank(l.search_tsv, q), similarity(l.title, s))::real
    from public.lessons l
    where (p_types is null or 'lesson' = any(p_types))
      and (l.search_tsv @@ q or l.title % s
           or exists (select 1 from public.lesson_sections ls where ls.lesson_id = l.id and ls.search_tsv @@ q))

    union all
    select 'question', qn.id, left(qn.question_text, 120), '',
           '/pyq/' || qn.id,
           case qn.category when 'verified_official' then 'Verified official PYQ'
                            when 'reconstructed'     then 'Reconstructed PYQ (unverified)'
                            else 'Practice question' end,
           ts_rank(qn.search_tsv, q)
    from public.questions qn
    where (p_types is null or 'question' = any(p_types)) and qn.search_tsv @@ q

    union all
    select 'author', a.id, a.name, left(coalesce(a.bio_md, ''), 200), '/database/authors/' || a.slug, 'Author',
           greatest(ts_rank(a.search_tsv, q), similarity(a.name, s))::real
    from public.authors a
    where (p_types is null or 'author' = any(p_types)) and (a.search_tsv @@ q or a.name % s)

    union all
    select 'work', w.id, w.title, left(coalesce(w.summary_md, ''), 200), '/database/works/' || w.slug,
           coalesce(initcap(w.genre), 'Work'),
           greatest(ts_rank(w.search_tsv, q), similarity(w.title, s))::real
    from public.works w
    where (p_types is null or 'work' = any(p_types)) and (w.search_tsv @@ q or w.title % s)

    union all
    select 'critic', c.id, c.name, left(coalesce(c.bio_md, ''), 200), '/database/critics/' || c.slug, 'Critic',
           greatest(ts_rank(c.search_tsv, q), similarity(c.name, s))::real
    from public.critics c
    where (p_types is null or 'critic' = any(p_types)) and (c.search_tsv @@ q or c.name % s)

    union all
    select 'theorist', t.id, t.name, left(coalesce(t.bio_md, ''), 200), '/database/theorists/' || t.slug, 'Theorist',
           greatest(ts_rank(t.search_tsv, q), similarity(t.name, s))::real
    from public.theorists t
    where (p_types is null or 'theorist' = any(p_types)) and (t.search_tsv @@ q or t.name % s)

    union all
    select 'concept', k.id, k.name, left(coalesce(k.definition_md, ''), 200), '/database/concepts/' || k.slug, 'Concept',
           greatest(ts_rank(k.search_tsv, q), similarity(k.name, s))::real
    from public.concepts k
    where (p_types is null or 'concept' = any(p_types)) and (k.search_tsv @@ q or k.name % s)

    union all
    select 'term', m.id, m.term, left(coalesce(m.definition_md, ''), 200), '/database/terms/' || m.slug, 'Term',
           greatest(ts_rank(m.search_tsv, q), similarity(m.term, s))::real
    from public.terms m
    where (p_types is null or 'term' = any(p_types)) and (m.search_tsv @@ q or m.term % s)
  ) r
  order by 7 desc
  limit lim;
end $$;

grant execute on function public.global_search(text, text[], int) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Lesson revision history
-- ---------------------------------------------------------------------------
create or replace function public.snapshot_lesson() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.lesson_revisions (lesson_id, snapshot, edited_by)
  values (old.id, to_jsonb(old), auth.uid());
  return new;
end $$;
create trigger lessons_snapshot before update on public.lessons
  for each row execute function public.snapshot_lesson();

-- ---------------------------------------------------------------------------
-- Answers for untimed practice (guests included).
-- Honest limitation: anyone can call this per question, so it protects against casual
-- peeking in timed attempts (which score server-side), not against deliberate scraping.
-- ---------------------------------------------------------------------------
create or replace function public.reveal_answer(p_question_id uuid)
returns table (correct_label char(1), explanation text, option_explanations jsonb)
language sql stable security definer set search_path = public as $$
  select k.correct_label, k.explanation, k.option_explanations
  from public.question_keys k
  join public.questions q on q.id = k.question_id
  where k.question_id = p_question_id and q.is_published
$$;
revoke all on function public.reveal_answer(uuid) from public;
grant execute on function public.reveal_answer(uuid) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Attempt engine (all writes happen here, never directly from the client)
-- ---------------------------------------------------------------------------
create or replace function public.start_attempt(
  p_test_id uuid default null,
  p_paper   paper_code default null,
  p_node_id uuid default null,
  p_count   int default 10
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_uid      uuid := auth.uid();
  v_paper    paper_code;
  v_duration int;
  v_node     uuid := p_node_id;
  v_qids     uuid[];
  v_attempt  uuid;
  v_settings jsonb;
begin
  if v_uid is null then
    raise exception 'Sign in to save attempts' using errcode = '28000';
  end if;

  if p_test_id is not null then
    select t.paper, t.duration_minutes, t.syllabus_node_id into v_paper, v_duration, v_node
    from tests t where t.id = p_test_id and t.is_published;
    if v_paper is null then raise exception 'Test not found or not published'; end if;

    select array_agg(tq.question_id order by tq.position) into v_qids
    from test_questions tq join questions q on q.id = tq.question_id and q.is_published
    where tq.test_id = p_test_id;
  else
    if p_paper is null then raise exception 'p_paper is required for practice attempts'; end if;
    v_paper := p_paper;
    select array_agg(id) into v_qids from (
      select q.id from questions q
      where q.is_published and q.paper = p_paper
        and (p_node_id is null or q.syllabus_node_id in (select syllabus_descendants(p_node_id)))
      order by random()
      limit greatest(1, least(coalesce(p_count, 10), 100))) s;
  end if;

  if v_qids is null or cardinality(v_qids) = 0 then
    raise exception 'No published questions available for this selection';
  end if;

  select to_jsonb(es) - 'paper' - 'updated_at' into v_settings from exam_settings es where es.paper = v_paper;

  insert into test_attempts (user_id, test_id, paper, syllabus_node_id, duration_limit_seconds, settings_snapshot)
  values (v_uid, p_test_id, v_paper, v_node, v_duration * 60, coalesce(v_settings, '{}'::jsonb))
  returning id into v_attempt;

  insert into attempt_answers (attempt_id, question_id, position)
  select v_attempt, qid, ord from unnest(v_qids) with ordinality as t(qid, ord);

  return v_attempt;
end $$;

create or replace function public.save_answer(
  p_attempt_id  uuid,
  p_question_id uuid,
  p_label       char(1) default null,
  p_marked      boolean default false,
  p_time_spent  int default 0
) returns void
language plpgsql security definer set search_path = public as $$
declare v_rows int;
begin
  if p_label is not null and p_label not in ('A', 'B', 'C', 'D') then
    raise exception 'Invalid option label';
  end if;

  update attempt_answers aa
     set selected_label = p_label,
         marked_for_review = coalesce(p_marked, false),
         time_spent_seconds = greatest(0, least(coalesce(p_time_spent, 0), 36000))
    from test_attempts ta
   where ta.id = aa.attempt_id and ta.user_id = auth.uid() and ta.submitted_at is null
     and aa.attempt_id = p_attempt_id and aa.question_id = p_question_id
     -- timer enforced on the server (60 s grace for network lag)
     and (ta.duration_limit_seconds is null
          or now() <= ta.started_at + make_interval(secs => ta.duration_limit_seconds + 60));

  get diagnostics v_rows = row_count;
  if v_rows = 0 then
    raise exception 'Answer rejected: attempt not found, already submitted, or time expired';
  end if;
end $$;

create or replace function public.get_attempt_result(p_attempt_id uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_att test_attempts%rowtype; v_result jsonb;
begin
  select * into v_att from test_attempts where id = p_attempt_id and user_id = auth.uid();
  if not found then raise exception 'Attempt not found'; end if;
  if v_att.submitted_at is null then raise exception 'Submit the attempt before viewing results'; end if;

  select jsonb_build_object(
    'attempt_id',  v_att.id, 'paper', v_att.paper,
    'score',       v_att.score, 'max_score', v_att.max_score,
    'correct',     v_att.correct_count, 'wrong', v_att.wrong_count, 'unanswered', v_att.unanswered_count,
    'accuracy_pct', case when v_att.correct_count + v_att.wrong_count = 0 then null
                         else round(100.0 * v_att.correct_count / (v_att.correct_count + v_att.wrong_count), 1) end,
    'total_time_seconds', (select coalesce(sum(time_spent_seconds), 0) from attempt_answers where attempt_id = p_attempt_id),
    'rules_confirmed', coalesce((v_att.settings_snapshot->>'is_confirmed')::boolean, false),
    'questions', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'position', aa.position, 'question_id', aa.question_id, 'question_text', q.question_text,
        'category', q.category, 'selected', aa.selected_label, 'correct', k.correct_label,
        'is_correct', aa.is_correct, 'marked_for_review', aa.marked_for_review,
        'time_spent_seconds', aa.time_spent_seconds, 'explanation', k.explanation,
        'option_explanations', k.option_explanations, 'syllabus_node_id', q.syllabus_node_id
      ) order by aa.position), '[]'::jsonb)
      from attempt_answers aa
      join questions q on q.id = aa.question_id
      left join question_keys k on k.question_id = aa.question_id
      where aa.attempt_id = p_attempt_id),
    'by_unit', (
      select coalesce(jsonb_agg(row_to_json(u) order by u.accuracy_pct nulls last), '[]'::jsonb) from (
        select g.unit_id, n.title as unit_title, g.attempted, g.correct, g.accuracy_pct, g.avg_seconds
        from (
          select syllabus_unit_of(q.syllabus_node_id) as unit_id,
                 count(*) filter (where aa.selected_label is not null) as attempted,
                 count(*) filter (where aa.is_correct) as correct,
                 case when count(*) filter (where aa.selected_label is not null) = 0 then null
                      else round(100.0 * count(*) filter (where aa.is_correct)
                                 / count(*) filter (where aa.selected_label is not null), 1) end as accuracy_pct,
                 round(avg(aa.time_spent_seconds)::numeric, 1) as avg_seconds
          from attempt_answers aa join questions q on q.id = aa.question_id
          where aa.attempt_id = p_attempt_id and q.syllabus_node_id is not null
          group by 1) g
        join syllabus_nodes n on n.id = g.unit_id) u)
  ) into v_result;

  return v_result;
end $$;

create or replace function public.submit_attempt(p_attempt_id uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_att test_attempts%rowtype;
  v_correct_marks numeric; v_neg numeric;
  v_c int; v_w int; v_u int; v_total int;
begin
  select * into v_att from test_attempts where id = p_attempt_id and user_id = auth.uid() for update;
  if not found then raise exception 'Attempt not found'; end if;

  if v_att.submitted_at is null then
    update attempt_answers aa
       set is_correct = (aa.selected_label is not null and aa.selected_label = k.correct_label)
      from question_keys k
     where aa.attempt_id = p_attempt_id and k.question_id = aa.question_id;

    -- Questions with no answer key can never be marked right or wrong.
    update attempt_answers set is_correct = null
     where attempt_id = p_attempt_id
       and question_id not in (select question_id from question_keys);

    select count(*) filter (where is_correct),
           count(*) filter (where selected_label is not null and is_correct is false),
           count(*) filter (where selected_label is null),
           count(*)
      into v_c, v_w, v_u, v_total
      from attempt_answers where attempt_id = p_attempt_id;

    -- Marking rules come from the snapshot taken at start (configurable, never hardcoded).
    v_correct_marks := coalesce((v_att.settings_snapshot->>'marks_per_correct')::numeric, 1);
    v_neg           := coalesce((v_att.settings_snapshot->>'negative_marks')::numeric, 0);

    update test_attempts
       set submitted_at = now(),
           correct_count = v_c, wrong_count = v_w, unanswered_count = v_u,
           score = v_c * v_correct_marks - v_w * v_neg,
           max_score = v_total * v_correct_marks
     where id = p_attempt_id;
  end if;

  return get_attempt_result(p_attempt_id);
end $$;

-- Weak units across all of the caller's submitted attempts (min 5 attempted answers per unit).
create or replace function public.weak_topics(p_paper paper_code default null, p_limit int default 5)
returns table (unit_id uuid, unit_title text, attempted bigint, correct bigint, accuracy_pct numeric)
language sql stable security definer set search_path = public as $$
  select w.unit_id, n.title, w.attempted, w.correct, w.accuracy_pct
  from (
    select syllabus_unit_of(q.syllabus_node_id) as unit_id,
           count(*) as attempted,
           count(*) filter (where aa.is_correct) as correct,
           round(100.0 * count(*) filter (where aa.is_correct) / count(*), 1) as accuracy_pct
    from attempt_answers aa
    join test_attempts ta on ta.id = aa.attempt_id
    join questions q on q.id = aa.question_id
    where ta.user_id = auth.uid() and ta.submitted_at is not null
      and aa.selected_label is not null and q.syllabus_node_id is not null
      and (p_paper is null or ta.paper = p_paper)
    group by 1
    having count(*) >= 5) w
  join syllabus_nodes n on n.id = w.unit_id
  order by w.accuracy_pct asc
  limit greatest(1, least(coalesce(p_limit, 5), 20))
$$;

-- Lock down execution: only signed-in users may run attempt RPCs.
revoke all on function public.start_attempt(uuid, paper_code, uuid, int)             from public;
revoke all on function public.save_answer(uuid, uuid, char, boolean, int)           from public;
revoke all on function public.get_attempt_result(uuid)                              from public;
revoke all on function public.submit_attempt(uuid)                                  from public;
revoke all on function public.weak_topics(paper_code, int)                          from public;
grant execute on function public.start_attempt(uuid, paper_code, uuid, int)         to authenticated;
grant execute on function public.save_answer(uuid, uuid, char, boolean, int)        to authenticated;
grant execute on function public.get_attempt_result(uuid)                           to authenticated;
grant execute on function public.submit_attempt(uuid)                               to authenticated;
grant execute on function public.weak_topics(paper_code, int)                       to authenticated;

-- NET Literature Hub | smoke_test.sql
-- Run AFTER migrations + seed on a scratch database. Each line prints a label and a result.
-- Expected result is written in the label. Requires the Supabase auth schema (or a stub).
\set ON_ERROR_STOP off
\pset format unaligned
\pset tuples_only on

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000a1', 'student@example.test'),
  ('00000000-0000-0000-0000-0000000000a2', 'other@example.test'),
  ('00000000-0000-0000-0000-0000000000e1', 'editor@example.test');
insert into user_roles values ('00000000-0000-0000-0000-0000000000e1', 'editor');

-- ===== ANON =====
set role anon;
select 'anon sees sample lesson (expect 1): ' || count(*) from lessons;
select 'anon sees 4 options (expect 4): ' || count(*) from question_options;
select 'anon reads question_keys directly (expect 0): ' || count(*) from question_keys;
select 'anon reveal_answer (expect A): ' || correct_label from reveal_answer((select id from questions limit 1));
select 'anon global_search "formative" (expect >=2): ' || count(*) from global_search('formative');
select 'anon syllabus_progress_summary rows (expect 0, samples excluded): ' || count(*) from syllabus_progress_summary;
insert into user_roles values ('00000000-0000-0000-0000-0000000000a1', 'admin');   -- expect denied
insert into lessons (slug, title) values ('hack', 'hack');                         -- expect denied
insert into error_reports (target_type, target_id, message)
  values ('lesson', gen_random_uuid(), 'Typo in the sample lesson');                -- expect OK
select 'anon reads error_reports (expect 0): ' || count(*) from error_reports;
select start_attempt(p_paper => 'paper1');                                          -- expect sign-in error
reset role;

-- ===== STUDENT A =====
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
insert into user_roles values ('00000000-0000-0000-0000-0000000000a1', 'admin');   -- expect denied (no self-promotion)
insert into lessons (slug, title) values ('hack', 'hack');                         -- expect denied (not staff)
insert into test_attempts (user_id, paper) values ('00000000-0000-0000-0000-0000000000a1', 'paper1'); -- expect denied (forged attempt)

select set_config('t.attempt', start_attempt(p_paper => 'paper1', p_count => 5)::text, false);
select 'attempt started, answers prepared (expect 1): ' || count(*) from attempt_answers;
select 'is_correct hidden before submit (expect null): ' || coalesce(is_correct::text, 'null') from attempt_answers;
select save_answer(current_setting('t.attempt')::uuid, (select id from questions limit 1), 'A', false, 12);
select get_attempt_result(current_setting('t.attempt')::uuid);                      -- expect error: submit first
select 'score (expect 2.00 of 2.00 with placeholder rules): ' || (r->>'score') || ' of ' || (r->>'max_score')
  from (select submit_attempt(current_setting('t.attempt')::uuid) as r) s;
select save_answer(current_setting('t.attempt')::uuid, (select id from questions limit 1), 'B', false, 1); -- expect rejected (already submitted)
select 'rules flagged unconfirmed (expect false): ' || (get_attempt_result(current_setting('t.attempt')::uuid)->>'rules_confirmed');
reset role;

-- ===== STUDENT B cannot see A's attempt =====
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select 'student B sees student A attempts (expect 0): ' || count(*) from test_attempts;
select get_attempt_result(current_setting('t.attempt')::uuid);                      -- expect Attempt not found
reset role;

-- ===== EDITOR =====
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
insert into lessons (slug, title, status, is_published) values ('editor-draft', 'Editor draft', 'drafted', false); -- expect OK
select 'editor sees unpublished draft (expect 1): ' || count(*) from lessons where slug = 'editor-draft';
update lessons set title = 'Editor draft v2' where slug = 'editor-draft';
select 'revision snapshot written (expect 1): ' || count(*) from lesson_revisions;
reset role;

-- a real anonymous request carries no user id, so clear the claim left over from the editor session
select set_config('request.jwt.claim.sub', '', false);
set role anon;
select 'anon sees unpublished draft (expect 0): ' || count(*) from lessons where slug like 'editor-draft%';
reset role;

-- ===== Honesty constraints (as owner) =====
insert into questions (category, verification_status, paper, question_text, source_type)
  values ('verified_official', 'verified', 'paper1', 'No source given', 'official_nta');          -- expect violation
insert into questions (category, paper, question_text, source_type, exam_year)
  values ('practice', 'paper1', 'Practice with a year', 'original', 2020);                         -- expect violation
insert into questions (category, paper, question_text, source_type, exam_year)
  values ('reconstructed', 'paper1', 'Reconstructed but flagged official', 'official_nta', 2020);  -- expect violation
insert into questions (category, paper, question_text, source_type)
  values ('practice', 'paper1', '  sample (NOT a past exam question): which of the following is an example of FORMATIVE assessment?', 'original'); -- expect duplicate violation
insert into lessons (slug, title, status, is_published) values ('bad', 'bad', 'published', false); -- expect violation

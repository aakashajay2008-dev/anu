-- NET Literature Hub | seed.sql
-- 1) Exam rules: PLACEHOLDERS, is_confirmed = false until checked against the latest NTA bulletin.
-- 2) One SAMPLE node, lesson and practice question so the engine can be tested end to end.
-- The official syllabus is deliberately NOT seeded here: it must be imported from the verified
-- official PDFs (Phase 3, Step 0), with source URL and verification date recorded.

insert into exam_settings (paper, total_questions, duration_minutes, marks_per_correct, negative_marks,
                           source_bulletin_url, bulletin_date, is_confirmed, notes)
values
  ('paper1',         50,  null, 2, 0, null, null, false,
   'PLACEHOLDER. Confirm against the latest NTA UGC NET information bulletin before relying on it. Duration is per combined session, so left NULL.'),
  ('paper2_english', 100, null, 2, 0, null, null, false,
   'PLACEHOLDER. Confirm against the latest NTA UGC NET information bulletin before relying on it.')
on conflict (paper) do nothing;

do $$
declare
  v_node uuid; v_lesson uuid; v_q uuid;
begin
  insert into syllabus_nodes (paper, code, title, description, depth, sort_order, is_sample)
  values ('paper1', 'SAMPLE.1', 'SAMPLE topic (test data, not part of the official syllabus)',
          'Exists only to test the lesson viewer, quiz engine and tracker.', 0, 9999, true)
  returning id into v_node;

  insert into lessons (syllabus_node_id, slug, title, summary, status, is_published, is_sample)
  values (v_node, 'sample-formative-and-summative-assessment',
          'SAMPLE: Formative and summative assessment',
          'Sample lesson used to test the template. Not verified exam content.',
          'drafted', true, true)
  returning id into v_lesson;

  insert into lesson_sections (lesson_id, section_key, title, body_md, sort_order) values
    (v_lesson, 'overview', 'Overview and learning objectives',
     E'**Sample content.** After this lesson you should be able to distinguish formative from summative assessment.', 1),
    (v_lesson, 'explanation', 'Detailed explanation',
     E'Formative assessment happens *during* learning and is used to adjust teaching. Summative assessment happens *at the end* of a unit or course to judge overall achievement.\n\n| Feature | Formative | Summative |\n|---|---|---|\n| Timing | During learning | End of learning |\n| Purpose | Improve teaching and learning | Grade or certify |', 2),
    (v_lesson, 'revision_summary', 'Revision summary',
     E'- Formative = feedback for improvement.\n- Summative = judgement of final achievement.', 3);

  insert into flashcards (lesson_id, front, back, sort_order) values
    (v_lesson, 'Formative assessment (SAMPLE)', 'Ongoing assessment used to improve teaching and learning.', 1);

  insert into lesson_sources (lesson_id, title, url, accessed_on)
  values (v_lesson, 'Sample only: no real source cited', null, null);

  insert into questions (category, verification_status, paper, syllabus_node_id, question_text,
                         source_type, is_published, is_sample, difficulty)
  values ('practice', 'unverified', 'paper1', v_node,
          'SAMPLE (not a past exam question): Which of the following is an example of formative assessment?',
          'original', true, true, 1)
  returning id into v_q;

  insert into question_options (question_id, label, option_text) values
    (v_q, 'A', 'A short class quiz used to decide what to reteach next'),
    (v_q, 'B', 'A final university examination'),
    (v_q, 'C', 'A year-end report card'),
    (v_q, 'D', 'A certification test at course completion');

  insert into question_keys (question_id, correct_label, explanation, option_explanations)
  values (v_q, 'A',
          'Formative assessment is used during learning to adjust teaching. The other options judge final achievement.',
          jsonb_build_object('A', 'Correct: used during learning to guide teaching.',
                             'B', 'Summative: judges final achievement.',
                             'C', 'Summative: reports overall results.',
                             'D', 'Summative: certifies completion.'));
end $$;

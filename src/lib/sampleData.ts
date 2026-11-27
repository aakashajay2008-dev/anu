import type {
  ExamSetting,
  Lesson,
  Question,
  RevealAnswerResult,
  SyllabusCoverage,
} from '../types/database';

export const SAMPLE_EXAM_SETTINGS: ExamSetting[] = [
  {
    paper: 'paper1',
    total_questions: 50,
    duration_minutes: null,
    marks_per_correct: 2,
    negative_marks: 0,
    source_bulletin_url: null,
    bulletin_date: null,
    is_confirmed: false,
    notes:
      'PLACEHOLDER from seed.sql. Confirm against the latest NTA UGC NET information bulletin before relying on it.',
  },
  {
    paper: 'paper2_english',
    total_questions: 100,
    duration_minutes: null,
    marks_per_correct: 2,
    negative_marks: 0,
    source_bulletin_url: null,
    bulletin_date: null,
    is_confirmed: false,
    notes:
      'PLACEHOLDER from seed.sql. Confirm against the latest NTA UGC NET information bulletin before relying on it.',
  },
];

export const SAMPLE_SYLLABUS: SyllabusCoverage[] = [
  {
    id: 'sample-node-1',
    paper: 'paper1',
    code: 'SAMPLE.1',
    title: 'SAMPLE topic (test data, not part of the official syllabus)',
    parent_id: null,
    depth: 0,
    sort_order: 9999,
    is_sample: true,
    is_leaf: true,
    content_status: 'drafted',
    lesson_count: 1,
    question_count: 1,
    official_pyq_count: 0,
  },
];

export const SAMPLE_LESSONS: Lesson[] = [
  {
    id: 'sample-lesson-1',
    syllabus_node_id: 'sample-node-1',
    slug: 'sample-formative-and-summative-assessment',
    title: 'SAMPLE: Formative and summative assessment',
    summary: 'Sample lesson used to test the template. Not verified exam content.',
    status: 'drafted',
    is_published: true,
    is_sample: true,
    last_verified_on: null,
    lesson_sections: [
      {
        id: 'sec-1',
        lesson_id: 'sample-lesson-1',
        section_key: 'overview',
        title: 'Overview and learning objectives',
        body_md:
          'Sample content. After this lesson you should be able to distinguish formative from summative assessment.',
        sort_order: 1,
      },
      {
        id: 'sec-2',
        lesson_id: 'sample-lesson-1',
        section_key: 'explanation',
        title: 'Detailed explanation',
        body_md:
          'Formative assessment happens during learning and is used to adjust teaching. Summative assessment happens at the end of a unit or course to judge overall achievement.',
        sort_order: 2,
      },
      {
        id: 'sec-3',
        lesson_id: 'sample-lesson-1',
        section_key: 'revision_summary',
        title: 'Revision summary',
        body_md:
          '• Formative = feedback for improvement.\n• Summative = judgement of final achievement.',
        sort_order: 3,
      },
    ],
    flashcards: [
      {
        id: 'fc-1',
        lesson_id: 'sample-lesson-1',
        front: 'Formative assessment (SAMPLE)',
        back: 'Ongoing assessment used to improve teaching and learning.',
        sort_order: 1,
      },
    ],
  },
];

export const SAMPLE_QUESTIONS: Question[] = [
  {
    id: 'sample-q-1',
    category: 'practice',
    verification_status: 'unverified',
    paper: 'paper1',
    syllabus_node_id: 'sample-node-1',
    difficulty: 1,
    question_text:
      'SAMPLE (not a past exam question): Which of the following is an example of formative assessment?',
    is_published: true,
    is_sample: true,
    question_options: [
      {
        question_id: 'sample-q-1',
        label: 'A',
        option_text: 'A short class quiz used to decide what to reteach next',
      },
      {
        question_id: 'sample-q-1',
        label: 'B',
        option_text: 'A final university examination',
      },
      {
        question_id: 'sample-q-1',
        label: 'C',
        option_text: 'A year-end report card',
      },
      {
        question_id: 'sample-q-1',
        label: 'D',
        option_text: 'A certification test at course completion',
      },
    ],
  },
];

export const SAMPLE_ANSWERS: Record<string, RevealAnswerResult> = {
  'sample-q-1': {
    correct_label: 'A',
    explanation:
      'Formative assessment is used during learning to adjust teaching. The other options judge final achievement.',
    option_explanations: {
      A: 'Correct: used during learning to guide teaching.',
      B: 'Summative: judges final achievement.',
      C: 'Summative: reports overall results.',
      D: 'Summative: certifies completion.',
    },
  },
};

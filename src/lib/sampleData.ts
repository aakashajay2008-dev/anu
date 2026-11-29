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
    id: 'u-p1-1',
    paper: 'paper1',
    code: 'P1.U1',
    title: 'Unit 1: Teaching Aptitude',
    parent_id: null,
    depth: 0,
    sort_order: 1,
    is_sample: false,
    is_leaf: true,
    content_status: 'published',
    lesson_count: 1,
    question_count: 1,
    official_pyq_count: 0,
  },
  {
    id: 'u-p1-2',
    paper: 'paper1',
    code: 'P1.U2',
    title: 'Unit 2: Research Aptitude',
    parent_id: null,
    depth: 0,
    sort_order: 2,
    is_sample: false,
    is_leaf: true,
    content_status: 'drafted',
    lesson_count: 0,
    question_count: 1,
    official_pyq_count: 0,
  },
  {
    id: 'u-p1-6',
    paper: 'paper1',
    code: 'P1.U6',
    title: 'Unit 6: Logical Reasoning',
    parent_id: null,
    depth: 0,
    sort_order: 6,
    is_sample: false,
    is_leaf: true,
    content_status: 'published',
    lesson_count: 1,
    question_count: 1,
    official_pyq_count: 0,
  },
  {
    id: 'u-p2-8',
    paper: 'paper2_english',
    code: 'P2.U8',
    title: 'Unit 8: Literary Criticism',
    parent_id: null,
    depth: 0,
    sort_order: 18,
    is_sample: false,
    is_leaf: true,
    content_status: 'published',
    lesson_count: 1,
    question_count: 1,
    official_pyq_count: 0,
  },
  {
    id: 'u-p2-9',
    paper: 'paper2_english',
    code: 'P2.U9',
    title: 'Unit 9: Literary Theory post World War II',
    parent_id: null,
    depth: 0,
    sort_order: 19,
    is_sample: false,
    is_leaf: true,
    content_status: 'published',
    lesson_count: 1,
    question_count: 1,
    official_pyq_count: 0,
  },
];

export const SAMPLE_LESSONS: Lesson[] = [
  {
    id: 'lesson-teaching-levels',
    syllabus_node_id: 'u-p1-1',
    slug: 'levels-of-teaching-memory-understanding-reflective',
    title: 'Levels of Teaching: Memory, Understanding, and Reflective',
    summary: 'Core framework of Teaching Aptitude proposed by Herbart, Morrison, and Hunt.',
    status: 'published',
    is_published: true,
    is_sample: false,
    last_verified_on: null,
    lesson_sections: [
      {
        id: 'sec-1',
        lesson_id: 'lesson-teaching-levels',
        section_key: 'overview',
        title: 'Levels Hierarchy',
        body_md:
          '1. Memory Level (Herbart): Thoughtless, rote memorization of facts.\n2. Understanding Level (Morrison): Grasping relationships, concepts and rules.\n3. Reflective Level (Hunt): Highest thoughtful level, problem-solving and critical thinking.',
        sort_order: 1,
      },
      {
        id: 'sec-2',
        lesson_id: 'lesson-teaching-levels',
        section_key: 'explanation',
        title: 'Detailed Breakdown',
        body_md:
          '• Herbart (Memory Level): Teacher-centered, focus on retention and recall.\n• Morrison (Understanding Level): 5 steps (Exploration -> Presentation -> Assimilation -> Organization -> Recitation).\n• Hunt (Reflective Level): Learner-centered, problem-formulating, democratic atmosphere.',
        sort_order: 2,
      },
      {
        id: 'sec-3',
        lesson_id: 'lesson-teaching-levels',
        section_key: 'revision_summary',
        title: 'Revision Summary',
        body_md:
          '• Memory = Herbart\n• Understanding = Morrison\n• Reflective = Hunt',
        sort_order: 3,
      },
    ],
    flashcards: [
      {
        id: 'fc-1',
        lesson_id: 'lesson-teaching-levels',
        front: 'Who formulated the Reflective Level of Teaching?',
        back: 'Maurice P. Hunt',
        sort_order: 1,
      },
    ],
  },
  {
    id: 'lesson-pramanas',
    syllabus_node_id: 'u-p1-6',
    slug: 'indian-logic-six-pramanas-nyaya-philosophy',
    title: 'Indian Logic: The Six Pramanas (Means of Knowledge)',
    summary: 'Epistemological framework of Indian Philosophy: Pratyaksha, Anumana, Upamana, Shabda, Arthapatti, Anupalabdhi.',
    status: 'published',
    is_published: true,
    is_sample: false,
    last_verified_on: null,
    lesson_sections: [
      {
        id: 'sec-p1',
        lesson_id: 'lesson-pramanas',
        section_key: 'overview',
        title: 'The Six Pramanas',
        body_md:
          '1. Pratyaksha (Perception)\n2. Anumana (Inference based on Vyapti)\n3. Upamana (Comparison / Analogy)\n4. Shabda (Verbal Testimony)\n5. Arthapatti (Postulation / Presumption)\n6. Anupalabdhi (Non-perception / Absence)',
        sort_order: 1,
      },
    ],
    flashcards: [
      {
        id: 'fc-p1',
        lesson_id: 'lesson-pramanas',
        front: 'Which Pramana is used in: "Fat Devadatta does not eat by day, hence he eats at night"?',
        back: 'Arthapatti (Postulation)',
        sort_order: 1,
      },
    ],
  },
  {
    id: 'lesson-eliot',
    syllabus_node_id: 'u-p2-8',
    slug: 'ts-eliot-tradition-and-individual-talent',
    title: 'T. S. Eliot: "Tradition and the Individual Talent" (1919)',
    summary: 'Impersonal theory of poetry and the chemical catalyst analogy.',
    status: 'published',
    is_published: true,
    is_sample: false,
    last_verified_on: null,
    lesson_sections: [
      {
        id: 'sec-e1',
        lesson_id: 'lesson-eliot',
        section_key: 'overview',
        title: 'Impersonal Theory of Poetry',
        body_md:
          '• "Poetry is not a turning loose of emotion, but an escape from emotion; it is not the expression of personality, but an escape from personality."\n• The mind of the poet is compared to a shred of platinum that acts as a catalyst in chemical synthesis.',
        sort_order: 1,
      },
    ],
    flashcards: [
      {
        id: 'fc-e1',
        lesson_id: 'lesson-eliot',
        front: 'In which 1919 essay did T. S. Eliot coin the term "Objective Correlative"?',
        back: '"Hamlet and His Problems"',
        sort_order: 1,
      },
    ],
  },
];

export const SAMPLE_QUESTIONS: Question[] = [
  {
    id: 'q-teaching-levels',
    category: 'practice',
    verification_status: 'verified',
    paper: 'paper1',
    syllabus_node_id: 'u-p1-1',
    difficulty: 2,
    question_text:
      'Which level of teaching focuses on problem identification, formulating hypotheses, and developing critical, independent thinking in students?',
    is_published: true,
    is_sample: false,
    question_options: [
      { question_id: 'q-teaching-levels', label: 'A', option_text: 'Memory Level of Teaching' },
      { question_id: 'q-teaching-levels', label: 'B', option_text: 'Understanding Level of Teaching' },
      { question_id: 'q-teaching-levels', label: 'C', option_text: 'Reflective Level of Teaching' },
      { question_id: 'q-teaching-levels', label: 'D', option_text: 'Autonomous Development Level' },
    ],
  },
  {
    id: 'q-pramana-devadatta',
    category: 'practice',
    verification_status: 'verified',
    paper: 'paper1',
    syllabus_node_id: 'u-p1-6',
    difficulty: 2,
    question_text:
      'Consider the statement: "Devadatta is fat, and he does not eat food during the daytime. Therefore, he eats at night." According to Indian Logic, which Pramana is used here?',
    is_published: true,
    is_sample: false,
    question_options: [
      { question_id: 'q-pramana-devadatta', label: 'A', option_text: 'Anumana (Inference)' },
      { question_id: 'q-pramana-devadatta', label: 'B', option_text: 'Upamana (Comparison)' },
      { question_id: 'q-pramana-devadatta', label: 'C', option_text: 'Arthapatti (Postulation / Presumption)' },
      { question_id: 'q-pramana-devadatta', label: 'D', option_text: 'Anupalabdhi (Non-perception)' },
    ],
  },
  {
    id: 'q-objective-correlative',
    category: 'practice',
    verification_status: 'verified',
    paper: 'paper2_english',
    syllabus_node_id: 'u-p2-8',
    difficulty: 1,
    question_text:
      'In which of the following essays did T. S. Eliot coin the famous term "Objective Correlative"?',
    is_published: true,
    is_sample: false,
    question_options: [
      { question_id: 'q-objective-correlative', label: 'A', option_text: 'Tradition and the Individual Talent' },
      { question_id: 'q-objective-correlative', label: 'B', option_text: 'The Metaphysical Poets' },
      { question_id: 'q-objective-correlative', label: 'C', option_text: 'Hamlet and His Problems' },
      { question_id: 'q-objective-correlative', label: 'D', option_text: 'The Function of Criticism' },
    ],
  },
  {
    id: 'q-grammatology-spivak',
    category: 'practice',
    verification_status: 'verified',
    paper: 'paper2_english',
    syllabus_node_id: 'u-p2-9',
    difficulty: 1,
    question_text:
      'Jacques Derrida’s foundational text "Of Grammatology" (1967) was translated into English with an influential critical preface by which postcolonial and feminist scholar?',
    is_published: true,
    is_sample: false,
    question_options: [
      { question_id: 'q-grammatology-spivak', label: 'A', option_text: 'Homi K. Bhabha' },
      { question_id: 'q-grammatology-spivak', label: 'B', option_text: 'Edward Said' },
      { question_id: 'q-grammatology-spivak', label: 'C', option_text: 'Gayatri Chakravorty Spivak' },
      { question_id: 'q-grammatology-spivak', label: 'D', option_text: 'Judith Butler' },
    ],
  },
];

export const SAMPLE_ANSWERS: Record<string, RevealAnswerResult> = {
  'q-teaching-levels': {
    correct_label: 'C',
    explanation:
      'The Reflective Level of Teaching (Maurice P. Hunt) is the highest cognitive level and emphasizes problem-solving and critical evaluation.',
    option_explanations: {
      A: 'Memory level focuses on rote memorization.',
      B: 'Understanding level focuses on comprehension of principles.',
      C: 'Correct: Reflective level develops independent problem-solving.',
      D: 'Autonomous development level focuses on natural learner growth.',
    },
  },
  'q-pramana-devadatta': {
    correct_label: 'C',
    explanation:
      'Arthapatti (postulation) is the assumption of an unobserved fact (eating at night) to reconcile two apparently contradictory observed facts.',
    option_explanations: {
      A: 'Anumana is inference based on invariable relation (Vyapti).',
      B: 'Upamana is knowledge derived from analogy/comparison.',
      C: 'Correct: Fat Devadatta not eating by day is the classic example of Arthapatti.',
      D: 'Anupalabdhi is the apprehension of non-existence/absence.',
    },
  },
  'q-objective-correlative': {
    correct_label: 'C',
    explanation:
      'T. S. Eliot coined "Objective Correlative" in his 1919 review essay "Hamlet and His Problems".',
    option_explanations: {
      A: '"Tradition and the Individual Talent" introduced the Impersonal Theory of Poetry.',
      B: '"The Metaphysical Poets" introduced "Dissociation of Sensibility".',
      C: 'Correct: Coined in "Hamlet and His Problems".',
      D: '"The Function of Criticism" was published in 1923.',
    },
  },
  'q-grammatology-spivak': {
    correct_label: 'C',
    explanation:
      'Gayatri Chakravorty Spivak translated Derrida’s "Of Grammatology" in 1976 with an 80-page preface.',
    option_explanations: {
      A: 'Homi Bhabha is known for "The Location of Culture".',
      B: 'Edward Said wrote "Orientalism".',
      C: 'Correct: Translated by Gayatri Spivak in 1976.',
      D: 'Judith Butler wrote "Gender Trouble".',
    },
  },
};

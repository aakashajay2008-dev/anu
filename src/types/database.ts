export type PaperCode = 'paper1' | 'paper2_english';
export type ContentStatus = 'not_started' | 'drafted' | 'verified' | 'published';

export interface SyllabusCoverage {
  id: string;
  paper: PaperCode;
  code: string;
  title: string;
  parent_id: string | null;
  depth: number;
  sort_order: number;
  is_sample: boolean;
  is_leaf: boolean;
  content_status: ContentStatus;
  lesson_count: number;
  question_count: number;
  official_pyq_count: number;
}

export interface SyllabusProgressSummary {
  paper: PaperCode;
  total_topics: number;
  not_started: number;
  drafted: number;
  verified: number;
  published: number;
  pct_verified_or_published: number;
  pct_started: number;
}

export interface ExamSetting {
  paper: PaperCode;
  total_questions: number | null;
  duration_minutes: number | null;
  marks_per_correct: number | null;
  negative_marks: number;
  source_bulletin_url: string | null;
  bulletin_date: string | null;
  is_confirmed: boolean;
  notes: string | null;
}

export interface LessonSection {
  id: string;
  lesson_id: string;
  section_key: string;
  title: string;
  body_md: string;
  sort_order: number;
}

export interface Flashcard {
  id: string;
  lesson_id: string;
  front: string;
  back: string;
  sort_order: number;
}

export interface Lesson {
  id: string;
  syllabus_node_id: string | null;
  slug: string;
  title: string;
  summary: string | null;
  status: ContentStatus;
  is_published: boolean;
  is_sample: boolean;
  last_verified_on: string | null;
  lesson_sections?: LessonSection[];
  flashcards?: Flashcard[];
}

export interface QuestionOption {
  question_id: string;
  label: 'A' | 'B' | 'C' | 'D';
  option_text: string;
}

export interface Question {
  id: string;
  category: 'verified_official' | 'reconstructed' | 'practice';
  verification_status: 'unverified' | 'pending_review' | 'verified' | 'rejected';
  paper: PaperCode;
  syllabus_node_id: string | null;
  difficulty: number | null;
  question_text: string;
  is_published: boolean;
  is_sample: boolean;
  question_options?: QuestionOption[];
}

export interface RevealAnswerResult {
  correct_label: 'A' | 'B' | 'C' | 'D';
  explanation: string | null;
  option_explanations: Record<string, string> | null;
}

export interface GlobalSearchResult {
  entity_type: string;
  entity_id: string;
  title: string;
  snippet: string;
  url_path: string;
  badge: string;
  rank: number;
}

export interface AttemptResult {
  attempt_id: string;
  paper: PaperCode;
  score: number;
  max_score: number;
  correct: number;
  wrong: number;
  unanswered: number;
  accuracy_pct: number | null;
  total_time_seconds: number;
  rules_confirmed: boolean;
}

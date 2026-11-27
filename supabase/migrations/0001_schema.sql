-- NET Literature Hub | Migration 0001 | Core schema
-- Target: Supabase (PostgreSQL 15+). Run in order: 0001, 0002, 0003, then seed.sql.

create extension if not exists pg_trgm;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type app_role            as enum ('admin', 'editor');
create type paper_code          as enum ('paper1', 'paper2_english');
create type content_status      as enum ('not_started', 'drafted', 'verified', 'published');
create type question_category   as enum ('verified_official', 'reconstructed', 'practice');
create type verification_status as enum ('unverified', 'pending_review', 'verified', 'rejected');
create type source_type         as enum ('official_nta', 'official_ugc', 'secondary', 'original');
create type question_format     as enum ('mcq_single', 'assertion_reason', 'match_the_following', 'passage_based', 'other');
create type collection_status   as enum ('not_collected', 'collected', 'verified');
create type test_kind           as enum ('unit', 'author', 'work', 'period', 'mixed', 'pyq', 'full_mock');
create type entity_type         as enum ('author', 'work', 'movement', 'critic', 'theorist', 'concept', 'term',
                                         'lesson', 'syllabus_node', 'question');

-- ---------------------------------------------------------------------------
-- Generic helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- ---------------------------------------------------------------------------
-- Users: profiles and roles
-- ---------------------------------------------------------------------------
create table public.profiles (
  id                  uuid primary key references auth.users(id) on delete cascade,
  display_name        text,
  target_exam_date    date,
  daily_goal_minutes  int check (daily_goal_minutes between 5 and 720),
  last_lesson_id      uuid,                        -- FK added after lessons exist
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- Roles are NEVER self-assignable: only admins can write (see 0002).
create table public.user_roles (
  user_id    uuid not null references auth.users(id) on delete cascade,
  role       app_role not null,
  granted_at timestamptz not null default now(),
  primary key (user_id, role)
);

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1)))
  on conflict do nothing;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Official sources and syllabus
-- ---------------------------------------------------------------------------
create table public.syllabus_sources (
  id            uuid primary key default gen_random_uuid(),
  paper         paper_code not null,
  title         text not null,
  source_url    text not null,
  version_label text,                    -- e.g. the year/version printed on the official PDF
  verified_on   date,                    -- NULL = not yet verified against the official document
  notes         text,
  created_at    timestamptz not null default now()
);

create table public.syllabus_nodes (
  id          uuid primary key default gen_random_uuid(),
  paper       paper_code not null,
  parent_id   uuid references public.syllabus_nodes(id) on delete restrict,
  code        text not null,             -- stable hierarchical code, e.g. P1.U1.3
  title       text not null,
  description text,
  depth       smallint not null default 0,   -- 0 = unit
  sort_order  int not null default 0,
  source_id   uuid references public.syllabus_sources(id),
  is_sample   boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (paper, code)
);
create index syllabus_nodes_parent_idx on public.syllabus_nodes(parent_id);
create index syllabus_nodes_title_trgm on public.syllabus_nodes using gin (title gin_trgm_ops);

-- ---------------------------------------------------------------------------
-- Lessons
-- ---------------------------------------------------------------------------
create table public.lessons (
  id               uuid primary key default gen_random_uuid(),
  syllabus_node_id uuid references public.syllabus_nodes(id) on delete set null,
  slug             text not null unique,
  title            text not null,
  summary          text,
  status           content_status not null default 'drafted',
  is_published     boolean not null default false,       -- visible to the public
  is_sample        boolean not null default false,
  last_verified_on date,
  created_by       uuid references auth.users(id),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  search_tsv       tsvector generated always as (
                     to_tsvector('english', coalesce(title, '') || ' ' || coalesce(summary, ''))
                   ) stored,
  -- a lesson marked "published" must actually be visible
  constraint lesson_published_consistent check (status <> 'published' or is_published)
);
create index lessons_node_idx on public.lessons(syllabus_node_id);
create index lessons_tsv_idx  on public.lessons using gin (search_tsv);
create index lessons_title_trgm on public.lessons using gin (title gin_trgm_ops);

alter table public.profiles
  add constraint profiles_last_lesson_fk foreign key (last_lesson_id)
  references public.lessons(id) on delete set null;

-- Sections implement the required lesson template (overview, background, explanation, ...).
create table public.lesson_sections (
  id          uuid primary key default gen_random_uuid(),
  lesson_id   uuid not null references public.lessons(id) on delete cascade,
  section_key text not null check (section_key in (
                'overview', 'background', 'explanation', 'concepts', 'authors_works', 'chronology',
                'work_analysis', 'critical_views', 'comparisons', 'exam_notes', 'worked_examples',
                'revision_summary', 'other')),
  title       text not null,
  body_md     text not null default '',
  sort_order  int not null default 0,
  search_tsv  tsvector generated always as (
                to_tsvector('english', coalesce(title, '') || ' ' || coalesce(body_md, ''))
              ) stored
);
create index lesson_sections_lesson_idx on public.lesson_sections(lesson_id, sort_order);
create index lesson_sections_tsv_idx    on public.lesson_sections using gin (search_tsv);

create table public.flashcards (
  id         uuid primary key default gen_random_uuid(),
  lesson_id  uuid not null references public.lessons(id) on delete cascade,
  front      text not null,
  back       text not null,
  sort_order int not null default 0
);
create index flashcards_lesson_idx on public.flashcards(lesson_id);

create table public.lesson_sources (
  id          uuid primary key default gen_random_uuid(),
  lesson_id   uuid not null references public.lessons(id) on delete cascade,
  title       text not null,
  url         text,
  accessed_on date
);
create index lesson_sources_lesson_idx on public.lesson_sources(lesson_id);

-- Edit history: one snapshot per update (written by trigger in 0003).
create table public.lesson_revisions (
  id         uuid primary key default gen_random_uuid(),
  lesson_id  uuid not null references public.lessons(id) on delete cascade,
  snapshot   jsonb not null,
  edited_by  uuid,
  created_at timestamptz not null default now()
);
create index lesson_revisions_lesson_idx on public.lesson_revisions(lesson_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Literary knowledge database
-- ---------------------------------------------------------------------------
create table public.authors (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, name text not null,
  birth_year int, death_year int, nationality text, tradition text,
  bio_md text, is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(name,'') || ' ' || coalesce(bio_md,''))) stored
);

create table public.movements (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, name text not null,
  start_year int, end_year int, description_md text,
  is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(name,'') || ' ' || coalesce(description_md,''))) stored
);

create table public.critics (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, name text not null,
  birth_year int, death_year int, school text, bio_md text,
  is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(name,'') || ' ' || coalesce(bio_md,''))) stored
);

create table public.theorists (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, name text not null,
  birth_year int, death_year int, school text, bio_md text,
  is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(name,'') || ' ' || coalesce(bio_md,''))) stored
);

-- Works: poems, plays, novels, essays, critical texts. At most one creator link.
create table public.works (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, title text not null,
  author_id   uuid references public.authors(id)   on delete set null,
  critic_id   uuid references public.critics(id)   on delete set null,
  theorist_id uuid references public.theorists(id) on delete set null,
  movement_id uuid references public.movements(id) on delete set null,
  publication_year int, year_is_approximate boolean not null default false,
  genre text,                         -- drama, poem, novel, short story, essay, criticism, ...
  period text,
  summary_md text,                    -- ORIGINAL summaries only
  is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint works_single_creator check (num_nonnulls(author_id, critic_id, theorist_id) <= 1),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(title,'') || ' ' || coalesce(summary_md,''))) stored
);
create index works_author_idx on public.works(author_id);
create index works_year_idx   on public.works(publication_year);

create table public.concepts (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, name text not null,
  theorist_id uuid references public.theorists(id) on delete set null,
  school text, definition_md text,
  is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(name,'') || ' ' || coalesce(definition_md,''))) stored
);

create table public.terms (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique, term text not null,
  category text, definition_md text,
  is_published boolean not null default false, is_sample boolean not null default false,
  last_verified_on date, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  search_tsv tsvector generated always as (to_tsvector('english', coalesce(term,'') || ' ' || coalesce(definition_md,''))) stored
);

do $$
declare t text;
begin
  foreach t in array array['authors','movements','critics','theorists','works','concepts','terms'] loop
    execute format('create index %I on public.%I using gin (search_tsv)', t || '_tsv_idx', t);
  end loop;
end $$;
create index authors_name_trgm   on public.authors   using gin (name  gin_trgm_ops);
create index works_title_trgm    on public.works     using gin (title gin_trgm_ops);
create index critics_name_trgm   on public.critics   using gin (name  gin_trgm_ops);
create index theorists_name_trgm on public.theorists using gin (name  gin_trgm_ops);
create index concepts_name_trgm  on public.concepts  using gin (name  gin_trgm_ops);
create index terms_term_trgm     on public.terms     using gin (term  gin_trgm_ops);

-- Generic relationship table: theorist -> concept, author -> movement, lesson -> work, question -> author ...
create table public.relations (
  id            uuid primary key default gen_random_uuid(),
  from_type     entity_type not null,
  from_id       uuid not null,
  to_type       entity_type not null,
  to_id         uuid not null,
  relation_type text not null,          -- e.g. 'influenced', 'contrasts_with', 'about', 'coined'
  note          text,
  created_at    timestamptz not null default now(),
  unique (from_type, from_id, to_type, to_id, relation_type)
);
create index relations_from_idx on public.relations(from_type, from_id);
create index relations_to_idx   on public.relations(to_type, to_id);

-- ---------------------------------------------------------------------------
-- Exams: official session tracker and configurable rules
-- ---------------------------------------------------------------------------
create table public.exam_sessions (
  id                uuid primary key default gen_random_uuid(),
  exam_year         smallint not null check (exam_year between 1990 and 2100),
  cycle             text not null,                       -- 'June', 'December', ...
  paper             paper_code not null,
  collection_status collection_status not null default 'not_collected',
  source_url        text,
  notes             text,
  updated_at        timestamptz not null default now(),
  unique (exam_year, cycle, paper)
);

-- Marking rules are DATA, not code. is_confirmed stays false until checked against the bulletin.
create table public.exam_settings (
  paper                 paper_code primary key,
  total_questions       int,
  duration_minutes      int,
  marks_per_correct     numeric(5,2),
  negative_marks        numeric(5,2) not null default 0,   -- deduction per wrong answer (positive number)
  source_bulletin_url   text,
  bulletin_date         date,
  is_confirmed          boolean not null default false,
  notes                 text,
  updated_at            timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Questions
-- ---------------------------------------------------------------------------
create table public.questions (
  id                 uuid primary key default gen_random_uuid(),
  category           question_category not null,
  verification_status verification_status not null default 'unverified',
  paper              paper_code not null,
  syllabus_node_id   uuid references public.syllabus_nodes(id) on delete set null,
  exam_session_id    uuid references public.exam_sessions(id) on delete set null,
  exam_year          smallint,
  exam_cycle         text,
  question_number    smallint,
  format             question_format not null default 'mcq_single',
  difficulty         smallint check (difficulty between 1 and 3),
  question_text      text not null,
  text_hash          text,                                  -- set by trigger; powers duplicate detection
  source_url         text,
  source_type        source_type not null,
  date_last_checked  date,
  is_published       boolean not null default false,
  is_sample          boolean not null default false,
  created_by         uuid references auth.users(id),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  search_tsv         tsvector generated always as (to_tsvector('english', coalesce(question_text, ''))) stored,

  -- Honesty rules enforced by the database, not just the UI:
  constraint official_needs_proof check (
    category <> 'verified_official' or (
      verification_status = 'verified' and source_url is not null
      and source_type in ('official_nta', 'official_ugc') and exam_year is not null)),
  constraint reconstructed_needs_year check (
    category <> 'reconstructed' or (exam_year is not null and source_type = 'secondary')),
  constraint practice_is_original check (
    category <> 'practice' or (exam_year is null and exam_session_id is null and source_type = 'original'))
);
create unique index questions_no_duplicates
  on public.questions (paper, text_hash, category, coalesce(exam_year, 0), coalesce(exam_cycle, ''));
create index questions_node_idx     on public.questions(syllabus_node_id);
create index questions_year_idx     on public.questions(exam_year, exam_cycle);
create index questions_category_idx on public.questions(category, paper);
create index questions_tsv_idx      on public.questions using gin (search_tsv);

create or replace function public.set_question_hash() returns trigger
language plpgsql as $$
begin
  new.text_hash := md5(lower(regexp_replace(trim(new.question_text), '\s+', ' ', 'g')));
  return new;
end $$;
create trigger questions_hash before insert or update of question_text on public.questions
  for each row execute function public.set_question_hash();

-- Options are public. The correct answer is NOT stored here.
create table public.question_options (
  question_id uuid not null references public.questions(id) on delete cascade,
  label       char(1) not null check (label in ('A', 'B', 'C', 'D')),
  option_text text not null,
  primary key (question_id, label)
);

-- Answer keys live in a staff-only table; students get answers only through RPCs (0003).
create table public.question_keys (
  question_id         uuid primary key references public.questions(id) on delete cascade,
  correct_label       char(1) not null check (correct_label in ('A', 'B', 'C', 'D')),
  explanation         text,
  option_explanations jsonb,                           -- {"A": "...", "B": "..."}
  verified_by         uuid references auth.users(id),
  verified_on         date
);

-- ---------------------------------------------------------------------------
-- Tests and attempts
-- ---------------------------------------------------------------------------
create table public.tests (
  id               uuid primary key default gen_random_uuid(),
  title            text not null,
  kind             test_kind not null,
  paper            paper_code not null,
  syllabus_node_id uuid references public.syllabus_nodes(id) on delete set null,
  duration_minutes int,                                -- NULL = untimed
  is_published     boolean not null default false,
  is_sample        boolean not null default false,
  created_by       uuid references auth.users(id),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create table public.test_questions (
  test_id     uuid not null references public.tests(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  position    int not null,
  primary key (test_id, question_id)
);
create index test_questions_pos_idx on public.test_questions(test_id, position);

create table public.test_attempts (
  id                     uuid primary key default gen_random_uuid(),
  user_id                uuid not null references auth.users(id) on delete cascade,
  test_id                uuid references public.tests(id) on delete set null,
  paper                  paper_code not null,
  syllabus_node_id       uuid references public.syllabus_nodes(id) on delete set null,
  started_at             timestamptz not null default now(),
  submitted_at           timestamptz,
  duration_limit_seconds int,
  settings_snapshot      jsonb not null default '{}'::jsonb,   -- marking rules frozen at start
  score                  numeric(8,2),
  max_score              numeric(8,2),
  correct_count          int,
  wrong_count            int,
  unanswered_count       int
);
create index test_attempts_user_idx on public.test_attempts(user_id, started_at desc);

create table public.attempt_answers (
  attempt_id         uuid not null references public.test_attempts(id) on delete cascade,
  question_id        uuid not null references public.questions(id) on delete cascade,
  position           int not null,
  selected_label     char(1) check (selected_label in ('A', 'B', 'C', 'D')),
  is_correct         boolean,                           -- filled ONLY by submit_attempt()
  marked_for_review  boolean not null default false,
  time_spent_seconds int not null default 0,
  primary key (attempt_id, question_id)
);

-- ---------------------------------------------------------------------------
-- Student data
-- ---------------------------------------------------------------------------
create table public.bookmarks (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  target_type entity_type not null,
  target_id   uuid not null,
  created_at  timestamptz not null default now(),
  unique (user_id, target_type, target_id)
);

create table public.notes (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  target_type entity_type not null,
  target_id   uuid not null,
  body        text not null check (length(body) <= 10000),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index notes_user_idx on public.notes(user_id, target_type, target_id);

create table public.progress (
  user_id        uuid not null references auth.users(id) on delete cascade,
  lesson_id      uuid not null references public.lessons(id) on delete cascade,
  completed      boolean not null default false,
  completed_at   timestamptz,
  last_viewed_at timestamptz not null default now(),
  primary key (user_id, lesson_id)
);

create table public.study_plans (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users(id) on delete cascade,
  week_start   date not null,
  plan         jsonb not null,
  generated_at timestamptz not null default now(),
  unique (user_id, week_start)
);

create table public.error_reports (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid references auth.users(id) on delete set null,
  target_type entity_type not null,
  target_id   uuid not null,
  message     text not null,
  status      text not null default 'open' check (status in ('open', 'in_review', 'fixed', 'dismissed')),
  created_at  timestamptz not null default now(),
  resolved_at timestamptz
);
create index error_reports_status_idx on public.error_reports(status, created_at desc);

-- ---------------------------------------------------------------------------
-- updated_at triggers
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['profiles','syllabus_nodes','lessons','authors','movements','critics','theorists',
                           'works','concepts','terms','exam_sessions','exam_settings','questions','tests','notes'] loop
    execute format('create trigger %I before update on public.%I for each row execute function public.set_updated_at()',
                   t || '_updated_at', t);
  end loop;
end $$;

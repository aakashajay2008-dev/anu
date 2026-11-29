import { useEffect, useState, type FormEvent } from 'react';
import type { User } from '@supabase/supabase-js';
import {
  BookOpen,
  Compass,
  HelpCircle,
  LogIn,
  LogOut,
  Search,
  Sparkles,
  Wrench,
} from 'lucide-react';
import { AuthModal } from './components/AuthModal';
import { GeminiTutorTab } from './components/GeminiTutorTab';
import { LessonsTab } from './components/LessonsTab';
import { OverviewTab } from './components/OverviewTab';
import { PracticeTab } from './components/PracticeTab';
import { checkGeminiStatus, type GeminiStatus } from './lib/gemini';
import {
  SAMPLE_EXAM_SETTINGS,
  SAMPLE_LESSONS,
  SAMPLE_QUESTIONS,
  SAMPLE_SYLLABUS,
} from './lib/sampleData';
import { isSupabaseConfigured, supabase } from './lib/supabase';
import type {
  ExamSetting,
  GlobalSearchResult,
  Lesson,
  Question,
  SyllabusCoverage,
  SyllabusProgressSummary,
} from './types/database';

type TabKey = 'overview' | 'lessons' | 'practice' | 'tutor' | 'setup';

export function App() {
  const [tab, setTab] = useState<TabKey>('overview');
  const [user, setUser] = useState<User | null>(null);
  const [showAuth, setShowAuth] = useState(false);

  const [summaries, setSummaries] = useState<SyllabusProgressSummary[]>([]);
  const [examSettings, setExamSettings] = useState<ExamSetting[]>(SAMPLE_EXAM_SETTINGS);
  const [coverage, setCoverage] = useState<SyllabusCoverage[]>(SAMPLE_SYLLABUS);
  const [lessons, setLessons] = useState<Lesson[]>(SAMPLE_LESSONS);
  const [questions, setQuestions] = useState<Question[]>(SAMPLE_QUESTIONS);
  const [geminiStatus, setGeminiStatus] = useState<GeminiStatus>({
    configured: false,
    model: 'gemini-2.5-flash',
  });

  const [searchQuery, setSearchQuery] = useState('');
  const [searchResults, setSearchResults] = useState<GlobalSearchResult[] | null>(null);
  const [aiDraft, setAiDraft] = useState<{ context: string; prompt: string }>({
    context: '',
    prompt: '',
  });
  const [loadingData, setLoadingData] = useState(false);

  useEffect(() => {
    void checkGeminiStatus().then(setGeminiStatus);
  }, []);

  useEffect(() => {
    if (!supabase) return;

    supabase.auth.getUser().then(({ data }) => setUser(data.user ?? null));
    const { data: sub } = supabase.auth.onAuthStateChange((_evt, session) => {
      setUser(session?.user ?? null);
    });

    async function loadContent() {
      if (!supabase) return;
      setLoadingData(true);
      try {
        const [sumRes, setRes, covRes, lesRes, qRes] = await Promise.all([
          supabase.from('syllabus_progress_summary').select('*'),
          supabase.from('exam_settings').select('*'),
          supabase.from('syllabus_node_coverage').select('*').order('sort_order'),
          supabase
            .from('lessons')
            .select('*, lesson_sections(*), flashcards(*)')
            .order('created_at', { ascending: false }),
          supabase
            .from('questions')
            .select('*, question_options(*)')
            .order('created_at', { ascending: false })
            .limit(50),
        ]);

        if (sumRes.data) setSummaries(sumRes.data as SyllabusProgressSummary[]);
        if (setRes.data?.length) setExamSettings(setRes.data as ExamSetting[]);
        if (covRes.data?.length) setCoverage(covRes.data as SyllabusCoverage[]);
        if (lesRes.data?.length) setLessons(lesRes.data as Lesson[]);
        if (qRes.data?.length) setQuestions(qRes.data as Question[]);
      } finally {
        setLoadingData(false);
      }
    }

    void loadContent();
    return () => sub.subscription.unsubscribe();
  }, []);

  async function handleSearch(e: FormEvent) {
    e.preventDefault();
    const q = searchQuery.trim();
    if (q.length < 2) {
      setSearchResults(null);
      return;
    }
    if (!supabase) {
      const localMatches: GlobalSearchResult[] = lessons
        .filter((l) => l.title.toLowerCase().includes(q.toLowerCase()))
        .map((l) => ({
          entity_type: 'lesson',
          entity_id: l.id,
          title: l.title,
          snippet: l.summary ?? '',
          url_path: `/lessons/${l.slug}`,
          badge: l.is_sample ? 'Sample lesson' : 'Lesson',
          rank: 1,
        }));
      setSearchResults(localMatches);
      return;
    }
    const { data } = await supabase.rpc('global_search', { p_query: q });
    setSearchResults((data as GlobalSearchResult[]) ?? []);
  }

  function handleAskAi(context: string, prompt: string) {
    setAiDraft({ context, prompt });
    setTab('tutor');
  }

  return (
    <div className="app-shell">
      <header className="topbar">
        <div className="container topbar-inner">
          <div className="brand">
            <BookOpen size={22} />
            <div>
              <strong>NET Literature Hub</strong>
              <span className="muted small">UGC NET Paper 1 &amp; English</span>
            </div>
          </div>

          <form onSubmit={handleSearch} className="search-form">
            <Search size={16} />
            <input
              type="search"
              value={searchQuery}
              onChange={(e) => {
                setSearchQuery(e.target.value);
                if (!e.target.value.trim()) setSearchResults(null);
              }}
              placeholder="Search lessons, works, authors, PYQs..."
            />
          </form>

          <div className="row gap-sm">
            {user ? (
              <>
                <span className="pill">{user.email}</span>
                <button
                  type="button"
                  className="btn secondary"
                  onClick={() => supabase?.auth.signOut()}
                >
                  <LogOut size={15} /> Sign out
                </button>
              </>
            ) : (
              <button
                type="button"
                className="btn primary"
                onClick={() => setShowAuth(true)}
              >
                <LogIn size={15} /> Sign in
              </button>
            )}
          </div>
        </div>

        <nav className="container nav-tabs" aria-label="Primary">
          <button
            type="button"
            className={`nav-tab ${tab === 'overview' ? 'active' : ''}`}
            onClick={() => setTab('overview')}
          >
            <Compass size={15} /> Overview
          </button>
          <button
            type="button"
            className={`nav-tab ${tab === 'lessons' ? 'active' : ''}`}
            onClick={() => setTab('lessons')}
          >
            <BookOpen size={15} /> Lessons
          </button>
          <button
            type="button"
            className={`nav-tab ${tab === 'practice' ? 'active' : ''}`}
            onClick={() => setTab('practice')}
          >
            <HelpCircle size={15} /> Practice Quiz
          </button>
          <button
            type="button"
            className={`nav-tab ${tab === 'tutor' ? 'active' : ''}`}
            onClick={() => setTab('tutor')}
          >
            <Sparkles size={15} /> Gemini AI Tutor
          </button>
          <button
            type="button"
            className={`nav-tab ${tab === 'setup' ? 'active' : ''}`}
            onClick={() => setTab('setup')}
          >
            <Wrench size={15} /> Setup &amp; Status
          </button>
        </nav>
      </header>

      <main className="container main-content">
        {!isSupabaseConfigured && (
          <div className="alert warning mb-4">
            Running in <strong>sample preview mode</strong>. Copy{' '}
            <code>.env.example</code> to <code>.env.local</code> and add your Supabase &amp; Google Gemini credentials to connect live data.
          </div>
        )}

        {searchResults && (
          <section className="card mb-4 stack">
            <div className="row-between">
              <h3>Search Results ({searchResults.length})</h3>
              <div className="row gap-sm">
                <button
                  type="button"
                  className="btn secondary small"
                  onClick={() => {
                    handleAskAi('', `Search and explain: "${searchQuery}" for UGC NET with key concepts and exam takeaways.`);
                    setSearchResults(null);
                  }}
                >
                  <Sparkles size={14} /> Search with Gemini 3.8 Flash
                </button>
                <button
                  type="button"
                  className="link-btn"
                  onClick={() => setSearchResults(null)}
                >
                  Clear
                </button>
              </div>
            </div>
            {searchResults.length === 0 ? (
              <p className="muted">No matching published content in database. Click "Search with Gemini 3.8 Flash" above to generate an instant explanation.</p>
            ) : (
              <div className="stack-sm">
                {searchResults.map((r) => (
                  <div key={`${r.entity_type}-${r.entity_id}`} className="subcard">
                    <div className="row-between">
                      <strong>{r.title}</strong>
                      <span className="pill">{r.badge}</span>
                    </div>
                    {r.snippet && <p className="muted small">{r.snippet}</p>}
                  </div>
                ))}
              </div>
            )}
          </section>
        )}

        {loadingData ? (
          <div className="card">
            <p className="muted">Loading content from Supabase...</p>
          </div>
        ) : (
          <>
            {tab === 'overview' && (
              <OverviewTab
                summaries={summaries}
                examSettings={examSettings}
                coverage={coverage}
                isDemo={!isSupabaseConfigured}
              />
            )}
            {tab === 'lessons' && (
              <LessonsTab
                lessons={lessons}
                userId={user?.id ?? null}
                onAskAi={handleAskAi}
              />
            )}
            {tab === 'practice' && (
              <PracticeTab
                questions={questions}
                userId={user?.id ?? null}
                isDemo={!isSupabaseConfigured}
                onRequireAuth={() => setShowAuth(true)}
                onAskAi={handleAskAi}
              />
            )}
            {tab === 'tutor' && (
              <GeminiTutorTab
                key={`${aiDraft.context}-${aiDraft.prompt}`}
                status={geminiStatus}
                initialContext={aiDraft.context}
                initialPrompt={aiDraft.prompt}
              />
            )}
            {tab === 'setup' && (
              <section className="card stack">
                <h2>Configuration &amp; Deployment Checklist</h2>
                <div className="grid-2">
                  <div className="subcard">
                    <h3>Connections</h3>
                    <ul className="checklist">
                      <li>
                        Supabase Client:{' '}
                        <strong>{isSupabaseConfigured ? 'Configured' : 'Not configured'}</strong>
                      </li>
                      <li>
                        Google Gemini API:{' '}
                        <strong>{geminiStatus.configured ? 'Connected' : 'Missing GEMINI_API_KEY'}</strong>
                      </li>
                      <li>
                        Google Sign-In (OAuth):{' '}
                        <strong>{isSupabaseConfigured ? 'Ready via Supabase Auth' : 'Needs Supabase'}</strong>
                      </li>
                    </ul>
                  </div>
                  <div className="subcard">
                    <h3>Quick Commands</h3>
                    <pre className="code-block">
{`cp .env.example .env.local
npm install
npm run dev          # http://localhost:5173
npm run build        # production bundle`}
                    </pre>
                  </div>
                </div>
              </section>
            )}
          </>
        )}
      </main>

      {showAuth && <AuthModal onClose={() => setShowAuth(false)} />}
    </div>
  );
}

export default App;

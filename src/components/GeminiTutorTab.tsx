import { useState, type FormEvent } from 'react';
import { Copy, Search, Send, Sparkles } from 'lucide-react';
import { askGemini, type GeminiStatus } from '../lib/gemini';

interface GeminiTutorTabProps {
  status: GeminiStatus;
  initialContext?: string;
  initialPrompt?: string;
}

const STARTER_PROMPTS = [
  'Summarize T. S. Eliot’s "Tradition and the Individual Talent" for UGC NET Paper 2.',
  'Explain Indian Logic (Pramanas: Pratyaksha, Anumana, Upamana, Shabda) for Paper 1.',
  'Compare Structuralism and Post-Structuralism with key theorists and texts.',
  'Explain Bloom’s Taxonomy and evaluation types (Formative vs Summative vs Diagnostic).',
  'What are the 17 Sustainable Development Goals (SDGs) relevant to UGC NET Paper 1?',
  'Explain Homi Bhabha’s concepts: Mimicry, Hybridity, and Third Space.',
];

export function GeminiTutorTab({
  status,
  initialContext = '',
  initialPrompt = '',
}: GeminiTutorTabProps) {
  const [context, setContext] = useState(initialContext);
  const [prompt, setPrompt] = useState(initialPrompt);
  const [selectedModel, setSelectedModel] = useState<string>('gemini-3.8-flash');
  const [searchMode, setSearchMode] = useState<boolean>(true);
  const [answer, setAnswer] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const models = status.availableModels || [
    { id: 'gemini-3.8-flash', name: 'Gemini 3.8 Flash (Smart & Comprehensive)' },
    { id: 'gemini-3.5-flash', name: 'Gemini 3.5 Flash (Fast & Capable)' },
    { id: 'gemini-3.5-flash-lite', name: 'Gemini 3.5 Flash Lite (Ultra Fast)' },
    { id: 'gemini-2.5-pro', name: 'Gemini 2.5 Pro (Deep Reasoning)' },
  ];

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!prompt.trim()) return;
    setError(null);
    setLoading(true);
    try {
      const res = await askGemini(prompt, context, selectedModel, searchMode);
      setAnswer(res.text);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Gemini request failed.');
    } finally {
      setLoading(false);
    }
  }

  function handleCopy() {
    if (!answer) return;
    void navigator.clipboard.writeText(answer);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  return (
    <div className="stack-lg">
      <section className="card stack">
        <div className="row-between wrap">
          <div>
            <h2>Google Gemini 3.8 Flash — AI Search &amp; Study Tutor</h2>
            <p className="muted small">
              Search any UGC NET Paper 1 or English Literature topic to get an instant, authoritative explanation with syllabus alignment and practice MCQs.
            </p>
          </div>
          <div className="row gap-sm">
            <span className={`badge ${status.configured ? 'ok' : 'warn'}`}>
              <Sparkles size={14} />{' '}
              {status.configured ? `API Connected (${selectedModel})` : 'API key missing'}
            </span>
          </div>
        </div>

        {/* Model Selector & Search Mode Toggle */}
        <div className="subcard row-between wrap gap-sm">
          <div className="row gap-sm">
            <label className="row gap-sm" style={{ cursor: 'pointer' }}>
              <input
                type="checkbox"
                checked={searchMode}
                onChange={(e) => setSearchMode(e.target.checked)}
              />
              <span style={{ fontWeight: 600 }}>
                <Search size={14} className="inline-icon" /> Search &amp; Comprehensive Answer Mode
              </span>
            </label>
          </div>

          <div className="row gap-sm">
            <span className="small muted">Model:</span>
            <select
              value={selectedModel}
              onChange={(e) => setSelectedModel(e.target.value)}
              className="btn"
              style={{ padding: '0.3rem 0.6rem', fontSize: '0.85rem' }}
            >
              {models.map((m) => (
                <option key={m.id} value={m.id}>
                  {m.name}
                </option>
              ))}
            </select>
          </div>
        </div>

        {/* Quick prompt chips */}
        <div className="stack-sm">
          <span className="small muted">Quick search topics:</span>
          <div className="row wrap gap-sm">
            {STARTER_PROMPTS.map((sp) => (
              <button
                key={sp}
                type="button"
                className="chip"
                onClick={() => setPrompt(sp)}
              >
                {sp}
              </button>
            ))}
          </div>
        </div>

        <form onSubmit={handleSubmit} className="stack">
          {context && (
            <label className="field">
              <span className="row-between">
                <span>Attached Lesson / Question Context</span>
                <button
                  type="button"
                  className="link-btn small"
                  onClick={() => setContext('')}
                >
                  Clear context
                </button>
              </span>
              <textarea
                rows={3}
                value={context}
                onChange={(e) => setContext(e.target.value)}
              />
            </label>
          )}

          <label className="field">
            <span>
              {searchMode
                ? 'Search Topic / Exam Question / Concept'
                : 'Ask Gemini a Study Question'}
            </span>
            <textarea
              rows={4}
              required
              value={prompt}
              onChange={(e) => setPrompt(e.target.value)}
              placeholder="e.g. 'Explain Coleridge Biographia Literaria Chapter 13 Primary vs Secondary Imagination', 'Teaching Aptitude levels of teaching', or paste a PYQ to solve..."
            />
          </label>

          <div className="row-between">
            <span className="muted small">
              Powered by <strong>{selectedModel}</strong>
            </span>
            <button
              type="submit"
              className="btn primary"
              disabled={loading || !status.configured}
            >
              {loading ? (
                <>
                  <Sparkles size={15} /> Searching &amp; Generating...
                </>
              ) : searchMode ? (
                <>
                  <Search size={15} /> Search &amp; Get Answer
                </>
              ) : (
                <>
                  <Send size={15} /> Ask Gemini
                </>
              )}
            </button>
          </div>
        </form>

        {error && <div className="alert error">{error}</div>}

        {answer && (
          <div className="subcard stack">
            <div className="row-between">
              <div className="row gap-sm">
                <Sparkles size={18} />
                <h3 style={{ margin: 0 }}>Answer &amp; Study Notes ({selectedModel})</h3>
              </div>
              <button type="button" className="btn secondary small" onClick={handleCopy}>
                <Copy size={14} /> {copied ? 'Copied!' : 'Copy Answer'}
              </button>
            </div>
            <div className="pre-wrap" style={{ lineHeight: 1.65 }}>
              {answer}
            </div>
          </div>
        )}
      </section>
    </div>
  );
}

import { useState, type FormEvent } from 'react';
import { Send, Sparkles } from 'lucide-react';
import { askGemini, type GeminiStatus } from '../lib/gemini';

interface GeminiTutorTabProps {
  status: GeminiStatus;
  initialContext?: string;
  initialPrompt?: string;
}

const STARTER_PROMPTS = [
  'Summarize T. S. Eliot’s "Tradition and the Individual Talent" for UGC NET Paper 2.',
  'Compare Structuralism and Post-Structuralism with key theorists and texts.',
  'Create 3 formative vs summative assessment MCQs for UGC NET Paper 1.',
];

export function GeminiTutorTab({
  status,
  initialContext = '',
  initialPrompt = '',
}: GeminiTutorTabProps) {
  const [context, setContext] = useState(initialContext);
  const [prompt, setPrompt] = useState(initialPrompt);
  const [answer, setAnswer] = useState<string | null>(null);
  const [usedModel, setUsedModel] = useState<string>(status.model);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!prompt.trim()) return;
    setError(null);
    setLoading(true);
    try {
      const res = await askGemini(prompt, context);
      setAnswer(res.text);
      setUsedModel(res.model);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Gemini request failed.');
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="stack-lg">
      <section className="card stack">
        <div className="row-between wrap">
          <div>
            <h2>Google Gemini Study Tutor</h2>
            <p className="muted small">
              Calls <code>/api/gemini</code> (server-side proxy so <code>GEMINI_API_KEY</code> is never exposed in the browser).
            </p>
          </div>
          <span className={`badge ${status.configured ? 'ok' : 'warn'}`}>
            <Sparkles size={14} />{' '}
            {status.configured ? `Connected (${status.model})` : 'API key not set'}
          </span>
        </div>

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

        <form onSubmit={handleSubmit} className="stack">
          {context && (
            <label className="field">
              <span>Attached Lesson / Question Context</span>
              <textarea
                rows={3}
                value={context}
                onChange={(e) => setContext(e.target.value)}
              />
            </label>
          )}

          <label className="field">
            <span>Ask about UGC NET Paper 1 or English Literature</span>
            <textarea
              rows={4}
              required
              value={prompt}
              onChange={(e) => setPrompt(e.target.value)}
              placeholder="Ask for concept explanations, chronology, literary theory comparisons, or practice MCQs..."
            />
          </label>

          <div className="row-between">
            <span className="muted small">Model: {usedModel}</span>
            <button type="submit" className="btn primary" disabled={loading}>
              <Send size={15} /> {loading ? 'Thinking...' : 'Ask Gemini'}
            </button>
          </div>
        </form>

        {error && <div className="alert error">{error}</div>}

        {answer && (
          <div className="subcard">
            <h3>Gemini Response</h3>
            <div className="pre-wrap">{answer}</div>
          </div>
        )}
      </section>
    </div>
  );
}

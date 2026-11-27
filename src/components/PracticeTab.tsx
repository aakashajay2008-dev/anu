import { useState } from 'react';
import { CheckCircle2, Play, Sparkles, XCircle } from 'lucide-react';
import type { AttemptResult, Question, RevealAnswerResult } from '../types/database';
import { SAMPLE_ANSWERS } from '../lib/sampleData';
import { supabase } from '../lib/supabase';

interface PracticeTabProps {
  questions: Question[];
  userId: string | null;
  isDemo: boolean;
  onRequireAuth: () => void;
  onAskAi: (context: string, prompt: string) => void;
}

export function PracticeTab({
  questions,
  userId,
  isDemo,
  onRequireAuth,
  onAskAi,
}: PracticeTabProps) {
  const [selectedAnswers, setSelectedAnswers] = useState<Record<string, string>>({});
  const [revealed, setRevealed] = useState<Record<string, RevealAnswerResult>>({});
  const [attemptId, setAttemptId] = useState<string | null>(null);
  const [attemptResult, setAttemptResult] = useState<AttemptResult | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  async function handleReveal(q: Question) {
    setError(null);
    if (isDemo || !supabase || q.is_sample) {
      const sample = SAMPLE_ANSWERS[q.id];
      if (sample) {
        setRevealed((prev) => ({ ...prev, [q.id]: sample }));
        return;
      }
    }
    if (!supabase) return;
    setBusyId(q.id);
    try {
      const { data, error: rpcErr } = await supabase.rpc('reveal_answer', {
        p_question_id: q.id,
      });
      if (rpcErr) throw rpcErr;
      const row = Array.isArray(data) ? data[0] : data;
      if (row) {
        setRevealed((prev) => ({ ...prev, [q.id]: row as RevealAnswerResult }));
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Could not reveal answer.');
    } finally {
      setBusyId(null);
    }
  }

  async function handleStartAttempt() {
    if (!userId || !supabase) {
      onRequireAuth();
      return;
    }
    setError(null);
    setAttemptResult(null);
    try {
      const paper = questions[0]?.paper ?? 'paper1';
      const { data, error: rpcErr } = await supabase.rpc('start_attempt', {
        p_paper: paper,
        p_count: Math.min(questions.length || 10, 20),
      });
      if (rpcErr) throw rpcErr;
      setAttemptId(data as string);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Could not start scored attempt.');
    }
  }

  async function handleSelectOption(q: Question, label: string) {
    setSelectedAnswers((prev) => ({ ...prev, [q.id]: label }));
    if (attemptId && supabase) {
      await supabase.rpc('save_answer', {
        p_attempt_id: attemptId,
        p_question_id: q.id,
        p_label: label,
        p_marked: false,
        p_time_spent: 10,
      });
    }
  }

  async function handleSubmitAttempt() {
    if (!attemptId || !supabase) return;
    setError(null);
    try {
      const { data, error: rpcErr } = await supabase.rpc('submit_attempt', {
        p_attempt_id: attemptId,
      });
      if (rpcErr) throw rpcErr;
      setAttemptResult(data as AttemptResult);
      setAttemptId(null);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Could not submit attempt.');
    }
  }

  return (
    <div className="stack-lg">
      <div className="card row-between wrap">
        <div>
          <h2>Practice & Server-Scored Attempts</h2>
          <p className="muted small">
            Untimed practice uses <code>reveal_answer()</code>. Signed-in users can start a server-scored attempt via <code>start_attempt()</code> &amp; <code>submit_attempt()</code>.
          </p>
        </div>
        <div className="row gap-sm">
          {!isDemo && !attemptId && (
            <button type="button" className="btn primary" onClick={handleStartAttempt}>
              <Play size={15} /> {userId ? 'Start Scored Attempt' : 'Sign in for Scored Attempt'}
            </button>
          )}
          {attemptId && (
            <button type="button" className="btn primary" onClick={handleSubmitAttempt}>
              Submit Attempt
            </button>
          )}
        </div>
      </div>

      {error && <div className="alert error">{error}</div>}

      {attemptResult && (
        <div className="card alert success">
          <strong>
            Score: {attemptResult.score} / {attemptResult.max_score}
          </strong>{' '}
          ({attemptResult.correct} correct, {attemptResult.wrong} wrong, {attemptResult.unanswered} unanswered)
          {!attemptResult.rules_confirmed && (
            <span className="small"> — Marked using unconfirmed placeholder rules.</span>
          )}
        </div>
      )}

      {questions.length === 0 ? (
        <div className="card">
          <p className="muted">No published questions available yet.</p>
        </div>
      ) : (
        questions.map((q, idx) => {
          const chosen = selectedAnswers[q.id];
          const answer = revealed[q.id];
          const options = (q.question_options ?? [])
            .slice()
            .sort((a, b) => a.label.localeCompare(b.label));

          return (
            <section key={q.id} className="card stack">
              <div className="row-between wrap">
                <div className="row gap-sm">
                  <span className="pill">Q{idx + 1}</span>
                  <span className="pill">{q.category}</span>
                  {q.is_sample && <span className="badge warn">Sample</span>}
                </div>
                <button
                  type="button"
                  className="btn secondary"
                  onClick={() =>
                    onAskAi(
                      `Question: ${q.question_text}\nOptions:\n` +
                        options.map((o) => `${o.label}. ${o.option_text}`).join('\n'),
                      'Explain the concept tested in this question and why each option is right or wrong.',
                    )
                  }
                >
                  <Sparkles size={15} /> Explain with Gemini
                </button>
              </div>

              <p className="question-text">{q.question_text}</p>

              <div className="stack-sm">
                {options.map((opt) => {
                  const isChosen = chosen === opt.label;
                  const isRight = answer?.correct_label === opt.label;
                  const isWrongChosen = answer && isChosen && !isRight;
                  return (
                    <button
                      key={opt.label}
                      type="button"
                      className={`option-btn ${isChosen ? 'chosen' : ''} ${
                        isRight ? 'correct' : ''
                      } ${isWrongChosen ? 'wrong' : ''}`}
                      onClick={() => handleSelectOption(q, opt.label)}
                    >
                      <span className="opt-label">{opt.label}</span>
                      <span className="opt-text">{opt.option_text}</span>
                      {isRight && <CheckCircle2 size={16} className="ml-auto" />}
                      {isWrongChosen && <XCircle size={16} className="ml-auto" />}
                    </button>
                  );
                })}
              </div>

              <div className="row-between">
                <button
                  type="button"
                  className="btn secondary"
                  disabled={busyId === q.id || Boolean(attemptId)}
                  onClick={() => handleReveal(q)}
                >
                  {busyId === q.id ? 'Checking...' : 'Reveal Answer'}
                </button>
              </div>

              {answer && (
                <div className="subcard">
                  <p>
                    <strong>Correct Answer: {answer.correct_label}</strong>
                  </p>
                  {answer.explanation && <p>{answer.explanation}</p>}
                  {answer.option_explanations && (
                    <ul className="small muted">
                      {Object.entries(answer.option_explanations).map(([k, v]) => (
                        <li key={k}>
                          <strong>{k}:</strong> {v}
                        </li>
                      ))}
                    </ul>
                  )}
                </div>
              )}
            </section>
          );
        })
      )}
    </div>
  );
}

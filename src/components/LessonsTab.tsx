import { useState } from 'react';
import { BookOpen, Check, RotateCw, Sparkles } from 'lucide-react';
import type { Lesson } from '../types/database';
import { supabase } from '../lib/supabase';

interface LessonsTabProps {
  lessons: Lesson[];
  userId: string | null;
  onAskAi: (context: string, prompt: string) => void;
}

export function LessonsTab({ lessons, userId, onAskAi }: LessonsTabProps) {
  const [selectedId, setSelectedId] = useState<string>(lessons[0]?.id ?? '');
  const [flippedIds, setFlippedIds] = useState<Record<string, boolean>>({});
  const [completedIds, setCompletedIds] = useState<Record<string, boolean>>({});
  const [saving, setSaving] = useState(false);

  const selected = lessons.find((l) => l.id === selectedId) ?? lessons[0];

  function toggleCard(id: string) {
    setFlippedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  }

  async function markCompleted(lesson: Lesson) {
    if (!supabase || !userId || lesson.is_sample) {
      setCompletedIds((prev) => ({ ...prev, [lesson.id]: true }));
      return;
    }
    setSaving(true);
    try {
      await supabase.from('progress').upsert({
        user_id: userId,
        lesson_id: lesson.id,
        completed: true,
        completed_at: new Date().toISOString(),
        last_viewed_at: new Date().toISOString(),
      });
      setCompletedIds((prev) => ({ ...prev, [lesson.id]: true }));
    } finally {
      setSaving(false);
    }
  }

  if (lessons.length === 0) {
    return (
      <div className="card">
        <p className="muted">No published lessons available yet.</p>
      </div>
    );
  }

  return (
    <div className="split-layout">
      <aside className="card sidebar-list">
        <h3>Lessons ({lessons.length})</h3>
        <div className="stack-sm">
          {lessons.map((l) => (
            <button
              key={l.id}
              type="button"
              className={`list-item ${selected?.id === l.id ? 'active' : ''}`}
              onClick={() => setSelectedId(l.id)}
            >
              <BookOpen size={16} />
              <div className="list-item-text">
                <strong>{l.title}</strong>
                <span className="muted small">
                  {l.status} {l.is_sample ? '• Sample' : ''}
                </span>
              </div>
            </button>
          ))}
        </div>
      </aside>

      {selected && (
        <article className="card stack">
          <div className="row-between wrap">
            <div>
              <div className="row gap-sm">
                <span className="pill">{selected.status}</span>
                {selected.is_sample && <span className="badge warn">Sample content</span>}
              </div>
              <h2>{selected.title}</h2>
              {selected.summary && <p className="muted">{selected.summary}</p>}
            </div>
            <div className="row gap-sm">
              <button
                type="button"
                className="btn secondary"
                onClick={() =>
                  onAskAi(
                    `Lesson: ${selected.title}\nSummary: ${selected.summary ?? ''}\n` +
                      (selected.lesson_sections ?? [])
                        .map((s) => `${s.title}: ${s.body_md}`)
                        .join('\n'),
                    `Give me 3 concise UGC NET exam takeaways and a quick memory trick for "${selected.title}".`,
                  )
                }
              >
                <Sparkles size={15} /> Ask Gemini
              </button>
              <button
                type="button"
                className="btn primary"
                disabled={saving || completedIds[selected.id]}
                onClick={() => markCompleted(selected)}
              >
                <Check size={15} />
                {completedIds[selected.id] ? 'Completed' : 'Mark complete'}
              </button>
            </div>
          </div>

          <div className="stack">
            {(selected.lesson_sections ?? [])
              .slice()
              .sort((a, b) => a.sort_order - b.sort_order)
              .map((sec) => (
                <section key={sec.id} className="subcard">
                  <h4>{sec.title}</h4>
                  <p className="pre-wrap">{sec.body_md}</p>
                </section>
              ))}
          </div>

          {(selected.flashcards?.length ?? 0) > 0 && (
            <section className="stack-sm">
              <h3>Flashcards (click to flip)</h3>
              <div className="grid-2">
                {selected.flashcards!.map((fc) => {
                  const flipped = Boolean(flippedIds[fc.id]);
                  return (
                    <button
                      key={fc.id}
                      type="button"
                      className={`flashcard ${flipped ? 'flipped' : ''}`}
                      onClick={() => toggleCard(fc.id)}
                    >
                      <div className="row-between">
                        <span className="small muted">{flipped ? 'Answer' : 'Prompt'}</span>
                        <RotateCw size={14} />
                      </div>
                      <p>{flipped ? fc.back : fc.front}</p>
                    </button>
                  );
                })}
              </div>
            </section>
          )}
        </article>
      )}
    </div>
  );
}

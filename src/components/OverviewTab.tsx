import { AlertTriangle, CheckCircle2, FileText, HelpCircle } from 'lucide-react';
import type {
  ExamSetting,
  SyllabusCoverage,
  SyllabusProgressSummary,
} from '../types/database';

interface OverviewTabProps {
  summaries: SyllabusProgressSummary[];
  examSettings: ExamSetting[];
  coverage: SyllabusCoverage[];
  isDemo: boolean;
}

const PAPER_LABELS: Record<string, string> = {
  paper1: 'Paper 1 — Teaching & Research Aptitude',
  paper2_english: 'Paper 2 — English Literature',
};

export function OverviewTab({
  summaries,
  examSettings,
  coverage,
  isDemo,
}: OverviewTabProps) {
  return (
    <div className="stack-lg">
      <section className="card">
        <div className="section-head">
          <div>
            <h2>Syllabus Coverage</h2>
            <p className="muted small">
              Honest completion metrics from <code>syllabus_progress_summary</code> (excludes sample data and never rounds up).
            </p>
          </div>
          {isDemo && <span className="badge warn">Sample preview</span>}
        </div>

        {summaries.length === 0 ? (
          <div className="empty-state">
            <p>
              No official syllabus nodes imported yet. Sample nodes are hidden from official progress metrics so an empty syllabus never reports 100%.
            </p>
          </div>
        ) : (
          <div className="grid-2">
            {summaries.map((s) => (
              <div key={s.paper} className="subcard">
                <div className="row-between">
                  <h3>{PAPER_LABELS[s.paper] ?? s.paper}</h3>
                  <span className="pill">{s.pct_verified_or_published}% verified</span>
                </div>
                <div className="progress-bar" aria-label="Completion">
                  <div
                    className="progress-fill"
                    style={{ width: `${Math.min(100, s.pct_verified_or_published)}%` }}
                  />
                </div>
                <div className="stats-row small muted">
                  <span>Topics: {s.total_topics}</span>
                  <span>Published: {s.published}</span>
                  <span>Verified: {s.verified}</span>
                  <span>Drafted: {s.drafted}</span>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      <section className="card">
        <div className="section-head">
          <div>
            <h2>Exam Marking Rules</h2>
            <p className="muted small">
              Driven by <code>exam_settings</code> in PostgreSQL rather than hardcoded constants.
            </p>
          </div>
        </div>
        <div className="grid-2">
          {examSettings.map((es) => (
            <div key={es.paper} className="subcard">
              <div className="row-between">
                <h3>{PAPER_LABELS[es.paper] ?? es.paper}</h3>
                {es.is_confirmed ? (
                  <span className="badge ok">
                    <CheckCircle2 size={14} /> Confirmed
                  </span>
                ) : (
                  <span className="badge warn">
                    <AlertTriangle size={14} /> Placeholder
                  </span>
                )}
              </div>
              <dl className="kv-list">
                <div>
                  <dt>Questions</dt>
                  <dd>{es.total_questions ?? '—'}</dd>
                </div>
                <div>
                  <dt>Marks / correct</dt>
                  <dd>{es.marks_per_correct ?? '—'}</dd>
                </div>
                <div>
                  <dt>Negative marks</dt>
                  <dd>{es.negative_marks}</dd>
                </div>
              </dl>
              {es.notes && <p className="muted small">{es.notes}</p>}
            </div>
          ))}
        </div>
      </section>

      <section className="card">
        <div className="section-head">
          <div>
            <h2>Syllabus Nodes ({coverage.length})</h2>
            <p className="muted small">Live view of <code>syllabus_node_coverage</code>.</p>
          </div>
        </div>
        {coverage.length === 0 ? (
          <p className="muted">No syllabus nodes found.</p>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Code</th>
                  <th>Topic</th>
                  <th>Status</th>
                  <th>Lessons</th>
                  <th>Questions</th>
                </tr>
              </thead>
              <tbody>
                {coverage.map((node) => (
                  <tr key={node.id}>
                    <td><code>{node.code}</code></td>
                    <td>
                      {node.title}
                      {node.is_sample && <span className="badge warn ml-2">Sample</span>}
                    </td>
                    <td><span className="pill">{node.content_status}</span></td>
                    <td><FileText size={14} className="inline-icon" /> {node.lesson_count}</td>
                    <td><HelpCircle size={14} className="inline-icon" /> {node.question_count}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}

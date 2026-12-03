import React, { useEffect, useMemo, useRef, useState } from "react";
import { Link } from "react-router-dom";
import { namesMatch } from "./signedCopy";

// Headings in our documents look like "ARTICLE 4: TITLE" or "7. TITLE IN CAPITALS".
const HEADING = /^(ARTICLE\s+\w+\s*[:.].+|\d+\.\s+[A-Z][A-Z’' ,&-]{3,})$/;

function parseBody(body) {
  const blocks = String(body || "")
    .split("\n")
    .map((text, i) => ({ text, id: `s${i}`, heading: HEADING.test(text.trim()) }));
  return { blocks, headings: blocks.filter((b) => b.heading) };
}

function readingMinutes(body) {
  return Math.max(1, Math.round(String(body || "").split(/\s+/).length / 200));
}

// One document at a time: scrollable reader with progress and a jump-to menu,
// then a tick-and-type-your-name signature step.
function DocumentStep({ doc, fullName, isLast, submitLabel, submitting, read, onRead, onBack, onSigned }) {
  const panel = useRef(null);
  const [progress, setProgress] = useState(0);
  const [accepted, setAccepted] = useState(false);
  const [typed, setTyped] = useState("");
  const { blocks, headings } = useMemo(() => parseBody(doc.body), [doc.body]);
  const short = String(doc.body || "").length < 3000;

  function check() {
    const el = panel.current;
    if (!el) return;
    const max = el.scrollHeight - el.clientHeight;
    const p = max <= 8 ? 1 : el.scrollTop / max;
    setProgress(p);
    if (p >= 0.97) onRead();
  }

  useEffect(() => {
    check();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [doc.id]);

  function jump(id) {
    const el = panel.current && panel.current.querySelector(`[data-sid="${id}"]`);
    if (el) panel.current.scrollTo({ top: el.offsetTop - panel.current.offsetTop - 8, behavior: "smooth" });
  }

  const nameOk = namesMatch(typed, fullName);
  const canProceed = read && accepted && nameOk && !submitting;

  return (
    <div className="pt-step">
      <div className="pt-step-head">
        <h2 className="pt-subtitle">{doc.title}</h2>
        <span className="pt-muted">
          Version {doc.version} · about {readingMinutes(doc.body)} min read
        </span>
      </div>

      <div className="pt-reader-tools">
        {headings.length > 3 && (
          <select
            aria-label="Jump to a section"
            defaultValue=""
            onChange={(e) => {
              if (e.target.value) jump(e.target.value);
              e.target.value = "";
            }}
          >
            <option value="" disabled>Jump to a section…</option>
            {headings.map((h) => (
              <option key={h.id} value={h.id}>{h.text.trim()}</option>
            ))}
          </select>
        )}
        <Link className="pt-link-btn" to={`/legal/${doc.slug}`} target="_blank" rel="noreferrer">
          Open in a new tab
        </Link>
      </div>

      <div className="pt-progress" aria-hidden="true">
        <div style={{ width: `${Math.round(progress * 100)}%` }} />
      </div>
      <div className="pt-reader" ref={panel} onScroll={check} tabIndex={0} aria-label={doc.title}>
        {blocks.map((b) =>
          b.heading ? (
            <h3 key={b.id} data-sid={b.id} className="pt-reader-h">{b.text.trim()}</h3>
          ) : b.text.trim() === "" ? (
            <div key={b.id} className="pt-reader-gap" />
          ) : (
            <p key={b.id} className="pt-reader-p">{b.text}</p>
          )
        )}
      </div>

      {!read && !short && <p className="pt-muted pt-reader-hint">Scroll to the end of the document to continue.</p>}

      <fieldset className="pt-sign-box" disabled={!read && !short}>
        <label className="pt-check">
          <input type="checkbox" checked={accepted} onChange={(e) => setAccepted(e.target.checked)} />
          <span>I have read and accept the <strong>{doc.title}</strong></span>
        </label>
        {accepted && (
          <label className="pt-field pt-sign">
            <span>Type your full name to sign{nameOk ? " ✓" : ""}</span>
            <input
              value={typed}
              onChange={(e) => setTyped(e.target.value)}
              placeholder={fullName || "Your full name"}
              autoComplete="off"
            />
          </label>
        )}
      </fieldset>

      <div className="pt-step-actions">
        <button type="button" className="pt-btn pt-btn-ghost" onClick={onBack} disabled={submitting}>
          Back
        </button>
        <button type="button" className="pt-btn" disabled={!(canProceed || (short && accepted && nameOk && !submitting))} onClick={() => onSigned(typed.trim())}>
          {isLast ? (submitting ? "Saving…" : submitLabel) : "Next document"}
        </button>
      </div>
    </div>
  );
}

export default function SigningFlow({ docs, fullName, submitting, submitLabel, onBack, onComplete, error }) {
  const [idx, setIdx] = useState(0);
  const [read, setRead] = useState({});
  const [signed, setSigned] = useState({});
  const doc = docs[idx];
  if (!doc) return null;

  function handleSigned(name) {
    const next = { ...signed, [doc.id]: name };
    setSigned(next);
    if (idx < docs.length - 1) setIdx(idx + 1);
    else onComplete(next);
  }

  return (
    <div className="pt-flow">
      <ol className="pt-stepper">
        {docs.map((d, i) => (
          <li key={d.id} className={i === idx ? "current" : signed[d.id] ? "done" : ""}>
            <span className="pt-stepper-dot">{signed[d.id] ? "✓" : i + 1}</span>
            <span className="pt-stepper-label">{d.title}</span>
          </li>
        ))}
      </ol>
      <p className="pt-muted">
        Document {idx + 1} of {docs.length}. Typing your name is your electronic signature. We record
        your name, the date and time, and the version you signed, and you can download a signed copy
        from your portal at any time.
      </p>
      <DocumentStep
        key={doc.id}
        doc={doc}
        fullName={fullName}
        isLast={idx === docs.length - 1}
        submitLabel={submitLabel}
        submitting={submitting}
        read={!!read[doc.id]}
        onRead={() => !read[doc.id] && setRead((r) => ({ ...r, [doc.id]: true }))}
        onBack={idx === 0 ? onBack : () => setIdx(idx - 1)}
        onSigned={handleSigned}
      />
      {error && <p className="pt-error">{error}</p>}
    </div>
  );
}

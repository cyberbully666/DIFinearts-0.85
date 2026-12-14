import React, { useEffect, useState } from "react";
import { Link, useLocation } from "react-router-dom";
import "./ArtistInvite.css";

/*
  TEMPORARY artist sign-up invitation.
  To switch it off: set ENABLED to false (or delete the <ArtistInvite /> line in App.js).
  A visitor who closes it will not see it again for REMEMBER_DAYS days.
*/
const ENABLED = true;
const SHOW_AFTER_MS = 5000;
const REMEMBER_DAYS = 7;
const STORAGE_KEY = "difinearts-artist-invite-closed";

// Pages where the invitation would be pointless or in the way.
const HIDDEN_ON = ["/artists", "/portal", "/admin", "/legal"];

function wasClosedRecently() {
  try {
    const t = Number(window.localStorage.getItem(STORAGE_KEY));
    return t && Date.now() - t < REMEMBER_DAYS * 24 * 60 * 60 * 1000;
  } catch (e) {
    return false;
  }
}

function rememberClosed() {
  try {
    window.localStorage.setItem(STORAGE_KEY, String(Date.now()));
  } catch (e) {
    /* storage unavailable: it just won't be remembered */
  }
}

export default function ArtistInvite() {
  const { pathname } = useLocation();
  const [ready, setReady] = useState(false);
  const [closed, setClosed] = useState(false);

  useEffect(() => {
    if (!ENABLED || wasClosedRecently()) return undefined;
    const timer = setTimeout(() => setReady(true), SHOW_AFTER_MS);
    return () => clearTimeout(timer);
  }, []);

  useEffect(() => {
    if (!ready || closed) return undefined;
    const onKey = (e) => {
      if (e.key === "Escape") close();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [ready, closed]);

  function close() {
    setClosed(true);
    rememberClosed();
  }

  const hidden = HIDDEN_ON.some((p) => pathname === p || pathname.startsWith(p + "/"));
  if (!ENABLED || !ready || closed || hidden) return null;

  return (
    <aside className="df-invite" role="complementary" aria-label="Artist sign-up">
      <button type="button" className="df-invite-close" onClick={close} aria-label="Close">
        <svg width="14" height="14" viewBox="0 0 14 14" aria-hidden="true">
          <path d="M2 2l10 10M12 2L2 12" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" />
        </svg>
      </button>
      <p className="df-invite-title">Are you an artist?</p>
      <p className="df-invite-text">
        Create an artist account and upload your work for our upcoming exhibitions.
      </p>
      <Link to="/artists/join" className="df-invite-link" onClick={rememberClosed}>
        Join as an artist
      </Link>
    </aside>
  );
}

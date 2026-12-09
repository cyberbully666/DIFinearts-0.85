// Welcome letter and registration receipt: opened in a clean printable window
// (the artist can print it or "Save as PDF" from there).
import logo from "../assets/logo.jpg";

const CONTACT_EMAIL = "difinearts.official@gmail.com";
const CONTACT_PHONES = "+91 88007 54221 / +91 80000 00341";

function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

function ist(iso, withTime = true) {
  if (!iso) return "";
  return new Date(iso).toLocaleString("en-IN", {
    timeZone: "Asia/Kolkata",
    day: "numeric",
    month: "long",
    year: "numeric",
    ...(withTime ? { hour: "2-digit", minute: "2-digit" } : {}),
  }) + (withTime ? " IST" : "");
}

const STYLE = `
  body{font-family:Georgia,'Times New Roman',serif;color:#1d1d1b;margin:0;background:#f4f3ef}
  .page{max-width:760px;margin:24px auto;background:#fff;padding:56px 64px;box-shadow:0 1px 8px rgba(0,0,0,.08);line-height:1.65;font-size:15px}
  .bar{max-width:760px;margin:16px auto 0;text-align:right;font-family:Arial,sans-serif}
  .bar button{padding:8px 16px;font-size:14px;cursor:pointer}
  img.logo{height:54px;margin-bottom:8px}
  h1{font-size:22px;margin:24px 0 4px} h2{font-size:15px;margin:22px 0 6px}
  .meta{color:#555;font-size:13px}
  table{border-collapse:collapse;width:100%;font-size:13px;margin:8px 0}
  td,th{border:1px solid #ccc;padding:6px 8px;text-align:left;vertical-align:top}
  th{background:#f4f3ef;width:32%}
  .mono{font-family:Consolas,monospace;font-size:11px;word-break:break-all}
  .reg{font-size:20px;letter-spacing:.04em;font-weight:bold}
  .small{font-size:12px;color:#555;margin-top:28px}
  @media print{body{background:#fff}.bar{display:none}.page{box-shadow:none;margin:0;padding:0}}
`;

function openWindow(title, inner) {
  const w = window.open("", "_blank");
  if (!w) {
    window.alert("Please allow pop-ups for this site to open the document.");
    return;
  }
  const logoUrl = new URL(logo, window.location.origin).href;
  w.document.write(`<!doctype html><html><head><meta charset="utf-8"><title>${esc(title)}</title><style>${STYLE}</style></head><body>
  <div class="bar"><button onclick="window.print()">Print / Save as PDF</button></div>
  <div class="page"><img class="logo" src="${logoUrl}" alt="DIFinearts"><div class="meta">Difinearts Collective L.L.P · 100 Shivalik Apartments, Alaknanda, New Delhi 110019<br>${esc(CONTACT_EMAIL)} · ${esc(CONTACT_PHONES)}</div>${inner}</div></body></html>`);
  w.document.close();
  w.focus();
}

export function openWelcomeLetter(profile) {
  const reg = profile.registration_number;
  openWindow(
    "Welcome to DIFinearts",
    `<h1>Welcome to DIFinearts</h1>
    <p class="meta">${esc(ist(profile.created_at, false))}${reg ? ` · Registration number ${esc(reg)}` : ""}</p>
    <p>Dear ${esc(profile.full_name || "Artist")},</p>
    <p>Welcome to DIFinearts. We are delighted to have you join our platform as an artist, and we look forward to showing your work to collectors, businesses and art lovers.</p>
    ${reg ? `<p>Your artist registration number is <span class="reg">${esc(reg)}</span>. Please quote it whenever you write to us.</p>` : ""}
    <h2>What happens next</h2>
    <p><strong>1. Profile review.</strong> Our team will review your profile. Once it is approved, your profile and your approved artworks can appear in our catalogue.</p>
    <p><strong>2. Uploading artworks.</strong> You can add artworks from your dashboard at any time. Each artwork is reviewed before it goes live. Uploading an artwork for review does not by itself consign it to us.</p>
    <p><strong>3. Detailed documents.</strong> Before we take any artwork on consignment, we will ask you to sign a more detailed document recording the artwork, its price, the commission and the other financial terms. You will always have a chance to read it first.</p>
    <p><strong>4. Your agreements.</strong> The Artist Agreement and Artist Non-Disclosure Agreement you signed are always available, with signed copies, under the Agreements tab of your dashboard.</p>
    <p>If you have any questions, write to us at ${esc(CONTACT_EMAIL)} or call ${esc(CONTACT_PHONES)}. We are glad you are here.</p>
    <p>Warm regards,<br><strong>The Team at DIFinearts</strong><br>Difinearts Collective L.L.P</p>`
  );
}

// docs: legal document records; signatures: rows from document_signatures (document_id, signed_name, signed_at, document_hash)
export function openReceipt(profile, docs, signatures) {
  const rows = (signatures || [])
    .map((s) => {
      const d = (docs || []).find((x) => x.id === s.document_id);
      return `<tr><td>${esc(d ? `${d.title} (version ${d.version})` : "Document")}</td><td>${esc(s.signed_name)}<br>${esc(ist(s.signed_at))}</td><td class="mono">${esc(s.document_hash || "not available")}</td></tr>`;
    })
    .join("");
  openWindow(
    "Acknowledgement of registration",
    `<h1>Acknowledgement of registration</h1>
    <p class="meta">Receipt for the artist's registration on the DIFinearts artist portal</p>
    <table>
      <tr><th>Registration number</th><td class="reg">${esc(profile.registration_number || "Being assigned")}</td></tr>
      <tr><th>Artist's name</th><td>${esc(profile.full_name)}</td></tr>
      <tr><th>Email</th><td>${esc(profile.email)}</td></tr>
      <tr><th>Phone</th><td>${esc(profile.phone || "")}</td></tr>
      <tr><th>City</th><td>${esc(profile.city || "")}</td></tr>
      <tr><th>Registered on</th><td>${esc(ist(profile.created_at))}</td></tr>
    </table>
    <h2>Documents signed electronically</h2>
    <table><tr><th>Document</th><th>Signed as, and when</th><th>Fingerprint (SHA-256)</th></tr>${rows || '<tr><td colspan="3">No signatures recorded.</td></tr>'}</table>
    <p class="small">Difinearts Collective L.L.P acknowledges that it has received the above registration and electronic signatures through the DIFinearts artist portal. This receipt does not mean that the artist's profile has been approved, or that any artwork has been accepted for consignment. The fingerprint identifies the exact text of each document that was signed.</p>`
  );
}

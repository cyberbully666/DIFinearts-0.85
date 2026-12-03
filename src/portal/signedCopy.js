// Helpers for electronic signatures: name matching and the downloadable signed copy.

export function normaliseName(s) {
  return (s || "").trim().replace(/\s+/g, " ").toLowerCase();
}

export function namesMatch(typed, fullName) {
  const t = normaliseName(typed);
  if (t.length < 2) return false;
  const f = normaliseName(fullName);
  return !f || t === f;
}

export function signingAgent() {
  try {
    return (navigator.userAgent || "").slice(0, 300);
  } catch (e) {
    return "";
  }
}

function istStamp(iso) {
  return new Date(iso).toLocaleString("en-IN", {
    timeZone: "Asia/Kolkata",
    day: "numeric",
    month: "long",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
  });
}

// Downloads the document text with the electronic signature record appended.
export function downloadSignedCopy(doc, signature) {
  const lines = [
    `${doc.title} (version ${doc.version})`,
    "DIFinearts Collective L.L.P",
    "",
    doc.body,
    "",
    "----------------------------------------------------------------",
    "ELECTRONIC SIGNATURE RECORD",
    `Signed by: ${signature.signed_name}`,
    `Signed on: ${istStamp(signature.signed_at)} (IST)`,
    `Document: ${doc.title}, version ${doc.version}`,
    `Document fingerprint (SHA-256): ${signature.document_hash || "not available"}`,
    "Signed electronically on the DIFinearts artist portal (difinearts.com).",
    "----------------------------------------------------------------",
    "",
  ];
  const blob = new Blob([lines.join("\n")], { type: "text/plain;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = `${doc.slug}-v${doc.version}-signed.txt`;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

import React, { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { supabase } from "../supabaseClient";
import useLegalDocuments from "./useLegalDocuments";
import { signingAgent } from "./signedCopy";
import SigningFlow from "./SigningFlow";
import "./Portal.css";

export default function ArtistJoin() {
  const navigate = useNavigate();
  const { docs, loading: docsLoading, error: docsError } = useLegalDocuments();

  const [form, setForm] = useState({
    full_name: "",
    email: "",
    phone: "",
    city: "",
    password: "",
    confirm: "",
  });
  const [step, setStep] = useState("details");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState("");
  const [checkEmail, setCheckEmail] = useState(false);

  const update = (field) => (e) => setForm({ ...form, [field]: e.target.value });

  function handleContinue(e) {
    e.preventDefault();
    setError("");
    if (form.password.length < 8) return setError("Please choose a password of at least 8 characters.");
    if (form.password !== form.confirm) return setError("The two passwords don't match.");
    if (docsLoading || docs.length === 0) return setError("The agreements are still loading. Please try again in a moment.");
    setStep("sign");
    window.scrollTo({ top: 0 });
  }

  async function createAccount(signatures) {
    setError("");
    setSubmitting(true);
    const { data, error: err } = await supabase.auth.signUp({
      email: form.email.trim(),
      password: form.password,
      options: {
        data: {
          full_name: form.full_name.trim(),
          phone: form.phone.trim(),
          city: form.city.trim(),
          accepted_documents: docs.map((d) => d.id),
          signatures,
          signing_agent: signingAgent(),
        },
      },
    });
    setSubmitting(false);

    if (err) {
      setError(
        /already registered/i.test(err.message)
          ? "An account with this email already exists. Try logging in instead."
          : err.message
      );
      return;
    }
    if (data.session) navigate("/portal");
    else setCheckEmail(true);
  }

  if (checkEmail) {
    return (
      <div className="pt-page pt-narrow">
        <h1 className="pt-title">Check your email</h1>
        <p className="pt-lead">
          We've sent a confirmation link to <strong>{form.email}</strong>. Click it, then log in to
          start adding your work.
        </p>
        <Link className="pt-btn" to="/artists/login">Go to login</Link>
      </div>
    );
  }

  if (step === "sign") {
    return (
      <div className="pt-page">
        <p className="pt-eyebrow">Step 2 of 2</p>
        <h1 className="pt-title">Review and sign</h1>
        <SigningFlow
          docs={docs}
          fullName={form.full_name}
          submitting={submitting}
          submitLabel="Sign and create account"
          onBack={() => setStep("details")}
          onComplete={createAccount}
          error={error}
        />
      </div>
    );
  }

  return (
    <div className="pt-page pt-narrow">
      <p className="pt-eyebrow">For artists · Step 1 of 2</p>
      <h1 className="pt-title">Join DIFinearts</h1>
      <p className="pt-lead">
        Create your artist account to upload your work. Our team reviews every artist and artwork
        before it appears in the catalogue.
      </p>

      <form className="pt-card pt-form" onSubmit={handleContinue}>
        <label className="pt-field">
          <span>Full name</span>
          <input required value={form.full_name} onChange={update("full_name")} autoComplete="name" />
        </label>
        <label className="pt-field">
          <span>Email</span>
          <input required type="email" value={form.email} onChange={update("email")} autoComplete="email" />
        </label>
        <div className="pt-row">
          <label className="pt-field">
            <span>Phone</span>
            <input value={form.phone} onChange={update("phone")} autoComplete="tel" />
          </label>
          <label className="pt-field">
            <span>City</span>
            <input value={form.city} onChange={update("city")} />
          </label>
        </div>
        <div className="pt-row">
          <label className="pt-field">
            <span>Password</span>
            <input required type="password" value={form.password} onChange={update("password")} autoComplete="new-password" />
          </label>
          <label className="pt-field">
            <span>Confirm password</span>
            <input required type="password" value={form.confirm} onChange={update("confirm")} autoComplete="new-password" />
          </label>
        </div>

        {error && <p className="pt-error">{error}</p>}

        {docsError && <p className="pt-error">{docsError}</p>}
        <button className="pt-btn pt-btn-block" type="submit" disabled={docsLoading}>
          Continue to agreements
        </button>
        <p className="pt-muted pt-center">Next you'll review and sign the agreements one at a time. Your account is created only after you sign.</p>
        <p className="pt-muted pt-center">
          Already have an account? <Link to="/artists/login">Log in</Link>
        </p>
      </form>
    </div>
  );
}

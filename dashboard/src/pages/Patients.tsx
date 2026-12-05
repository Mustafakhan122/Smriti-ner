import React, { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { api } from "../services/api";
import { PatientSummary } from "../types";

export const Patients: React.FC = () => {
  const [patients, setPatients] = useState<PatientSummary[]>([]);
  const [linkCode, setLinkCode] = useState("");
  const [statusMsg, setStatusMsg] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = () => {
    api
      .listPatients()
      .then(setPatients)
      .catch((err) => setError(err instanceof Error ? err.message : "Could not load patients"));
  };

  useEffect(() => {
    load();
  }, []);

  const handleLink = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setStatusMsg(null);
    try {
      await api.linkPatient(linkCode.trim());
      setLinkCode("");
      setStatusMsg("Patient linked to your caretaker roster.");
      load();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to link patient");
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h2 className="text-3xl font-bold text-slate-900">Assigned Patients</h2>
          <p className="text-base text-slate-600">
            Only patients explicitly linked to your caretaker account appear here.
          </p>
        </div>

        <form onSubmit={handleLink} className="flex items-center gap-2">
          <input
            required
            value={linkCode}
            onChange={(e) => setLinkCode(e.target.value)}
            placeholder="Patient Link Code (e.g. SMR-A1B2C3)"
            className="rounded-xl border border-slate-300 bg-white px-4 py-2.5 text-base"
          />
          <button
            type="submit"
            className="rounded-xl bg-brand-700 px-5 py-2.5 text-base font-semibold text-white hover:bg-brand-600"
          >
            Link Patient
          </button>
        </form>
      </div>

      {statusMsg && <div className="rounded-xl bg-emerald-50 border border-emerald-300 p-3 text-emerald-900">{statusMsg}</div>}
      {error && <div role="alert" className="rounded-xl bg-red-50 border border-red-300 p-3 text-red-900">{error}</div>}

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {patients.map((p) => (
          <Link
            key={p.id}
            to={`/patients/${p.id}`}
            className="hc-card block rounded-2xl border border-slate-200 bg-white p-6 shadow-sm hover:border-brand-600 transition"
          >
            <div className="flex items-start justify-between">
              <div>
                <h3 className="text-xl font-bold text-slate-900">{p.full_name}</h3>
                <p className="text-sm text-slate-600">
                  Age: {p.age ?? "N/A"} &bull; Profile: {p.baseline_profile}
                </p>
              </div>
              <span className="rounded-full bg-blue-100 px-3 py-1 text-xs font-bold text-brand-900">
                {p.preferred_language.toUpperCase()}
              </span>
            </div>
            <div className="mt-4 grid grid-cols-2 gap-2 text-sm text-slate-700">
              <div className="rounded-lg bg-slate-50 p-2.5">
                <p className="text-xs text-slate-500">Games Today</p>
                <p className="text-lg font-bold">{p.games_played_today}</p>
              </div>
              <div className="rounded-lg bg-slate-50 p-2.5">
                <p className="text-xs text-slate-500">Medicines Today</p>
                <p className="text-lg font-bold">
                  {p.reminders_completed_today}/{p.reminders_total_today}
                </p>
              </div>
            </div>
            <p className="mt-3 text-xs text-slate-500">
              Last Active: {p.last_active_at ? new Date(p.last_active_at).toLocaleDateString() : "No activity yet"}
            </p>
          </Link>
        ))}
      </div>
    </div>
  );
};

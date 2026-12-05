import React, { useEffect, useState } from "react";
import { api } from "../services/api";
import { AlertItem } from "../types";
import { SafetyBanner } from "../components/SafetyBanner";

export const Alerts: React.FC = () => {
  const [alerts, setAlerts] = useState<AlertItem[]>([]);
  const [error, setError] = useState<string | null>(null);

  const load = () => {
    api
      .listAlerts(false)
      .then(setAlerts)
      .catch((err) => setError(err instanceof Error ? err.message : "Failed to load alerts"));
  };

  useEffect(() => {
    load();
  }, []);

  const handleEvaluate = async () => {
    await api.evaluateAlerts();
    load();
  };

  const handleResolve = async (id: string) => {
    await api.resolveAlert(id);
    setAlerts((prev) => prev.filter((a) => a.id !== id));
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h2 className="text-3xl font-bold text-slate-900">Caregiver Alerts</h2>
          <p className="text-base text-slate-600">
            Configurable reminders, engagement checks, and device sync status notifications.
          </p>
        </div>
        <button
          type="button"
          onClick={handleEvaluate}
          className="rounded-xl bg-brand-700 px-5 py-2.5 text-base font-semibold text-white hover:bg-brand-600"
        >
          Refresh Alert Checks
        </button>
      </div>

      <SafetyBanner />

      {error && <div role="alert" className="rounded-xl bg-red-50 p-3 text-red-900">{error}</div>}

      {alerts.length === 0 ? (
        <div className="hc-card rounded-2xl border border-slate-200 bg-white p-6 text-slate-600">
          No active unresolved alerts for your assigned patients.
        </div>
      ) : (
        <div className="space-y-3">
          {alerts.map((a) => (
            <div
              key={a.id}
              className="hc-card flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm"
            >
              <div>
                <div className="flex items-center gap-2">
                  <span className="rounded-md bg-amber-100 px-2.5 py-0.5 text-xs font-bold uppercase text-amber-900">
                    {a.alert_type}
                  </span>
                  <span className="text-sm font-semibold text-slate-600">{a.patient_name}</span>
                </div>
                <h3 className="mt-1 text-lg font-bold text-slate-900">{a.title}</h3>
                <p className="mt-1 text-sm text-slate-700">{a.message}</p>
              </div>
              <button
                type="button"
                onClick={() => handleResolve(a.id)}
                className="shrink-0 rounded-xl border border-slate-300 px-4 py-2 text-sm font-semibold hover:bg-slate-100"
              >
                Mark Resolved
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

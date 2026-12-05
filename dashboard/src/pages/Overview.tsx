import React, { useEffect, useState } from "react";
import { api } from "../services/api";
import { CaretakerOverview, LongitudinalAnalytics } from "../types";
import { MetricCard } from "../components/MetricCard";
import { SafetyBanner } from "../components/SafetyBanner";
import { TrendChart } from "../components/TrendChart";

export const Overview: React.FC = () => {
  const [overview, setOverview] = useState<CaretakerOverview | null>(null);
  const [analytics, setAnalytics] = useState<LongitudinalAnalytics | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    Promise.all([api.getOverview(), api.getAnalytics(undefined, 4)])
      .then(([ov, an]) => {
        if (!active) return;
        setOverview(ov);
        setAnalytics(an);
      })
      .catch((err) => {
        if (active) setError(err instanceof Error ? err.message : "Failed to load overview");
      });
    return () => {
      active = false;
    };
  }, []);

  if (error) {
    return <div role="alert" className="rounded-xl bg-red-50 p-4 text-red-900">{error}</div>;
  }

  if (!overview) {
    return <div className="p-6 text-lg font-medium text-slate-600">Loading caretaker overview...</div>;
  }

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-3xl font-bold text-slate-900">Caretaker Overview</h2>
        <p className="text-base text-slate-600">
          Daily activity summary and longitudinal engagement across assigned patients.
        </p>
      </div>

      <SafetyBanner message={overview.disclaimer} />

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <MetricCard
          label="Total Patients"
          value={overview.total_patients}
          subtitle={`Active Today: ${overview.active_today} | Inactive: ${overview.inactive_today}`}
        />
        <MetricCard
          label="Games Played Today"
          value={overview.games_played_today}
          subtitle={`Avg Duration: ${overview.average_session_duration_sec}s`}
        />
        <MetricCard
          label="Medicine Reminders"
          value={overview.reminders_completed_today}
          subtitle={`Missed Today: ${overview.missed_reminders_today}`}
        />
        <MetricCard
          label="Tasks Completed"
          value={overview.tasks_completed_today}
          subtitle="Daily personal & household tasks"
        />
      </div>

      {analytics && <TrendChart data={analytics.trends} />}

      <div className="hc-card rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">
        <h3 className="text-xl font-bold text-slate-900">Recent Activity</h3>
        {overview.recent_activity.length === 0 ? (
          <p className="mt-3 text-slate-600">No recent patient activity recorded yet.</p>
        ) : (
          <ul className="mt-4 divide-y divide-slate-200">
            {overview.recent_activity.map((item, idx) => (
              <li key={`${item.patient_id}-${idx}`} className="py-3 flex items-center justify-between gap-4">
                <span className="text-base font-medium text-slate-900">{item.message}</span>
                <span className="text-sm text-slate-600">
                  {new Date(item.timestamp).toLocaleString()}
                </span>
              </li>
            ))}
          </ul>
        )}
      </div>
    </div>
  );
};

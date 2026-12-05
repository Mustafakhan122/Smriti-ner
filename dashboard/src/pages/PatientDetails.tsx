import React, { useEffect, useState } from "react";
import { useParams } from "react-router-dom";
import { api } from "../services/api";
import {
  FamilyMemberItem,
  LongitudinalAnalytics,
  MedicineItem,
  PatientSummary,
  TaskItem,
} from "../types";
import { SafetyBanner } from "../components/SafetyBanner";
import { TrendChart } from "../components/TrendChart";

export const PatientDetails: React.FC = () => {
  const { patientId } = useParams<{ patientId: string }>();
  const [patient, setPatient] = useState<PatientSummary | null>(null);
  const [analytics, setAnalytics] = useState<LongitudinalAnalytics | null>(null);
  const [medicines, setMedicines] = useState<MedicineItem[]>([]);
  const [tasks, setTasks] = useState<TaskItem[]>([]);
  const [family, setFamily] = useState<FamilyMemberItem[]>([]);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!patientId) return;
    Promise.all([
      api.getPatient(patientId),
      api.getAnalytics(patientId, 4),
      api.listMedicines(patientId),
      api.listTasks(patientId),
      api.listFamilyMembers(patientId),
    ])
      .then(([p, a, m, t, f]) => {
        setPatient(p);
        setAnalytics(a);
        setMedicines(m);
        setTasks(t);
        setFamily(f);
      })
      .catch((err) => setError(err instanceof Error ? err.message : "Failed to load patient details"));
  }, [patientId]);

  if (error) return <div role="alert" className="rounded-xl bg-red-50 p-4 text-red-900">{error}</div>;
  if (!patient) return <div className="p-6">Loading patient details...</div>;

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-3xl font-bold text-slate-900">{patient.full_name}</h2>
        <p className="text-base text-slate-600">
          Age: {patient.age ?? "N/A"} &bull; Language: {patient.preferred_language.toUpperCase()} &bull; Baseline:{" "}
          {patient.baseline_profile} &bull; Link Code: {patient.link_code}
        </p>
      </div>

      <SafetyBanner />

      {analytics && <TrendChart data={analytics.trends} />}

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        <div className="hc-card rounded-2xl border border-slate-200 bg-white p-5">
          <h3 className="text-lg font-bold text-slate-900">Medicine Reminders ({medicines.length})</h3>
          <ul className="mt-3 space-y-2 text-sm">
            {medicines.map((m) => (
              <li key={m.id} className="rounded-lg bg-slate-50 p-3 flex justify-between">
                <div>
                  <p className="font-semibold">{m.name}</p>
                  <p className="text-slate-600">{m.schedule_time} &bull; {m.dosage_text}</p>
                </div>
                <span className="font-semibold uppercase text-xs">{m.today_status}</span>
              </li>
            ))}
          </ul>
        </div>

        <div className="hc-card rounded-2xl border border-slate-200 bg-white p-5">
          <h3 className="text-lg font-bold text-slate-900">Daily Tasks ({tasks.length})</h3>
          <ul className="mt-3 space-y-2 text-sm">
            {tasks.map((t) => (
              <li key={t.id} className="rounded-lg bg-slate-50 p-3 flex justify-between">
                <div>
                  <p className="font-semibold">{t.title}</p>
                  <p className="text-slate-600">{t.task_date} {t.task_time}</p>
                </div>
                <span className="font-semibold uppercase text-xs">{t.status}</span>
              </li>
            ))}
          </ul>
        </div>

        <div className="hc-card rounded-2xl border border-slate-200 bg-white p-5">
          <h3 className="text-lg font-bold text-slate-900">Verified Family Dataset ({family.length})</h3>
          <ul className="mt-3 space-y-2 text-sm">
            {family.map((f) => (
              <li key={f.id} className="rounded-lg bg-slate-50 p-3">
                <p className="font-semibold">{f.name} ({f.relationship_label})</p>
                {f.nickname && <p className="text-slate-600">Nickname: {f.nickname}</p>}
              </li>
            ))}
          </ul>
        </div>
      </div>
    </div>
  );
};

import React, { useEffect, useState } from "react";
import { api } from "../services/api";
import { PatientSummary, ReportRow } from "../types";
import { downloadTextFile, reportsToCsv } from "../utils/export";
import { SafetyBanner } from "../components/SafetyBanner";

export const Reports: React.FC = () => {
  const [rows, setRows] = useState<ReportRow[]>([]);
  const [patients, setPatients] = useState<PatientSummary[]>([]);
  const [patientId, setPatientId] = useState("");
  const [gameSlug, setGameSlug] = useState("");
  const [difficulty, setDifficulty] = useState("");
  const [completionStatus, setCompletionStatus] = useState("");
  const [startDate, setStartDate] = useState("");
  const [endDate, setEndDate] = useState("");

  useEffect(() => {
    api.listPatients().then(setPatients).catch(() => {});
  }, []);

  useEffect(() => {
    api
      .getReports({
        patient_id: patientId || undefined,
        game_slug: gameSlug || undefined,
        difficulty: difficulty || undefined,
        completion_status: completionStatus || undefined,
        start_date: startDate || undefined,
        end_date: endDate || undefined,
      })
      .then(setRows)
      .catch(() => {});
  }, [patientId, gameSlug, difficulty, completionStatus, startDate, endDate]);

  const handleExportCsv = () => {
    downloadTextFile("smritiner_reports.csv", reportsToCsv(rows), "text/csv;charset=utf-8");
  };

  const handleExportJson = () => {
    downloadTextFile(
      "smritiner_reports.json",
      JSON.stringify({ exported_at: new Date().toISOString(), count: rows.length, records: rows }, null, 2),
      "application/json"
    );
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h2 className="text-3xl font-bold text-slate-900">Raw Performance Reports</h2>
          <p className="text-base text-slate-600">
            Filterable game sessions, reminder completion rates, and sync verification.
          </p>
        </div>

        <div className="flex gap-2">
          <button
            type="button"
            onClick={handleExportCsv}
            className="rounded-xl bg-brand-700 px-4 py-2.5 text-sm font-bold text-white hover:bg-brand-600"
          >
            Export CSV
          </button>
          <button
            type="button"
            onClick={handleExportJson}
            className="rounded-xl border border-slate-300 bg-white px-4 py-2.5 text-sm font-bold text-slate-900 hover:bg-slate-100"
          >
            Export JSON
          </button>
        </div>
      </div>

      <SafetyBanner />

      <div className="hc-card grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-6 gap-3 rounded-2xl border border-slate-200 bg-white p-4">
        <select
          aria-label="Filter by patient"
          value={patientId}
          onChange={(e) => setPatientId(e.target.value)}
          className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
        >
          <option value="">All Patients</option>
          {patients.map((p) => (
            <option key={p.id} value={p.id}>
              {p.full_name}
            </option>
          ))}
        </select>

        <select
          aria-label="Filter by game"
          value={gameSlug}
          onChange={(e) => setGameSlug(e.target.value)}
          className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
        >
          <option value="">All Games</option>
          <option value="word_puzzle">Word Puzzle</option>
          <option value="family_guess">Guess My Family Member</option>
          <option value="memory_match">Memory Matching</option>
          <option value="auditory_recall">Object &amp; Auditory Recall</option>
        </select>

        <select
          aria-label="Filter by difficulty"
          value={difficulty}
          onChange={(e) => setDifficulty(e.target.value)}
          className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
        >
          <option value="">All Difficulties</option>
          <option value="BEGINNER">BEGINNER</option>
          <option value="INTERMEDIATE">INTERMEDIATE</option>
          <option value="ADVANCED">ADVANCED</option>
        </select>

        <select
          aria-label="Filter by completion"
          value={completionStatus}
          onChange={(e) => setCompletionStatus(e.target.value)}
          className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
        >
          <option value="">All Statuses</option>
          <option value="completed">Completed</option>
          <option value="abandoned">Abandoned</option>
          <option value="timed_out">Timed Out</option>
        </select>

        <input
          type="date"
          aria-label="Start date"
          value={startDate}
          onChange={(e) => setStartDate(e.target.value)}
          className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
        />
        <input
          type="date"
          aria-label="End date"
          value={endDate}
          onChange={(e) => setEndDate(e.target.value)}
          className="rounded-xl border border-slate-300 px-3 py-2 text-sm"
        />
      </div>

      <div className="hc-card overflow-x-auto rounded-2xl border border-slate-200 bg-white shadow-sm">
        <table className="min-w-full divide-y divide-slate-200 text-left text-sm">
          <thead className="bg-slate-100 font-bold text-slate-800">
            <tr>
              <th className="px-4 py-3">Date</th>
              <th className="px-4 py-3">Patient</th>
              <th className="px-4 py-3">Game</th>
              <th className="px-4 py-3">Difficulty</th>
              <th className="px-4 py-3">Score</th>
              <th className="px-4 py-3">Accuracy</th>
              <th className="px-4 py-3">Attempts</th>
              <th className="px-4 py-3">Duration</th>
              <th className="px-4 py-3">Status</th>
              <th className="px-4 py-3">Synced</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-200">
            {rows.length === 0 ? (
              <tr>
                <td colSpan={10} className="px-4 py-6 text-center text-slate-500">
                  No matching performance records found.
                </td>
              </tr>
            ) : (
              rows.map((r) => (
                <tr key={r.session_id} className="hover:bg-slate-50">
                  <td className="px-4 py-3 whitespace-nowrap">
                    {r.date} {r.time}
                  </td>
                  <td className="px-4 py-3 font-medium">{r.patient_name}</td>
                  <td className="px-4 py-3">{r.game_name}</td>
                  <td className="px-4 py-3">{r.difficulty}</td>
                  <td className="px-4 py-3">
                    {r.score}/{r.max_score}
                  </td>
                  <td className="px-4 py-3">{r.accuracy}%</td>
                  <td className="px-4 py-3">{r.attempts}</td>
                  <td className="px-4 py-3">{r.duration_seconds}s</td>
                  <td className="px-4 py-3 uppercase text-xs font-semibold">{r.completion_status}</td>
                  <td className="px-4 py-3">{r.synced ? "Yes" : "No"}</td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
};

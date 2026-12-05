import { ReportRow } from "../types";

export function reportsToCsv(rows: ReportRow[]): string {
  const headers = [
    "Date",
    "Time",
    "Patient",
    "Game",
    "Difficulty",
    "Score",
    "Max Score",
    "Accuracy (%)",
    "Attempts",
    "Duration (s)",
    "Completion",
    "Reminder Rate (%)",
    "Task Rate (%)",
    "Synced",
  ];
  const escape = (val: string | number) => {
    const str = String(val ?? "");
    return str.includes(",") || str.includes('"') || str.includes("\n")
      ? `"${str.replace(/"/g, '""')}"`
      : str;
  };
  const lines = [headers.join(",")];
  for (const r of rows) {
    lines.push(
      [
        r.date,
        r.time,
        r.patient_name,
        r.game_name,
        r.difficulty,
        r.score,
        r.max_score,
        r.accuracy,
        r.attempts,
        r.duration_seconds,
        r.completion_status,
        r.reminder_completion_rate,
        r.task_completion_rate,
        r.synced ? "Yes" : "No",
      ]
        .map(escape)
        .join(",")
    );
  }
  return lines.join("\n");
}

export function downloadTextFile(filename: string, content: string, mimeType: string): void {
  const blob = new Blob([content], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}

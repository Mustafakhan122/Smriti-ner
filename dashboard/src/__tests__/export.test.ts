import { describe, expect, it } from "vitest";
import { reportsToCsv } from "../utils/export";
import { ReportRow } from "../types";

describe("reportsToCsv", () => {
  it("formats report rows into RFC-4180 CSV with headers", () => {
    const rows: ReportRow[] = [
      {
        session_id: "sess-1",
        patient_id: "pat-1",
        patient_name: "Rita Sharma",
        date: "2026-12-04",
        time: "09:15",
        game_slug: "word_puzzle",
        game_name: "Word Puzzle",
        difficulty: "BEGINNER",
        score: 80,
        max_score: 100,
        accuracy: 80,
        attempts: 5,
        duration_seconds: 120,
        completion_status: "completed",
        reminder_completion_rate: 100,
        task_completion_rate: 75,
        synced: true,
      },
    ];
    const csv = reportsToCsv(rows);
    expect(csv).toContain("Date,Time,Patient,Game");
    expect(csv).toContain("2026-12-04,09:15,Rita Sharma,Word Puzzle,BEGINNER,80,100,80,5,120,completed,100,75,Yes");
  });
});

import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { Reports } from "../pages/Reports";
import { api } from "../services/api";

describe("Reports page", () => {
  it("renders raw report rows and passes filter selections", async () => {
    vi.spyOn(api, "listPatients").mockResolvedValue([
      {
        id: "p1",
        user_id: "u1",
        full_name: "Arun Das",
        age: 68,
        preferred_language: "en",
        link_code: "SMR-999999",
        baseline_profile: "INTERMEDIATE",
        games_played_today: 2,
        reminders_completed_today: 2,
        reminders_total_today: 4,
      },
    ]);
    const getReportsSpy = vi.spyOn(api, "getReports").mockResolvedValue([
      {
        session_id: "s1",
        patient_id: "p1",
        patient_name: "Arun Das",
        date: "2026-12-04",
        time: "10:30",
        game_slug: "word_puzzle",
        game_name: "Word Puzzle",
        difficulty: "BEGINNER",
        score: 8,
        max_score: 10,
        accuracy: 80,
        attempts: 5,
        duration_seconds: 200,
        completion_status: "completed",
        reminder_completion_rate: 80,
        task_completion_rate: 90,
        synced: true,
      },
    ]);

    render(<Reports />);
    await waitFor(() => expect(screen.getByText("Word Puzzle")).toBeInTheDocument());
    expect(screen.getByText("80%")).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText("Filter by game"), {
      target: { value: "memory_match" },
    });
    await waitFor(() =>
      expect(getReportsSpy).toHaveBeenCalledWith(expect.objectContaining({ game_slug: "memory_match" }))
    );
  });
});

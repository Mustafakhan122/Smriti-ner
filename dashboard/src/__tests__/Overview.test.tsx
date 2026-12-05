import { render, screen, waitFor } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { Overview } from "../pages/Overview";
import { api } from "../services/api";

vi.mock("recharts", () => ({
  ResponsiveContainer: ({ children }: { children: React.ReactNode }) => <div>{children}</div>,
  LineChart: ({ children }: { children: React.ReactNode }) => <div>{children}</div>,
  Line: () => <div />,
  XAxis: () => <div />,
  YAxis: () => <div />,
  CartesianGrid: () => <div />,
  Tooltip: () => <div />,
  Legend: () => <div />,
}));

describe("Overview page", () => {
  it("renders non-diagnostic disclaimer and overview metrics", async () => {
    vi.spyOn(api, "getOverview").mockResolvedValue({
      total_patients: 8,
      active_today: 6,
      inactive_today: 2,
      games_played_today: 12,
      reminders_completed_today: 18,
      tasks_completed_today: 10,
      missed_reminders_today: 1,
      average_session_duration_sec: 145,
      recent_activity: [
        {
          type: "game_session",
          patient_id: "p1",
          patient_name: "Rita Sharma",
          message: "Rita Sharma completed Memory Matching",
          timestamp: "2026-12-04T08:00:00Z",
        },
      ],
      disclaimer: "Usage and activity metrics only. Non-diagnostic.",
    });
    vi.spyOn(api, "getAnalytics").mockResolvedValue({
      trends: [
        {
          week_label: "Week 1",
          sessions_count: 5,
          average_score: 75,
          average_accuracy: 78,
          average_duration_sec: 120,
          reminder_completion_rate: 90,
          task_completion_rate: 85,
        },
      ],
      engagement_summary: {
        sessions_per_week: 5,
        average_session_duration_sec: 120,
        game_completion_rate: 100,
        reminder_completion_rate: 90,
        task_completion_rate: 85,
      },
      disclaimer: "Non-diagnostic",
    });

    render(<Overview />);
    await waitFor(() => expect(screen.getByText("8")).toBeInTheDocument());
    expect(screen.getByText("Rita Sharma completed Memory Matching")).toBeInTheDocument();
    expect(screen.getByText(/Usage and activity metrics only/i)).toBeInTheDocument();
  });
});

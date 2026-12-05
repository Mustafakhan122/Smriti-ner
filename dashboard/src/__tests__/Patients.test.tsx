import { render, screen, waitFor } from "@testing-library/react";
import { MemoryRouter } from "react-router-dom";
import { describe, expect, it, vi } from "vitest";
import { Patients } from "../pages/Patients";
import { api } from "../services/api";

describe("Patients page", () => {
  it("lists assigned patients with today stats", async () => {
    vi.spyOn(api, "listPatients").mockResolvedValue([
      {
        id: "p1",
        user_id: "u1",
        full_name: "Rita Sharma",
        age: 72,
        preferred_language: "as",
        link_code: "SMR-123456",
        baseline_profile: "BEGINNER",
        games_played_today: 4,
        reminders_completed_today: 3,
        reminders_total_today: 3,
      },
    ]);

    render(
      <MemoryRouter>
        <Patients />
      </MemoryRouter>
    );

    await waitFor(() => expect(screen.getByText("Rita Sharma")).toBeInTheDocument());
    expect(screen.getByText("3/3")).toBeInTheDocument();
  });
});

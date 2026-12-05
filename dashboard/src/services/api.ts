import {
  AlertItem,
  CaretakerOverview,
  FamilyMemberItem,
  LongitudinalAnalytics,
  MedicineItem,
  PatientSummary,
  ReportRow,
  TaskItem,
  TokenResponse,
} from "../types";

const API_BASE = import.meta.env.VITE_API_BASE_URL || "";

function getToken(): string | null {
  return localStorage.getItem("smriti_access_token");
}

async function request<T>(path: string, options: RequestInit = {}): Promise<T> {
  const token = getToken();
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
    ...(options.headers as Record<string, string> | undefined),
  };
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  const res = await fetch(`${API_BASE}${path}`, { ...options, headers });
  if (!res.ok) {
    const errBody = await res.json().catch(() => ({ detail: "Request failed" }));
    throw new Error(errBody.detail || `HTTP ${res.status}`);
  }
  if (res.status === 204) {
    return undefined as T;
  }
  return (await res.json()) as T;
}

export const api = {
  login(identifier: string, password: string): Promise<TokenResponse> {
    return request<TokenResponse>("/api/auth/login", {
      method: "POST",
      body: JSON.stringify({ identifier, password }),
    });
  },
  registerCaretaker(payload: {
    full_name: string;
    email?: string;
    phone?: string;
    password: string;
    organization?: string;
    worker_role?: string;
  }): Promise<TokenResponse> {
    return request<TokenResponse>("/api/auth/register", {
      method: "POST",
      body: JSON.stringify({ role: "caretaker", ...payload }),
    });
  },
  getOverview(): Promise<CaretakerOverview> {
    return request<CaretakerOverview>("/api/caretakers/overview");
  },
  getAnalytics(patientId?: string, weeks = 4): Promise<LongitudinalAnalytics> {
    const params = new URLSearchParams({ weeks: String(weeks) });
    if (patientId) params.set("patient_id", patientId);
    return request<LongitudinalAnalytics>(`/api/caretakers/analytics?${params.toString()}`);
  },
  listPatients(): Promise<PatientSummary[]> {
    return request<PatientSummary[]>("/api/patients");
  },
  getPatient(patientId: string): Promise<PatientSummary> {
    return request<PatientSummary>(`/api/patients/${patientId}`);
  },
  linkPatient(patientLinkCode: string, relationshipNote?: string): Promise<{ message: string; patient_id: string }> {
    return request("/api/caretakers/link-patient", {
      method: "POST",
      body: JSON.stringify({
        patient_link_code: patientLinkCode,
        relationship_note: relationshipNote,
      }),
    });
  },
  listMedicines(patientId: string): Promise<MedicineItem[]> {
    return request<MedicineItem[]>(`/api/medicines?patient_id=${encodeURIComponent(patientId)}`);
  },
  listTasks(patientId: string): Promise<TaskItem[]> {
    return request<TaskItem[]>(`/api/tasks?patient_id=${encodeURIComponent(patientId)}`);
  },
  listFamilyMembers(patientId: string): Promise<FamilyMemberItem[]> {
    return request<FamilyMemberItem[]>(`/api/family-members?patient_id=${encodeURIComponent(patientId)}`);
  },
  listAlerts(includeResolved = false): Promise<AlertItem[]> {
    return request<AlertItem[]>(`/api/alerts?include_resolved=${includeResolved}`);
  },
  evaluateAlerts(): Promise<AlertItem[]> {
    return request<AlertItem[]>("/api/alerts/evaluate", { method: "POST" });
  },
  resolveAlert(alertId: string): Promise<{ id: string; is_resolved: boolean }> {
    return request(`/api/alerts/${alertId}/resolve`, { method: "POST" });
  },
  getReports(filters: {
    patient_id?: string;
    game_slug?: string;
    difficulty?: string;
    completion_status?: string;
    start_date?: string;
    end_date?: string;
  }): Promise<ReportRow[]> {
    const params = new URLSearchParams();
    Object.entries(filters).forEach(([k, v]) => {
      if (v) params.set(k, v);
    });
    const qs = params.toString();
    return request<ReportRow[]>(`/api/reports${qs ? `?${qs}` : ""}`);
  },
};

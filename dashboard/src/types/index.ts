export type DifficultyLevel = "BEGINNER" | "INTERMEDIATE" | "ADVANCED";

export interface UserSummary {
  id: string;
  role: "patient" | "caretaker";
  full_name: string;
  email?: string | null;
  phone?: string | null;
  preferred_language: string;
  patient_id?: string | null;
  patient_link_code?: string | null;
  caretaker_id?: string | null;
}

export interface TokenResponse {
  access_token: string;
  refresh_token: string;
  token_type: string;
  expires_in: number;
  user: UserSummary;
}

export interface PatientSummary {
  id: string;
  user_id: string;
  full_name: string;
  age?: number | null;
  date_of_birth?: string | null;
  gender?: string | null;
  preferred_language: string;
  link_code: string;
  baseline_profile: DifficultyLevel;
  last_active_at?: string | null;
  last_synced_at?: string | null;
  games_played_today: number;
  reminders_completed_today: number;
  reminders_total_today: number;
}

export interface CaretakerOverview {
  total_patients: number;
  active_today: number;
  inactive_today: number;
  games_played_today: number;
  reminders_completed_today: number;
  tasks_completed_today: number;
  missed_reminders_today: number;
  average_session_duration_sec: number;
  recent_activity: Array<{
    type: string;
    patient_id: string;
    patient_name: string;
    message: string;
    timestamp: string;
  }>;
  disclaimer: string;
}

export interface AlertItem {
  id: string;
  patient_id: string;
  patient_name: string;
  alert_type: string;
  severity: string;
  title: string;
  message: string;
  rule_code?: string | null;
  is_resolved: boolean;
  created_at: string;
  resolved_at?: string | null;
}

export interface ReportRow {
  session_id: string;
  patient_id: string;
  patient_name: string;
  date: string;
  time: string;
  game_slug: string;
  game_name: string;
  difficulty: string;
  score: number;
  max_score: number;
  accuracy: number;
  attempts: number;
  duration_seconds: number;
  completion_status: string;
  reminder_completion_rate: number;
  task_completion_rate: number;
  synced: boolean;
}

export interface WeeklyTrendPoint {
  week_label: string;
  sessions_count: number;
  average_score: number;
  average_accuracy: number;
  average_duration_sec: number;
  reminder_completion_rate: number;
  task_completion_rate: number;
}

export interface LongitudinalAnalytics {
  patient_id?: string | null;
  trends: WeeklyTrendPoint[];
  engagement_summary: {
    sessions_per_week: number;
    average_session_duration_sec: number;
    game_completion_rate: number;
    reminder_completion_rate: number;
    task_completion_rate: number;
  };
  disclaimer: string;
}

export interface MedicineItem {
  id: string;
  patient_id: string;
  name: string;
  dosage_text: string;
  schedule_time: string;
  frequency: string;
  today_status: string;
}

export interface TaskItem {
  id: string;
  patient_id: string;
  title: string;
  task_date: string;
  task_time: string;
  repeat_frequency: string;
  status: string;
}

export interface FamilyMemberItem {
  id: string;
  patient_id: string;
  name: string;
  relationship_label: string;
  nickname?: string | null;
  pronunciation_hint?: string | null;
}

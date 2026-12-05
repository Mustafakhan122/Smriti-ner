import React from "react";
import { NavLink, Outlet } from "react-router-dom";
import {
  Activity,
  Bell,
  FileSpreadsheet,
  LayoutDashboard,
  LogOut,
  Settings as SettingsIcon,
  Users,
} from "lucide-react";
import { useAuth } from "../hooks/useAuth";

const DASHBOARD_LABELS: Record<string, Record<string, string>> = {
  en: {
    overview: "Dashboard",
    patients: "Patients",
    alerts: "Alerts",
    reports: "Reports",
    settings: "Settings",
    signOut: "Sign Out",
  },
  as: {
    overview: "ডেশ্বব'ৰ্ড",
    patients: "ৰোগীসকল",
    alerts: "সতৰ্কবাৰ্তা",
    reports: "প্ৰতিবেদন",
    settings: "ছেটিংছ",
    signOut: "প্ৰস্থান",
  },
  bn: {
    overview: "ড্যাশবোর্ড",
    patients: "রোগীগণ",
    alerts: "সতর্কতা",
    reports: "প্রতিবেদন",
    settings: "সেটিংস",
    signOut: "লগ আউট",
  },
};

export const Layout: React.FC = () => {
  const { user, logout, highContrast, language } = useAuth();
  const labels = DASHBOARD_LABELS[language] || DASHBOARD_LABELS.en;

  const navItems = [
    { to: "/", label: labels.overview, icon: LayoutDashboard },
    { to: "/patients", label: labels.patients, icon: Users },
    { to: "/alerts", label: labels.alerts, icon: Bell },
    { to: "/reports", label: labels.reports, icon: FileSpreadsheet },
    { to: "/settings", label: labels.settings, icon: SettingsIcon },
  ];

  return (
    <div className={`min-h-screen flex flex-col md:flex-row ${highContrast ? "high-contrast" : "bg-slate-50"}`}>
      <aside className="w-full md:w-64 bg-brand-900 text-white flex flex-col justify-between p-5">
        <div>
          <div className="flex items-center gap-2 pb-6 border-b border-brand-700">
            <Activity className="h-7 w-7 text-amber-300" aria-hidden="true" />
            <div>
              <h1 className="text-xl font-bold tracking-tight">SmritiNER</h1>
              <p className="text-xs text-blue-200">Caretaker &amp; CHW Portal</p>
            </div>
          </div>

          <nav aria-label="Primary navigation" className="mt-6 space-y-2">
            {navItems.map(({ to, label, icon: Icon }) => (
              <NavLink
                key={to}
                to={to}
                end={to === "/"}
                className={({ isActive }) =>
                  `flex items-center gap-3 rounded-xl px-4 py-3 text-base font-semibold transition ${
                    isActive
                      ? "bg-white text-brand-900 shadow"
                      : "text-blue-100 hover:bg-brand-700"
                  }`
                }
              >
                <Icon className="h-5 w-5" aria-hidden="true" />
                <span>{label}</span>
              </NavLink>
            ))}
          </nav>
        </div>

        <div className="mt-8 border-t border-brand-700 pt-4">
          <p className="text-sm font-semibold">{user?.full_name}</p>
          <p className="text-xs text-blue-200 mb-3">{user?.email || user?.phone}</p>
          <button
            type="button"
            onClick={logout}
            className="flex w-full items-center justify-center gap-2 rounded-xl bg-brand-700 px-4 py-2.5 text-sm font-semibold hover:bg-brand-600"
          >
            <LogOut className="h-4 w-4" aria-hidden="true" />
            {labels.signOut}
          </button>
        </div>
      </aside>

      <main className="flex-1 p-6 md:p-8 space-y-6 overflow-x-auto">
        <Outlet />
      </main>
    </div>
  );
};

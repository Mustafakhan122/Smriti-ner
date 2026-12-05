import React from "react";
import { useAuth } from "../hooks/useAuth";

export const Settings: React.FC = () => {
  const { highContrast, toggleHighContrast, language, setLanguage } = useAuth();

  return (
    <div className="space-y-6 max-w-2xl">
      <div>
        <h2 className="text-3xl font-bold text-slate-900">Dashboard Settings</h2>
        <p className="text-base text-slate-600">
          Accessibility and regional language preferences for the caretaker portal.
        </p>
      </div>

      <div className="hc-card rounded-2xl border border-slate-200 bg-white p-6 space-y-5">
        <div className="flex items-center justify-between">
          <div>
            <h3 className="text-lg font-bold">High Contrast Mode</h3>
            <p className="text-sm text-slate-600">Increases visual contrast across cards and tables.</p>
          </div>
          <button
            type="button"
            onClick={toggleHighContrast}
            className="rounded-xl bg-brand-700 px-5 py-2.5 text-sm font-bold text-white"
          >
            {highContrast ? "ON" : "OFF"}
          </button>
        </div>

        <div className="flex items-center justify-between border-t border-slate-200 pt-5">
          <div>
            <h3 className="text-lg font-bold">Dashboard Language</h3>
            <p className="text-sm text-slate-600">Starter navigation localization for NER caregivers.</p>
          </div>
          <select
            aria-label="Dashboard language"
            value={language}
            onChange={(e) => setLanguage(e.target.value)}
            className="rounded-xl border border-slate-300 px-4 py-2 text-base"
          >
            <option value="en">English</option>
            <option value="as">অসমীয়া (Assamese - Starter)</option>
            <option value="bn">বাংলা (Bengali - Starter)</option>
          </select>
        </div>
      </div>
    </div>
  );
};

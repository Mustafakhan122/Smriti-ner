import React from "react";
import {
  CartesianGrid,
  Legend,
  Line,
  LineChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";
import { WeeklyTrendPoint } from "../types";

export const TrendChart: React.FC<{ data: WeeklyTrendPoint[] }> = ({ data }) => {
  if (!data.length) {
    return (
      <div className="hc-card rounded-2xl border border-slate-200 bg-white p-6 text-slate-600">
        No longitudinal trend data recorded yet.
      </div>
    );
  }

  return (
    <div className="hc-card rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">
      <h3 className="text-lg font-bold text-slate-900">
        Longitudinal Usage &amp; Performance Trends (Non-Diagnostic)
      </h3>
      <p className="mb-4 text-sm text-slate-600">
        Weekly average game score, accuracy (%), and reminder completion rate (%).
      </p>
      <div className="h-72 w-full">
        <ResponsiveContainer width="100%" height="100%">
          <LineChart data={data}>
            <CartesianGrid strokeDasharray="3 3" />
            <XAxis dataKey="week_label" />
            <YAxis domain={[0, 100]} />
            <Tooltip />
            <Legend />
            <Line
              type="monotone"
              dataKey="average_accuracy"
              name="Avg Accuracy (%)"
              stroke="#14539a"
              strokeWidth={3}
            />
            <Line
              type="monotone"
              dataKey="average_score"
              name="Avg Score"
              stroke="#0f766e"
              strokeWidth={3}
            />
            <Line
              type="monotone"
              dataKey="reminder_completion_rate"
              name="Reminder Rate (%)"
              stroke="#b45309"
              strokeWidth={2}
            />
          </LineChart>
        </ResponsiveContainer>
      </div>
    </div>
  );
};

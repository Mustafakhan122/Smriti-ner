import React from "react";

interface MetricCardProps {
  label: string;
  value: string | number;
  subtitle?: string;
}

export const MetricCard: React.FC<MetricCardProps> = ({ label, value, subtitle }) => (
  <div className="hc-card rounded-2xl border border-slate-200 bg-white p-5 shadow-sm">
    <p className="text-sm font-semibold uppercase tracking-wide text-slate-600">{label}</p>
    <p className="mt-2 text-3xl font-bold text-slate-900">{value}</p>
    {subtitle && <p className="mt-1 text-sm text-slate-600">{subtitle}</p>}
  </div>
);

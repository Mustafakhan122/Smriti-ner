import React from "react";
import { Info } from "lucide-react";

export const SafetyBanner: React.FC<{ message?: string }> = ({ message }) => (
  <div
    role="note"
    className="hc-card flex items-start gap-3 rounded-xl border border-amber-300 bg-amber-50 p-4 text-sm text-amber-950"
  >
    <Info className="mt-0.5 h-5 w-5 shrink-0 text-amber-700" aria-hidden="true" />
    <p>
      <strong>Non-Diagnostic Companion:</strong>{" "}
      {message ||
        "Metrics below reflect game usage, reminder completion, and activity trends only. They do not diagnose dementia or prove clinical decline/improvement. Discuss any concerning patterns with a qualified healthcare professional."}
    </p>
  </div>
);

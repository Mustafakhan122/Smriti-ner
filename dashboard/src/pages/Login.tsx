import React, { useState } from "react";
import { useNavigate } from "react-router-dom";
import { useAuth } from "../hooks/useAuth";
import { SafetyBanner } from "../components/SafetyBanner";

export const Login: React.FC = () => {
  const { login, registerCaretaker } = useAuth();
  const navigate = useNavigate();

  const [isSignup, setIsSignup] = useState(false);
  const [identifier, setIdentifier] = useState("");
  const [password, setPassword] = useState("");
  const [fullName, setFullName] = useState("");
  const [organization, setOrganization] = useState("");
  const [workerRole, setWorkerRole] = useState("Family Caregiver");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      if (isSignup) {
        await registerCaretaker({
          full_name: fullName,
          email: identifier.includes("@") ? identifier : undefined,
          phone: !identifier.includes("@") ? identifier : undefined,
          password,
          organization: organization || undefined,
          worker_role: workerRole,
        });
      } else {
        await login(identifier, password);
      }
      navigate("/");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Authentication failed");
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-slate-100 flex items-center justify-center p-4">
      <div className="w-full max-w-lg rounded-2xl border border-slate-200 bg-white p-8 shadow-lg space-y-6">
        <div>
          <h1 className="text-3xl font-bold text-brand-900">SmritiNER Caretaker Portal</h1>
          <p className="mt-1 text-base text-slate-600">
            Monitor daily reminders, engagement, and raw game metrics for assigned elderly users.
          </p>
        </div>

        <SafetyBanner />

        {error && (
          <div role="alert" className="rounded-xl border border-red-300 bg-red-50 p-3 text-sm font-medium text-red-900">
            {error}
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          {isSignup && (
            <>
              <div>
                <label className="block text-sm font-semibold text-slate-800">Full Name</label>
                <input
                  required
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  className="mt-1 w-full rounded-xl border border-slate-300 px-4 py-3 text-base"
                  placeholder="Ananya Das"
                />
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block text-sm font-semibold text-slate-800">Organization (Optional)</label>
                  <input
                    value={organization}
                    onChange={(e) => setOrganization(e.target.value)}
                    className="mt-1 w-full rounded-xl border border-slate-300 px-4 py-3 text-base"
                    placeholder="PHC / NGO / Family"
                  />
                </div>
                <div>
                  <label className="block text-sm font-semibold text-slate-800">Role</label>
                  <input
                    value={workerRole}
                    onChange={(e) => setWorkerRole(e.target.value)}
                    className="mt-1 w-full rounded-xl border border-slate-300 px-4 py-3 text-base"
                  />
                </div>
              </div>
            </>
          )}

          <div>
            <label className="block text-sm font-semibold text-slate-800">Email or Phone</label>
            <input
              required
              value={identifier}
              onChange={(e) => setIdentifier(e.target.value)}
              className="mt-1 w-full rounded-xl border border-slate-300 px-4 py-3 text-base"
              placeholder="caregiver@example.org or 9864000001"
            />
          </div>

          <div>
            <label className="block text-sm font-semibold text-slate-800">Password</label>
            <input
              required
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="mt-1 w-full rounded-xl border border-slate-300 px-4 py-3 text-base"
              placeholder="Minimum 6 characters"
            />
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full rounded-xl bg-brand-700 py-3.5 text-base font-bold text-white hover:bg-brand-600 disabled:opacity-60"
          >
            {loading ? "Please wait..." : isSignup ? "Create Caretaker Account" : "Sign In"}
          </button>
        </form>

        <button
          type="button"
          onClick={() => setIsSignup((s) => !s)}
          className="w-full text-center text-sm font-semibold text-brand-700 hover:underline"
        >
          {isSignup ? "Already have a caretaker account? Sign In" : "New caretaker or CHW? Create an account"}
        </button>
      </div>
    </div>
  );
};

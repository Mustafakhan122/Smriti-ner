import React, { createContext, useContext, useState } from "react";
import { UserSummary } from "../types";
import { api } from "../services/api";

interface AuthContextValue {
  user: UserSummary | null;
  highContrast: boolean;
  toggleHighContrast: () => void;
  language: string;
  setLanguage: (lang: string) => void;
  login: (identifier: string, password: string) => Promise<void>;
  registerCaretaker: (payload: {
    full_name: string;
    email?: string;
    phone?: string;
    password: string;
    organization?: string;
    worker_role?: string;
  }) => Promise<void>;
  logout: () => void;
}

const AuthContext = createContext<AuthContextValue | null>(null);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [user, setUser] = useState<UserSummary | null>(() => {
    const raw = localStorage.getItem("smriti_user");
    return raw ? (JSON.parse(raw) as UserSummary) : null;
  });
  const [highContrast, setHighContrast] = useState<boolean>(
    () => localStorage.getItem("smriti_hc") === "true"
  );
  const [language, setLanguageState] = useState<string>(
    () => localStorage.getItem("smriti_lang") || "en"
  );

  const persistAuth = (token: string, u: UserSummary) => {
    if (u.role !== "caretaker") {
      throw new Error("Only caretaker accounts can access the caretaker dashboard.");
    }
    localStorage.setItem("smriti_access_token", token);
    localStorage.setItem("smriti_user", JSON.stringify(u));
    setUser(u);
  };

  const login = async (identifier: string, password: string) => {
    const res = await api.login(identifier, password);
    persistAuth(res.access_token, res.user);
  };

  const registerCaretaker = async (payload: {
    full_name: string;
    email?: string;
    phone?: string;
    password: string;
    organization?: string;
    worker_role?: string;
  }) => {
    const res = await api.registerCaretaker(payload);
    persistAuth(res.access_token, res.user);
  };

  const logout = () => {
    localStorage.removeItem("smriti_access_token");
    localStorage.removeItem("smriti_user");
    setUser(null);
  };

  const toggleHighContrast = () => {
    setHighContrast((prev) => {
      const next = !prev;
      localStorage.setItem("smriti_hc", String(next));
      return next;
    });
  };

  const setLanguage = (lang: string) => {
    localStorage.setItem("smriti_lang", lang);
    setLanguageState(lang);
  };

  return (
    <AuthContext.Provider
      value={{
        user,
        highContrast,
        toggleHighContrast,
        language,
        setLanguage,
        login,
        registerCaretaker,
        logout,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
};

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth must be used inside AuthProvider");
  return ctx;
}

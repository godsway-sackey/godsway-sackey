export interface D1PreparedStatementLike {
  bind(...values: unknown[]): D1PreparedStatementLike;
  first<T = Record<string, unknown>>(colName?: string): Promise<T | null>;
  all<T = Record<string, unknown>>(): Promise<{ results: T[] }>;
  run(): Promise<{ success: boolean; meta?: { changes?: number } }>;
}

export interface D1DatabaseLike {
  prepare(query: string): D1PreparedStatementLike;
  batch<T = unknown>(statements: D1PreparedStatementLike[]): Promise<T[]>;
}

export interface GsApiEnv {
  DB: D1DatabaseLike;
  FIREBASE_PROJECT_ID?: string;
  OWNER_UID?: string;
  OWNER_EMAIL?: string;
  CF_ACCESS_TEAM_DOMAIN?: string;
  CF_ACCESS_AUD?: string;
  DAILY_D1_WRITE_LIMIT?: string;
}

export interface VerifiedPrincipal {
  uid: string;
  email: string | null;
  emailVerified: boolean;
  claims: Record<string, unknown>;
}

export type TokenVerifierFn = (
  token: string,
  expectedProjectId: string
) => Promise<VerifiedPrincipal>;

export const CANONICAL_APPS: ReadonlySet<string> = new Set([
  "gs-church",
  "gs-store",
  "gs-qualicode",
  "gs-extract",
  "gs-emr",
  "gs-wealth",
]);

export function normalizeAppId(raw: string | undefined | null): string | null {
  if (!raw) return null;
  const trimmed = raw.trim().toLowerCase();
  if (CANONICAL_APPS.has(trimmed)) return trimmed;
  const prefixed = `gs-${trimmed}`;
  if (CANONICAL_APPS.has(prefixed)) return prefixed;
  if (trimmed === "openchurch") return "gs-church";
  if (trimmed === "openshop") return "gs-store";
  return null;
}


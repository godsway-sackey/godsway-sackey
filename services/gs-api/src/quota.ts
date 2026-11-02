import type { D1DatabaseLike, GsApiEnv } from "./types.js";

const DEFAULT_DAILY_WRITE_LIMIT = 100_000;
const WARNING_RATIO = 0.7;
const CIRCUIT_BREAKER_RATIO = 0.9;

interface IpBucket {
  windowStartMs: number;
  count: number;
}

const ipRateBuckets = new Map<string, IpBucket>();

export function checkPublicRateLimit(
  ipKey: string,
  maxPerMinute = 20,
  nowMs = Date.now()
): boolean {
  if (ipRateBuckets.size > 2000) {
    ipRateBuckets.clear();
  }
  const existing = ipRateBuckets.get(ipKey);
  if (!existing || nowMs - existing.windowStartMs >= 60_000) {
    ipRateBuckets.set(ipKey, { windowStartMs: nowMs, count: 1 });
    return true;
  }
  if (existing.count >= maxPerMinute) {
    return false;
  }
  existing.count += 1;
  return true;
}

export interface QuotaCheckResult {
  allowed: boolean;
  warningHeader?: string;
  currentWrites: number;
  dailyLimit: number;
}

export function currentUtcDay(now = new Date()): string {
  return now.toISOString().slice(0, 10);
}

export async function inspectDailyWriteQuota(
  db: D1DatabaseLike,
  env: GsApiEnv,
  isEssentialAuthenticatedSync: boolean
): Promise<QuotaCheckResult> {
  const parsedLimit = Number.parseInt(env.DAILY_D1_WRITE_LIMIT ?? "", 10);
  const dailyLimit =
    Number.isFinite(parsedLimit) && parsedLimit > 0
      ? parsedLimit
      : DEFAULT_DAILY_WRITE_LIMIT;

  const day = currentUtcDay();
  const row = await db
    .prepare("SELECT d1_writes FROM daily_usage WHERE day_utc = ?1")
    .bind(day)
    .first<{ d1_writes: number }>();

  const currentWrites = row?.d1_writes ?? 0;
  const ratio = currentWrites / dailyLimit;
  const warningHeader =
    ratio >= WARNING_RATIO
      ? `approaching-free-tier (${currentWrites}/${dailyLimit})`
      : undefined;

  if (!isEssentialAuthenticatedSync && ratio >= CIRCUIT_BREAKER_RATIO) {
    return {
      allowed: false,
      warningHeader,
      currentWrites,
      dailyLimit,
    };
  }
  // Hard stop at 97% even for sync so free tier never unexpectedly errors at 100%
  if (ratio >= 0.97) {
    return {
      allowed: false,
      warningHeader,
      currentWrites,
      dailyLimit,
    };
  }
  return {
    allowed: true,
    warningHeader,
    currentWrites,
    dailyLimit,
  };
}

export async function recordDailyWriteUsage(
  db: D1DatabaseLike,
  writesDelta: number,
  kind: "intake" | "sync"
): Promise<void> {
  if (writesDelta <= 0) return;
  const now = new Date();
  const day = currentUtcDay(now);
  const iso = now.toISOString();
  const intakeDelta = kind === "intake" ? writesDelta : 0;
  const syncDelta = kind === "sync" ? writesDelta : 0;

  await db
    .prepare(
      `INSERT INTO daily_usage (day_utc, d1_writes, intake_writes, sync_writes, updated_at)
       VALUES (?1, ?2, ?3, ?4, ?5)
       ON CONFLICT (day_utc) DO UPDATE SET
         d1_writes = daily_usage.d1_writes + excluded.d1_writes,
         intake_writes = daily_usage.intake_writes + excluded.intake_writes,
         sync_writes = daily_usage.sync_writes + excluded.sync_writes,
         updated_at = excluded.updated_at`
    )
    .bind(day, writesDelta, intakeDelta, syncDelta, iso)
    .run();
}


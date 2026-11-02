-- Migration 0001: Clean application-isolated schema for gs-api (D1: gs-core)
-- Zero legacy SoOS / EMR-A / HealthOS dependencies.

CREATE TABLE IF NOT EXISTS leads (
  id TEXT PRIMARY KEY,
  app_id TEXT NOT NULL,
  install_id TEXT NOT NULL,
  username TEXT NOT NULL,
  country TEXT NOT NULL,
  is_ghana_user INTEGER NOT NULL CHECK (is_ghana_user IN (0, 1)),
  marketing_consent INTEGER NOT NULL CHECK (marketing_consent IN (0, 1)),
  enrolled_company TEXT,
  client_timestamp TEXT NOT NULL,
  created_at TEXT NOT NULL,
  UNIQUE (app_id, install_id)
);

CREATE INDEX IF NOT EXISTS idx_leads_app_created
  ON leads (app_id, created_at DESC);

CREATE TABLE IF NOT EXISTS wealth_referrals (
  id TEXT PRIMARY KEY,
  referral_ref TEXT NOT NULL UNIQUE,
  idempotency_key TEXT NOT NULL UNIQUE,
  owner_uid TEXT,
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  preferred_trustee TEXT NOT NULL,
  tier_interest TEXT NOT NULL,
  notes TEXT,
  is_ghana_resident INTEGER NOT NULL CHECK (is_ghana_resident IN (0, 1)),
  consent_given INTEGER NOT NULL CHECK (consent_given = 1),
  status TEXT NOT NULL DEFAULT 'received',
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_wealth_referrals_created
  ON wealth_referrals (created_at DESC);

CREATE TABLE IF NOT EXISTS sync_records (
  app_id TEXT NOT NULL,
  owner_uid TEXT NOT NULL,
  collection TEXT NOT NULL,
  record_id TEXT NOT NULL,
  version INTEGER NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0 CHECK (deleted IN (0, 1)),
  payload_json TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (app_id, owner_uid, collection, record_id)
);

CREATE INDEX IF NOT EXISTS idx_sync_records_pull
  ON sync_records (app_id, owner_uid, version ASC);

CREATE TABLE IF NOT EXISTS sync_idempotency (
  app_id TEXT NOT NULL,
  owner_uid TEXT NOT NULL,
  idempotency_key TEXT NOT NULL,
  result_version INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (app_id, owner_uid, idempotency_key)
);

CREATE TABLE IF NOT EXISTS owner_audit (
  id TEXT PRIMARY KEY,
  actor_uid TEXT NOT NULL,
  actor_email TEXT,
  action TEXT NOT NULL,
  detail TEXT NOT NULL,
  ip_hash TEXT,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_owner_audit_created
  ON owner_audit (created_at DESC);

CREATE TABLE IF NOT EXISTS daily_usage (
  day_utc TEXT PRIMARY KEY,
  d1_writes INTEGER NOT NULL DEFAULT 0,
  intake_writes INTEGER NOT NULL DEFAULT 0,
  sync_writes INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL
);


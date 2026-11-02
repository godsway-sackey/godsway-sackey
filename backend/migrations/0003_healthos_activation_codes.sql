-- HealthOS module activation codes issued via GS Console.
CREATE TABLE IF NOT EXISTS ho_activation_codes (
  id TEXT PRIMARY KEY,
  facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  module_code TEXT NOT NULL REFERENCES ho_module_catalog(code),
  code_hash TEXT NOT NULL UNIQUE,
  code_raw TEXT NOT NULL,
  state TEXT NOT NULL DEFAULT 'active' CHECK(state IN ('active','redeemed','revoked')),
  created_at TEXT NOT NULL,
  redeemed_at TEXT,
  redeemed_by_uid TEXT,
  expires_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS ho_act_codes_fac ON ho_activation_codes(facility_id,state);


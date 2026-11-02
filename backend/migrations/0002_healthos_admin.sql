-- HealthOS administrative control plane, no clinical records or patient data.
-- Applied to existing gs-core D1 through versioned Wrangler migration.
CREATE TABLE IF NOT EXISTS ho_organisations (
  id TEXT PRIMARY KEY, display_name TEXT NOT NULL, owner_uid TEXT NOT NULL,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS ho_facilities (
  id TEXT PRIMARY KEY, organisation_id TEXT NOT NULL REFERENCES ho_organisations(id),
  display_name TEXT NOT NULL, facility_type TEXT NOT NULL,
  country TEXT NOT NULL DEFAULT 'Ghana', region TEXT NOT NULL, district TEXT NOT NULL,
  subdistrict TEXT NOT NULL DEFAULT '', community TEXT NOT NULL DEFAULT '',
  official_identifier TEXT, state TEXT NOT NULL DEFAULT 'provisional'
    CHECK(state IN ('provisional','active','suspended')),
  created_by_uid TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS ho_facilities_org ON ho_facilities(organisation_id);
CREATE UNIQUE INDEX IF NOT EXISTS ho_facilities_official_id
  ON ho_facilities(organisation_id,official_identifier)
  WHERE official_identifier IS NOT NULL AND official_identifier <> '';

CREATE TABLE IF NOT EXISTS ho_memberships (
  id TEXT PRIMARY KEY, facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  uid TEXT NOT NULL, email TEXT NOT NULL,
  role TEXT NOT NULL CHECK(role IN ('organisation_admin','facility_admin','clinical_staff')),
  state TEXT NOT NULL DEFAULT 'active' CHECK(state IN ('active','revoked')),
  created_at TEXT NOT NULL, revoked_at TEXT, UNIQUE(facility_id,uid)
);
CREATE INDEX IF NOT EXISTS ho_memberships_uid ON ho_memberships(uid,state);
CREATE TABLE IF NOT EXISTS ho_invitations (
  id TEXT PRIMARY KEY, facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  invited_email TEXT NOT NULL, role TEXT NOT NULL
    CHECK(role IN ('facility_admin','clinical_staff')),
  token_hash TEXT NOT NULL UNIQUE, created_by_uid TEXT NOT NULL,
  expires_at INTEGER NOT NULL, redeemed_by_uid TEXT,
  redeemed_at TEXT, revoked_at TEXT, created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS ho_invitations_facility ON ho_invitations(facility_id);
CREATE TABLE IF NOT EXISTS ho_device_challenges (
  id TEXT PRIMARY KEY, facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  uid TEXT NOT NULL, nonce TEXT NOT NULL, expires_at INTEGER NOT NULL,
  consumed_at TEXT
);
CREATE INDEX IF NOT EXISTS ho_challenges_expiry ON ho_device_challenges(expires_at);
CREATE TABLE IF NOT EXISTS ho_devices (
  id TEXT PRIMARY KEY, facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  uid TEXT NOT NULL, display_name TEXT NOT NULL, platform TEXT NOT NULL,
  public_key_spki TEXT NOT NULL, public_key_fingerprint TEXT NOT NULL,
  state TEXT NOT NULL DEFAULT 'pending' CHECK(state IN ('pending','approved','revoked')),
  created_at TEXT NOT NULL, approved_by_uid TEXT, approved_at TEXT, revoked_at TEXT,
  UNIQUE(facility_id,public_key_fingerprint)
);
CREATE INDEX IF NOT EXISTS ho_devices_facility ON ho_devices(facility_id,state);
CREATE TABLE IF NOT EXISTS ho_module_catalog (
  code TEXT PRIMARY KEY, display_name TEXT NOT NULL,
  tier TEXT NOT NULL CHECK(tier IN ('community','premium')),
  requires_capability INTEGER NOT NULL DEFAULT 1 CHECK(requires_capability IN (0,1))
);
CREATE TABLE IF NOT EXISTS ho_facility_capabilities (
  facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  module_code TEXT NOT NULL REFERENCES ho_module_catalog(code),
  state TEXT NOT NULL CHECK(state IN ('pending','approved','revoked')),
  requested_by TEXT, approved_by TEXT, updated_at TEXT NOT NULL,
  PRIMARY KEY(facility_id,module_code)
);
CREATE TABLE IF NOT EXISTS ho_module_settings (
  facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  module_code TEXT NOT NULL REFERENCES ho_module_catalog(code),
  enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)),
  updated_by TEXT NOT NULL, updated_at TEXT NOT NULL,
  PRIMARY KEY(facility_id,module_code)
);
CREATE TABLE IF NOT EXISTS ho_premium_grants (
  facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  module_code TEXT NOT NULL REFERENCES ho_module_catalog(code),
  issued_by TEXT NOT NULL, issued_at TEXT NOT NULL, revoked_at TEXT,
  PRIMARY KEY(facility_id,module_code)
);
CREATE TABLE IF NOT EXISTS ho_staff_modules (
  facility_id TEXT NOT NULL REFERENCES ho_facilities(id), uid TEXT NOT NULL,
  module_code TEXT NOT NULL REFERENCES ho_module_catalog(code),
  allowed INTEGER NOT NULL CHECK(allowed IN (0,1)),
  updated_by TEXT NOT NULL, updated_at TEXT NOT NULL,
  PRIMARY KEY(facility_id,uid,module_code)
);
CREATE TABLE IF NOT EXISTS ho_backup_policies (
  facility_id TEXT PRIMARY KEY REFERENCES ho_facilities(id),
  policy_json TEXT NOT NULL, updated_by TEXT NOT NULL, updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS ho_admin_audit (
  id TEXT PRIMARY KEY, actor_uid TEXT NOT NULL, facility_id TEXT,
  action TEXT NOT NULL, subject_id TEXT, created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS ho_admin_audit_facility ON ho_admin_audit(facility_id,created_at);

INSERT OR IGNORE INTO ho_module_catalog(code,display_name,tier,requires_capability) VALUES
('patient_registry','Patient Registration','community',0),
('referrals','Referrals','community',0),
('appointments','Appointments','community',0),
('opd','OPD','community',1),
('consultation','Consultation','community',1),
('maternal','Maternal Health','community',1),
('anc','Antenatal Care','community',1),
('pnc','Postnatal Care','community',1),
('family_planning','Family Planning','community',1),
('child_health','Child Health','community',1),
('cwc','Child Welfare Clinic','community',1),
('epi','Immunisation','community',1),
('nutrition','Nutrition','community',1),
('community_health','Community Health','community',1),
('home_visits','Home Visits','community',1),
('stores','Medicines & Stores','community',1),
('finance','Finance','community',0),
('registers','Standard Registers','community',0),
('reports','Standard Reports','community',0),
('backup','Backup & Recovery','community',0),
('hiv','HIV Services (HTS & ART)','premium',1),
('health_promotion','Health Promotion','premium',1),
('tb','TB Control & DOTS','premium',1),
('tb_screening','TB Screening & Referral','premium',1),
('nhis','NHIS Claims & G-DRG Bundler','premium',1),
('advanced_analytics','Advanced Analytics','premium',1),
('custom_integrations','Custom Integrations','premium',1);

CREATE TABLE IF NOT EXISTS ho_creation_keys (
  uid TEXT NOT NULL, request_key TEXT NOT NULL, facility_id TEXT NOT NULL REFERENCES ho_facilities(id),
  PRIMARY KEY(uid,request_key)
);

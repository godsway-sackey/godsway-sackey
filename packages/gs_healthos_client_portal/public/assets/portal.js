const config = window.HEALTHOS_CONFIG || {};
const API = config.apiOrigin || `${location.protocol}//${location.hostname}:8787`;
let accessToken;
let pendingOrganisationInvitation;

const $ = (id) => document.getElementById(id);
const show = (id, value) => $(id)?.classList.toggle('hidden', !value);
const message = (value, kind = 'muted') => { const node = $('message'); if (node) { node.className = kind; node.textContent = value; } };
const escapeHtml = (value) => String(value ?? '').replace(/[&<>'"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#39;', '"': '&quot;' }[c]));

async function exchange() {
  const handoff = new URLSearchParams(location.search).get('handoff');
  pendingOrganisationInvitation = new URLSearchParams(location.search).get('organisation_invitation') || undefined;
  if (!handoff) return;
  const response = await fetch(`${API}/v1/oidc/session/exchange`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ handoff }) });
  if (!response.ok) throw new Error('sign_in_exchange_failed');
  accessToken = (await response.json()).access_token;
  sessionStorage.setItem('healthos_portal_access_token', accessToken);
  history.replaceState({}, '', location.pathname);
}

async function api(path, options = {}) {
  const headers = new Headers(options.headers || {});
  headers.set('accept', 'application/json');
  if (options.body) headers.set('content-type', 'application/json');
  if (accessToken) headers.set('authorization', `Bearer ${accessToken}`);
  const response = await fetch(`${API}/v1${path}`, { ...options, headers });
  const body = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(body.error?.code || `request_failed_${response.status}`);
  return body;
}

async function loadOrganisations() {
  const result = await api('/organisations');
  const select = document.querySelector('[name="organisation_id"]');
  if (!select) return;
  select.replaceChildren(new Option('Create a new organisation', ''));
  const orgSelect = document.querySelector('[data-org-select]');
  if (orgSelect) orgSelect.replaceChildren();
  for (const organisation of result.items || []) {
    select.appendChild(new Option(`${organisation.display_name} (${organisation.facilities.length} facilities)`, organisation.id));
    orgSelect?.appendChild(new Option(`${organisation.display_name} (${organisation.facilities.length} facilities)`, organisation.id));
  }
}

function facilityCard(facility) {
  const node = document.createElement('article');
  node.className = 'facility';
  node.innerHTML = `<div class="topline"><h3>${escapeHtml(facility.display_name)}</h3><span class="pill">${escapeHtml(facility.facility_type)}</span></div><div class="muted small">${escapeHtml(facility.organisation_name || '')} · ${escapeHtml(facility.facility_identifier || facility.id)} · ${escapeHtml(facility.onboarding_state)} · licence ${escapeHtml(facility.licence?.status || 'trial')}</div><div class="form"><label>Region<input data-region value="${escapeHtml(facility.region || '')}"></label><label>District<input data-district value="${escapeHtml(facility.district || '')}"></label><button class="btn secondary" data-save-settings>Save facility settings</button><label>Staff role<select data-role><option value="clinical_staff">Clinical staff</option><option value="staff_nurse">Staff nurse</option><option value="midwife">Midwife</option><option value="facility_admin">Facility administrator</option></select></label><label>Professional role<input data-professional value="Clinical staff"></label><label>Expires at<input data-expires type="datetime-local"></label><button class="btn" data-invite>Generate one-time invitation</button><label>Renewal notes<textarea data-renewal-notes placeholder="Optional renewal context"></textarea></label><button class="btn secondary" data-renew>Request licence renewal</button></div><div class="admin-summary"><strong>Facility administration</strong><div data-staff-summary class="small muted">Loading staff…</div><div data-staff-list class="small"></div><div data-device-summary class="small muted">Loading devices…</div><div data-device-list class="small"></div><div data-backup-summary class="small muted">Checking encrypted backup…</div></div><div data-result class="small muted"></div>`;
  node.insertAdjacentHTML('beforeend', `<div class="form"><strong>Licence and encrypted backup</strong><div class="row"><button class="btn secondary" data-export-licence>Download signed licence</button><label class="btn secondary">Import renewal file<input data-import-licence type="file" accept="application/json,.json" hidden></label></div><label><input data-backup-enabled type="checkbox"> Enable encrypted Cloudflare backup</label><label>Retention days<input data-backup-retention type="number" min="1" max="3650" value="30"></label><label>Recovery-key fingerprint<input data-recovery-fingerprint placeholder="64-character SHA-256 fingerprint"></label><button class="btn secondary" data-save-backup>Save backup settings</button><button class="btn secondary" data-restore-backup>Download latest encrypted backup</button></div>`);
  const setResult = (value, kind = 'success') => { const result = node.querySelector('[data-result]'); result.className = `${kind} small`; result.textContent = value; };
  node.querySelector('[data-save-settings]').addEventListener('click', async () => {
    const button = node.querySelector('[data-save-settings]'); button.disabled = true;
    try { await api(`/facilities/${encodeURIComponent(facility.id)}`, { method: 'PATCH', body: JSON.stringify({ region: node.querySelector('[data-region]').value, district: node.querySelector('[data-district]').value }) }); setResult('Facility settings saved.'); } catch (error) { setResult(error.message, 'error'); } finally { button.disabled = false; }
  });
  node.querySelector('[data-invite]').addEventListener('click', async () => {
    const button = node.querySelector('[data-invite]'); button.disabled = true;
    try { const value = node.querySelector('[data-expires]').value || new Date(Date.now() + 172800000).toISOString().slice(0, 16); const result = await api(`/facilities/${encodeURIComponent(facility.id)}/staff/invitations`, { method: 'POST', body: JSON.stringify({ role_code: node.querySelector('[data-role]').value, professional_role: node.querySelector('[data-professional]').value, permissions: ['facility.read', 'patient.read', 'patient.write'], expires_at: new Date(value).toISOString() }) }); setResult(`Share once with the staff member: ${location.origin}/app/emr/?invitation=${encodeURIComponent(result.invitation_token)}`); } catch (error) { setResult(error.message, 'error'); } finally { button.disabled = false; }
  });
  node.querySelector('[data-renew]').addEventListener('click', async () => {
    const button = node.querySelector('[data-renew]'); button.disabled = true;
    try { const result = await api(`/facilities/${encodeURIComponent(facility.id)}/licence-renewal`, { method: 'POST', body: JSON.stringify({ notes: node.querySelector('[data-renewal-notes]').value }) }); setResult(result.replay ? 'A renewal request is already awaiting owner review.' : 'Renewal request sent for owner review.'); } catch (error) { setResult(error.message, 'error'); } finally { button.disabled = false; }
  });
  node.querySelector('[data-export-licence]').addEventListener('click', async () => {
    try { const result = await api(`/facilities/${encodeURIComponent(facility.id)}/licence`); if (!result.signed_licence) throw new Error('signed_licence_not_available'); const blob = new Blob([JSON.stringify({ signed_licence: result.signed_licence }, null, 2)], { type: 'application/json' }); const link = document.createElement('a'); link.href = URL.createObjectURL(blob); link.download = `healthos-licence-${facility.facility_identifier || facility.id}.json`; link.click(); URL.revokeObjectURL(link.href); setResult('Signed licence downloaded for offline verification.'); } catch (error) { setResult(error.message, 'error'); }
  });
  node.querySelector('[data-import-licence]').addEventListener('change', async (event) => {
    const file = event.target.files?.[0]; if (!file) return; try { const body = JSON.parse(await file.text()); await api(`/facilities/${encodeURIComponent(facility.id)}/licence/import`, { method: 'POST', body: JSON.stringify(body) }); setResult('Signed renewal imported and verified.'); } catch (error) { setResult(error.message, 'error'); }
  });
  node.querySelector('[data-save-backup]').addEventListener('click', async () => {
    try { await api(`/facilities/${encodeURIComponent(facility.id)}/backup-settings`, { method: 'PATCH', body: JSON.stringify({ enabled: node.querySelector('[data-backup-enabled]').checked, retention_days: Number(node.querySelector('[data-backup-retention]').value), recovery_key_fingerprint: node.querySelector('[data-recovery-fingerprint]').value || null }) }); setResult('Encrypted backup policy saved. Recovery keys remain on the facility devices.'); } catch (error) { setResult(error.message, 'error'); }
  });
  node.querySelector('[data-restore-backup]').addEventListener('click', async () => {
    try { const result = await api(`/facilities/${encodeURIComponent(facility.id)}/clinical-backup/restore`, { method: 'POST', body: JSON.stringify({}) }); const blob = new Blob([JSON.stringify(result, null, 2)], { type: 'application/json' }); const link = document.createElement('a'); link.href = URL.createObjectURL(blob); link.download = `healthos-encrypted-backup-${facility.facility_identifier || facility.id}.json`; link.click(); URL.revokeObjectURL(link.href); setResult('Encrypted backup package downloaded for clean-device restore.'); } catch (error) { setResult(error.message, 'error'); }
  });
  (async () => {
    try { const staff = await api(`/facilities/${encodeURIComponent(facility.id)}/staff`); node.querySelector('[data-staff-summary]').textContent = `${staff.items?.length || 0} active staff memberships.`; node.querySelector('[data-staff-list]').innerHTML = (staff.items || []).map((item) => `<div class="admin-row"><span>${escapeHtml(item.professional_role || item.role_code)} · ${escapeHtml(item.id)}</span><button class="btn secondary small" data-revoke-staff="${escapeHtml(item.id)}">Revoke</button></div>`).join(''); node.querySelectorAll('[data-revoke-staff]').forEach((button) => button.addEventListener('click', async () => { button.disabled = true; try { await api(`/facilities/${encodeURIComponent(facility.id)}/staff/${encodeURIComponent(button.dataset.revokeStaff)}`, { method: 'DELETE' }); setResult('Staff membership revoked.'); button.parentElement.remove(); } catch (error) { setResult(error.message, 'error'); button.disabled = false; } })); } catch (error) { node.querySelector('[data-staff-summary]').textContent = `Staff unavailable: ${error.message}`; }
    try { const devices = await api(`/facilities/${encodeURIComponent(facility.id)}/devices`); const active = (devices.items || []).filter((item) => !item.revoked_at); node.querySelector('[data-device-summary]').textContent = `${active.length} active devices enrolled.`; node.querySelector('[data-device-list]').innerHTML = active.map((item) => `<div class="admin-row"><span>${escapeHtml(item.display_name || 'Unnamed device')} · ${escapeHtml(item.public_key_fingerprint)}</span><button class="btn secondary small" data-revoke-device="${escapeHtml(item.id)}">Revoke</button></div>`).join(''); node.querySelectorAll('[data-revoke-device]').forEach((button) => button.addEventListener('click', async () => { button.disabled = true; try { await api(`/facilities/${encodeURIComponent(facility.id)}/devices/${encodeURIComponent(button.dataset.revokeDevice)}`, { method: 'DELETE' }); setResult('Device revoked.'); button.parentElement.remove(); } catch (error) { setResult(error.message, 'error'); button.disabled = false; } })); } catch (error) { node.querySelector('[data-device-summary]').textContent = `Devices unavailable: ${error.message}`; }
    try { const backup = await api(`/facilities/${encodeURIComponent(facility.id)}/clinical-backup`); node.querySelector('[data-backup-summary]').textContent = `Encrypted backup available from ${new Date(backup.created_at || backup.createdAt).toLocaleString()}.`; } catch (error) { node.querySelector('[data-backup-summary]').textContent = error.message === 'backup_not_found' ? 'No encrypted backup stored yet.' : `Backup status unavailable: ${error.message}`; }
    try { const settings = await api(`/facilities/${encodeURIComponent(facility.id)}/backup-settings`); node.querySelector('[data-backup-enabled]').checked = settings.enabled; node.querySelector('[data-backup-retention]').value = settings.retention_days; node.querySelector('[data-recovery-fingerprint]').value = settings.recovery_key_fingerprint || ''; } catch (error) { setResult(`Backup settings unavailable: ${error.message}`, 'error'); }
  })();
  return node;
}

async function load() {
  await loadOrganisations();
  const result = await api('/onboarding/status');
  const list = $('facilities'); list.replaceChildren();
  if (!result.facilities?.length) $('empty')?.classList.remove('hidden');
  else { $('empty')?.classList.add('hidden'); result.facilities.forEach((facility) => list.appendChild(facilityCard(facility))); }
}

async function claimPendingOrganisationInvitation() {
  if (!pendingOrganisationInvitation) return;
  await api('/onboarding/organisation-claim', { method: 'POST', body: JSON.stringify({ invitation_token: pendingOrganisationInvitation }) });
  pendingOrganisationInvitation = undefined;
  message('Organisation invitation claimed. Your delegated administration access is active.', 'success');
}

async function inviteOrganisationAdmin() {
  const organisationId = document.querySelector('[data-org-select]')?.value;
  if (!organisationId) return message('Select an organisation first.', 'error');
  const expires = document.querySelector('[data-org-expires]').value || new Date(Date.now() + 172800000).toISOString().slice(0, 16);
  try { const result = await api(`/organisations/${encodeURIComponent(organisationId)}/invitations`, { method: 'POST', body: JSON.stringify({ intended_oidc_subject: document.querySelector('[data-org-subject]').value, role_code: document.querySelector('[data-org-role]').value, permissions: ['organisation.read', 'organisation.write', 'organisation.admin'], expires_at: new Date(expires).toISOString() }) }); document.querySelector('[data-org-result]').className = 'success small'; document.querySelector('[data-org-result]').textContent = `Share once: ${location.origin}/app/emr/?organisation_invitation=${encodeURIComponent(result.invitation_token)}`; } catch (error) { document.querySelector('[data-org-result]').className = 'error small'; document.querySelector('[data-org-result]').textContent = error.message; }
}

async function createFacility(event) {
  event.preventDefault(); const button = event.target.querySelector('button'); button.disabled = true;
  try { const data = Object.fromEntries(new FormData(event.target).entries()); if (data.organisation_id) data.organisation_name = ''; await api('/facilities/self-onboarding', { method: 'POST', body: JSON.stringify(data) }); message('Facility registered. You can now configure it and invite staff.', 'success'); event.target.reset(); await load(); } catch (error) { message(error.message, 'error'); } finally { button.disabled = false; }
}

async function start() {
  $('sign-in')?.addEventListener('click', () => { location.href = `${API}/v1/oidc/authorize?platform=portal`; });
  $('sign-out')?.addEventListener('click', () => { accessToken = undefined; sessionStorage.removeItem('healthos_portal_access_token'); show('app', false); show('auth', true); message('Signed out.', 'success'); });
  accessToken = sessionStorage.getItem('healthos_portal_access_token') || undefined;
  try { await exchange(); if (!accessToken) return; show('auth', false); show('app', true); await claimPendingOrganisationInvitation(); await load(); $('create-form')?.addEventListener('submit', createFacility); document.querySelector('[data-org-invite]')?.addEventListener('click', inviteOrganisationAdmin); } catch (error) { accessToken = undefined; sessionStorage.removeItem('healthos_portal_access_token'); message(error.message, 'error'); show('auth', true); }
}

start();

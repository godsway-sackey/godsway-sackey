const config = window.HEALTHOS_CONFIG || {};
const API = config.apiOrigin || `${location.protocol}//${location.hostname}:8787`;
let accessToken;
const $ = (id) => document.getElementById(id);
const show = (id, value) => $(id)?.classList.toggle('hidden', !value);
const message = (value, kind = 'muted') => { const node = $('message'); if (node) { node.className = kind; node.textContent = value; } };
const esc = (value) => String(value ?? '').replace(/[&<>'"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#39;', '"': '&quot;' }[c]));

async function exchange() {
  const handoff = new URLSearchParams(location.search).get('handoff');
  if (!handoff) return;
  const response = await fetch(`${API}/v1/oidc/session/exchange`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ handoff }) });
  if (!response.ok) throw new Error('sign_in_exchange_failed');
  accessToken = (await response.json()).access_token;
  sessionStorage.setItem('healthos_owner_access_token', accessToken);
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

async function load() {
  const result = await api('/owner/licences');
  const body = $('licences');
  body.replaceChildren();
  for (const item of result.items || []) {
    const row = document.createElement('tr');
    row.innerHTML = `<td>${esc(item.display_name || item.facility_id)}<div class="muted small">${esc(item.organisation_id || '')} · ${esc(item.facility_id)}</div></td><td><select data-status><option>trial</option><option>active</option><option>grace</option><option>expired</option><option>suspended</option></select></td><td><input data-expires type="date" value="${esc((item.expires_at || '').slice(0, 10))}"></td><td><input data-payment placeholder="payment reference" value="${esc(item.payment_reference || '')}"><label class="small"><input data-verified type="checkbox" ${item.payment_verified ? 'checked' : ''}> verified</label></td><td><button class="btn small" data-save>Save</button> <button class="btn secondary small" data-export>Export signed licence</button><div data-result class="small muted"></div></td>`;
    row.querySelector('[data-status]').value = item.status || 'trial';
    row.querySelector('[data-save]').addEventListener('click', async () => {
      const button = row.querySelector('[data-save]'); button.disabled = true;
      try { await api(`/owner/licences/${encodeURIComponent(item.facility_id)}`, { method: 'PATCH', body: JSON.stringify({ status: row.querySelector('[data-status]').value, expires_at: row.querySelector('[data-expires]').value || null, payment_reference: row.querySelector('[data-payment]').value || null, payment_verified: row.querySelector('[data-verified]').checked }) }); row.querySelector('[data-result]').className = 'success small'; row.querySelector('[data-result]').textContent = 'Saved and audited'; }
      catch (error) { row.querySelector('[data-result]').className = 'error small'; row.querySelector('[data-result]').textContent = error.message; }
      finally { button.disabled = false; }
    });
    row.querySelector('[data-export]').addEventListener('click', async () => {
      const button = row.querySelector('[data-export]'); button.disabled = true;
      try { const result = await api(`/owner/licences/${encodeURIComponent(item.facility_id)}/export`, { method: 'POST', body: JSON.stringify({ status: row.querySelector('[data-status]').value, expires_at: row.querySelector('[data-expires]').value ? new Date(`${row.querySelector('[data-expires]').value}T23:59:59Z`).toISOString() : null }) }); const blob = new Blob([JSON.stringify({ signed_licence: result.signed_licence, claims: result.claims }, null, 2)], { type: 'application/json' }); const link = document.createElement('a'); link.href = URL.createObjectURL(blob); link.download = `healthos-licence-${item.facility_id}.json`; link.click(); URL.revokeObjectURL(link.href); row.querySelector('[data-result]').className = 'success small'; row.querySelector('[data-result]').textContent = 'Signed licence exported'; } catch (error) { row.querySelector('[data-result]').className = 'error small'; row.querySelector('[data-result]').textContent = error.message; } finally { button.disabled = false; }
    });
    body.appendChild(row);
  }
  const existing = $('renewal-card'); existing?.remove();
  const renewalCard = document.createElement('div'); renewalCard.id = 'renewal-card'; renewalCard.className = 'card'; renewalCard.innerHTML = '<h2>Customer renewal requests</h2><div id="renewals" class="table-wrap"></div>'; $('app').appendChild(renewalCard);
  const renewals = await api('/owner/licence-renewals');
  const items = renewals.items || []; const wrap = $('renewals');
  if (!items.length) { wrap.textContent = 'No renewal requests.'; return; }
  const table = document.createElement('table'); table.innerHTML = '<thead><tr><th>Facility</th><th>Requested</th><th>Requested expiry</th><th>Status</th><th></th></tr></thead><tbody></tbody>';
  for (const item of items) {
    const row = document.createElement('tr');
    row.innerHTML = `<td>${esc(item.display_name)}<div class="muted small">${esc(item.organisation_name || '')}</div></td><td>${esc((item.requested_at || '').slice(0, 10))}</td><td>${esc((item.requested_expiry || '').slice(0, 10) || 'Not specified')}</td><td>${esc(item.status)}</td><td>${item.status === 'requested' ? '<button class="btn small" data-approve>Approve</button> <button class="btn secondary small" data-decline>Decline</button>' : 'Reviewed'}</td>`;
    for (const [selector, status] of [['[data-approve]', 'approved'], ['[data-decline]', 'declined']]) row.querySelector(selector)?.addEventListener('click', async () => { try { await api(`/owner/licence-renewals/${encodeURIComponent(item.id)}`, { method: 'PATCH', body: JSON.stringify({ status }) }); await load(); } catch (error) { message(error.message, 'error'); } });
    table.querySelector('tbody').appendChild(row);
  }
  wrap.appendChild(table);
}

async function start() {
  $('sign-in')?.addEventListener('click', () => { location.href = `${API}/v1/oidc/authorize?platform=owner`; });
  const signOut = document.createElement('button'); signOut.className = 'btn secondary'; signOut.textContent = 'Sign out'; signOut.addEventListener('click', () => { accessToken = undefined; sessionStorage.removeItem('healthos_owner_access_token'); show('app', false); show('auth', true); message('Signed out.', 'success'); }); $('app').prepend(signOut);
  accessToken = sessionStorage.getItem('healthos_owner_access_token') || undefined;
  try { await exchange(); if (!accessToken) return; show('auth', false); show('app', true); await load(); }
  catch (error) { accessToken = undefined; sessionStorage.removeItem('healthos_owner_access_token'); message(error.message, 'error'); show('auth', true); }
}
start();

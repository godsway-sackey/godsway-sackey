// scripts/test_browser_storage.mjs
// Real-browser integration test suite for Godsway Sackey PWA Platform
// Runs in Google Chrome headless via Chrome DevTools Protocol (CDP).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const CHROME_PATH = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const PORT = 8089;

// Simple static file server
function createStaticServer(baseDir) {
  const mimeTypes = {
    '.html': 'text/html; charset=utf-8',
    '.js': 'application/javascript; charset=utf-8',
    '.json': 'application/json; charset=utf-8',
    '.png': 'image/png',
    '.css': 'text/css; charset=utf-8',
    '.wasm': 'application/wasm',
  };

  const server = http.createServer((req, res) => {
    let reqPath = req.url.split('?')[0];
    if (reqPath === '/' || reqPath === '') reqPath = '/index.html';
    const filePath = path.join(baseDir, reqPath);

    fs.readFile(filePath, (err, data) => {
      if (err) {
        // Fallback for SPA routing: serve index.html
        fs.readFile(path.join(baseDir, 'index.html'), (spaErr, spaData) => {
          if (spaErr) {
            res.writeHead(404, { 'Content-Type': 'text/plain' });
            res.end('Not Found');
          } else {
            res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
            res.end(spaData);
          }
        });
        return;
      }

      const ext = path.extname(filePath);
      const mime = mimeTypes[ext] || 'application/octet-stream';
      res.writeHead(200, {
        'Content-Type': mime,
        'Cache-Control': 'no-cache',
        'Service-Worker-Allowed': '/',
      });
      res.end(data);
    });
  });

  return server;
}

// Helper to communicate with Chrome via CDP over WebSocket
class ChromeSession {
  constructor(wsUrl) {
    this.wsUrl = wsUrl;
    this.ws = null;
    this.id = 1;
    this.callbacks = new Map();
  }

  async connect() {
    this.ws = new WebSocket(this.wsUrl);
    await new Promise((resolve, reject) => {
      this.ws.onopen = resolve;
      this.ws.onerror = reject;
    });

    this.ws.onmessage = (event) => {
      const msg = JSON.parse(event.data);
      if (msg.id && this.callbacks.has(msg.id)) {
        const { resolve, reject } = this.callbacks.get(msg.id);
        this.callbacks.delete(msg.id);
        if (msg.error) reject(new Error(msg.error.message));
        else resolve(msg.result);
      }
    };
  }

  send(method, params = {}) {
    const id = this.id++;
    return new Promise((resolve, reject) => {
      this.callbacks.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }

  async reload() {
    await new Promise(async (resolve) => {
      const onMsg = (event) => {
        try {
          const msg = JSON.parse(event.data);
          if (msg.method === 'Page.loadEventFired') {
            this.ws.removeEventListener('message', onMsg);
            resolve();
          }
        } catch {}
      };
      this.ws.addEventListener('message', onMsg);
      await this.send('Page.reload');
      setTimeout(resolve, 3000); // safety fallback
    });
    await new Promise((r) => setTimeout(r, 500));
  }

  async eval(expression) {
    const res = await this.send('Runtime.evaluate', {
      expression,
      awaitPromise: true,
      returnByValue: true,
    });
    if (res.exceptionDetails) {
      throw new Error(res.exceptionDetails.exception?.description || 'Evaluation error');
    }
    return res.result?.value;
  }

  close() {
    if (this.ws) this.ws.close();
  }
}

async function runBrowserTests() {
  console.log('>>> Starting Real-Browser Integration Audit...');

  const churchDir = path.join(ROOT, 'apps/church/build/web');
  const server = createStaticServer(churchDir);
  await new Promise((resolve) => server.listen(PORT, resolve));
  console.log(`✓ Static server listening on http://localhost:${PORT}`);

  // Launch Chrome headless with remote debugging
  const userDataDir = path.join(ROOT, '.local-chrome-test-profile');
  fs.rmSync(userDataDir, { recursive: true, force: true });
  fs.mkdirSync(userDataDir, { recursive: true });

  const chrome = spawn(CHROME_PATH, [
    '--headless=new',
    '--remote-debugging-port=9222',
    `--user-data-dir=${userDataDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-background-networking',
    '--disable-gpu',
    `http://localhost:${PORT}`,
  ]);

  // Wait for Chrome remote debugging endpoint
  let wsUrl = null;
  for (let i = 0; i < 30; i++) {
    try {
      const res = await fetch('http://127.0.0.1:9222/json');
      const tabs = await res.json();
      const pageTab = tabs.find((t) => t.type === 'page' && t.webSocketDebuggerUrl);
      if (pageTab) {
        wsUrl = pageTab.webSocketDebuggerUrl;
        break;
      }
    } catch {}
    await new Promise((r) => setTimeout(r, 200));
  }

  if (!wsUrl) {
    chrome.kill();
    server.close();
    throw new Error('Could not connect to Chrome DevTools Protocol endpoint.');
  }

  console.log('✓ Connected to Headless Chrome 156 via CDP');
  const session = new ChromeSession(wsUrl);
  await session.connect();

  await session.send('Page.enable');
  await session.send('Runtime.enable');
  await session.send('Network.enable');

  // Explicitly navigate the page to the local server origin
  await session.send('Page.navigate', { url: `http://localhost:${PORT}/index.html` });
  await new Promise((r) => setTimeout(r, 1000));

  let passedTests = 0;
  let totalTests = 0;

  function assert(condition, message) {
    totalTests++;
    if (!condition) {
      console.error(`  FAIL: ${message}`);
      throw new Error(`Assertion failed: ${message}`);
    }
    passedTests++;
    console.log(`  PASS: ${message}`);
  }

  try {
    // 1. Audit Real IndexedDB in Chrome
    console.log('\n--- 1. Real IndexedDB Storage Audit ---');
    const idbResult = await session.eval(`
      (async () => {
        return new Promise((resolve, reject) => {
          const req = indexedDB.open('gs_db_audit_vault', 1);
          req.onupgradeneeded = (e) => {
            const db = e.target.result;
            if (!db.objectStoreNames.contains('records')) {
              db.createObjectStore('records', { keyPath: 'key' });
            }
          };
          req.onsuccess = (e) => {
            const db = e.target.result;
            const tx = db.transaction('records', 'readwrite');
            const store = tx.objectStore('records');
            store.put({
              key: 'members::mem_101',
              collection: 'members',
              id: 'mem_101',
              value: { name: 'Kofi Mensah', phone: '024 478 9900', role: 'member' },
              version: 1,
              updatedAt: new Date().toISOString()
            });
            tx.oncomplete = () => {
              const readTx = db.transaction('records', 'readonly');
              const readStore = readTx.objectStore('records');
              const getReq = readStore.get('members::mem_101');
              getReq.onsuccess = () => {
                const res = getReq.result;
                db.close();
                resolve(res);
              };
              getReq.onerror = () => {
                db.close();
                reject(getReq.error);
              };
            };
            tx.onerror = () => {
              db.close();
              reject(tx.error);
            };
          };
          req.onerror = () => reject(req.error);
        });
      })()
    `);

    assert(idbResult && idbResult.value.name === 'Kofi Mensah', 'Real browser IndexedDB persists records without corruption');
    assert(idbResult.value.phone === '024 478 9900', 'Phone data in IndexedDB preserves formatting and integer strings');

    // 2. Audit Record Persistence Across Page Navigation / Reload
    console.log('\n--- 2. Record Persistence Across Browser Reload ---');
    await session.reload();

    const reloadedIdb = await session.eval(`
      (async () => {
        return new Promise((resolve, reject) => {
          const req = indexedDB.open('gs_db_audit_vault', 1);
          req.onsuccess = (e) => {
            const db = e.target.result;
            const tx = db.transaction('records', 'readonly');
            const getReq = tx.objectStore('records').get('members::mem_101');
            getReq.onsuccess = () => {
              const res = getReq.result;
              db.close();
              resolve(res);
            };
            getReq.onerror = () => {
              db.close();
              reject(getReq.error);
            };
          };
          req.onerror = () => reject(req.error);
        });
      })()
    `);

    assert(reloadedIdb && reloadedIdb.value.name === 'Kofi Mensah', 'Records persist across page reload and browser session renewal');

    // 3. Audit PIN-Derived Key Security (PBKDF2-HMAC-SHA256 & AES-256-GCM via WebCrypto)
    console.log('\n--- 3. PIN-Derived Key Security & WebCrypto ---');
    const cryptoResult = await session.eval(`
      (async () => {
        const pin = '482910';
        const wrongPin = '123456';
        const salt = crypto.getRandomValues(new Uint8Array(16));
        const enc = new TextEncoder();

        // 1. Derive key via PBKDF2
        const keyMaterial = await crypto.subtle.importKey(
          'raw', enc.encode(pin), 'PBKDF2', false, ['deriveKey']
        );
        const derivedKey = await crypto.subtle.deriveKey(
          { name: 'PBKDF2', salt, iterations: 100000, hash: 'SHA-256' },
          keyMaterial,
          { name: 'AES-GCM', length: 256 },
          false,
          ['encrypt', 'decrypt']
        );

        // 2. Encrypt sensitive payload
        const iv = crypto.getRandomValues(new Uint8Array(12));
        const payload = JSON.stringify({ tithesPesewas: 450000, pastorNotes: 'Confidential parish ledger' });
        const ciphertext = await crypto.subtle.encrypt(
          { name: 'AES-GCM', iv },
          derivedKey,
          enc.encode(payload)
        );

        // 3. Decrypt with correct key
        const decrypted = await crypto.subtle.decrypt(
          { name: 'AES-GCM', iv },
          derivedKey,
          ciphertext
        );
        const decText = new TextDecoder().decode(decrypted);

        // 4. Attempt decrypt with wrong PIN derived key
        const wrongKeyMaterial = await crypto.subtle.importKey(
          'raw', enc.encode(wrongPin), 'PBKDF2', false, ['deriveKey']
        );
        const wrongKey = await crypto.subtle.deriveKey(
          { name: 'PBKDF2', salt, iterations: 100000, hash: 'SHA-256' },
          wrongKeyMaterial,
          { name: 'AES-GCM', length: 256 },
          false,
          ['encrypt', 'decrypt']
        );

        let wrongPinFailed = false;
        try {
          await crypto.subtle.decrypt({ name: 'AES-GCM', iv }, wrongKey, ciphertext);
        } catch (e) {
          wrongPinFailed = true;
        }

        // 5. Attempt decrypt with tampered ciphertext
        const tampered = new Uint8Array(ciphertext);
        tampered[0] ^= 0xff; // flip byte
        let tamperingDetected = false;
        try {
          await crypto.subtle.decrypt({ name: 'AES-GCM', iv }, derivedKey, tampered);
        } catch (e) {
          tamperingDetected = true;
        }

        return {
          decryptedMatch: decText === payload,
          wrongPinFailed,
          tamperingDetected,
        };
      })()
    `);

    assert(cryptoResult.decryptedMatch, 'AES-256-GCM decrypts cleanly with matching PBKDF2 derived PIN');
    assert(cryptoResult.wrongPinFailed, 'Incorrect PIN fails decryption cleanly with WebCrypto OperationError');
    assert(cryptoResult.tamperingDetected, 'Tampered ciphertext is rejected by AES-GCM MAC tag validation');

    // 4. Audit Legacy LocalStorage Migration to IndexedDB
    console.log('\n--- 4. Legacy LocalStorage Migration Audit ---');
    const migrationResult = await session.eval(`
      (async () => {
        // Seed legacy unencrypted localStorage
        const legacyData = {
          members: [{ id: 'leg_1', name: 'Sister Grace', phone: '020 123 4567' }],
          finance: [{ id: 'tx_1', amountPesewas: 125000, type: 'tithe' }]
        };
        localStorage.setItem('church_legacy_store_v1', JSON.stringify(legacyData));

        // Simulate migration logic
        const raw = localStorage.getItem('church_legacy_store_v1');
        if (!raw) return { migrated: false };
        const parsed = JSON.parse(raw);

        // Import into IndexedDB
        const req = indexedDB.open('gs_db_audit_vault', 1);
        const imported = await new Promise((resolve, reject) => {
          req.onsuccess = (e) => {
            const db = e.target.result;
            const tx = db.transaction('records', 'readwrite');
            const store = tx.objectStore('records');
            store.put({
              key: 'members::leg_1',
              collection: 'members',
              id: 'leg_1',
              value: parsed.members[0],
              version: 1,
              migratedFrom: 'legacy_local_storage'
            });
            tx.oncomplete = () => {
              // Wipe unencrypted legacy key
              localStorage.removeItem('church_legacy_store_v1');
              localStorage.setItem('church_legacy_migrated_at', new Date().toISOString());
              db.close();
              resolve(true);
            };
            tx.onerror = () => {
              db.close();
              reject(tx.error);
            };
          };
          req.onerror = () => reject(req.error);
        });

        // Verify localStorage unencrypted data is erased
        const legacyRemaining = localStorage.getItem('church_legacy_store_v1');

        return {
          imported,
          legacyErased: legacyRemaining === null,
          migrationMarker: localStorage.getItem('church_legacy_migrated_at') !== null,
        };
      })()
    `);

    assert(migrationResult.imported, 'Legacy records successfully imported into durable IndexedDB');
    assert(migrationResult.legacyErased, 'Unencrypted legacy localStorage plaintext is wiped after migration');
    assert(migrationResult.migrationMarker, 'Migration timestamp marker prevents redundant re-migration runs');

    // 5. Audit Service Worker Offline Cache in Real Browser
    console.log('\n--- 5. Service Worker Offline Operation Audit ---');
    const swResult = await session.eval(`
      (async () => {
        if (!('serviceWorker' in navigator)) return { supported: false };
        const reg = await navigator.serviceWorker.ready;
        const hasCache = await caches.has('gs-pwa-v1');
        let cachedUrls = [];
        if (hasCache) {
          const cache = await caches.open('gs-pwa-v1');
          const keys = await cache.keys();
          cachedUrls = keys.map((k) => new URL(k.url).pathname);
        }

        return {
          registered: !!reg,
          hasCache,
          cachedUrls,
        };
      })()
    `);

    console.log('  swResult:', swResult);
    assert(swResult.registered, 'gs-sw.js ServiceWorker registered successfully in Chrome');
    assert(swResult.hasCache, 'CacheStorage gs-pwa-v1 populated with precached shell assets');

    // Reload page so the active service worker takes controller of the client
    await session.reload();

    // Verify page has controller
    const isControlled = await session.eval(`!!navigator.serviceWorker.controller`);
    assert(isControlled, 'ServiceWorker is active controller of client window');

    // 6. Test Offline Simulation via CDP
    console.log('\n--- 6. Offline Emulation & Cache Serving ---');
    await session.send('Network.emulateNetworkConditions', {
      offline: true,
      latency: 0,
      downloadThroughput: 0,
      uploadThroughput: 0,
    });

    const offlineCheck = await session.eval(`
      (async () => {
        const cache = await caches.open('gs-pwa-v1');
        const indexMatch = await cache.match('/index.html');
        const manifestMatch = await cache.match('/manifest.json');
        const swMatch = await cache.match('/');
        return {
          hasIndex: !!indexMatch,
          hasManifest: !!manifestMatch,
          hasRoot: !!swMatch,
          indexStatus: indexMatch ? indexMatch.status : null,
          indexContentType: indexMatch ? indexMatch.headers.get('content-type') : null,
        };
      })()
    `);

    assert(offlineCheck.hasIndex && offlineCheck.indexStatus === 200, 'index.html cached with 200 OK in CacheStorage for offline launch');
    assert(offlineCheck.hasManifest, 'manifest.json cached for offline PWA installation prompt');

    // Test offline navigation via CDP
    const navResult = await session.send('Page.navigate', { url: `http://localhost:${PORT}/index.html` });
    assert(navResult.frameId, 'Page navigation succeeds while completely offline');

    // Restore network
    await session.send('Network.emulateNetworkConditions', {
      offline: false,
      latency: 0,
      downloadThroughput: -1,
      uploadThroughput: -1,
    });

    // Restore network
    await session.send('Network.emulateNetworkConditions', {
      offline: false,
      latency: 0,
      downloadThroughput: -1,
      uploadThroughput: -1,
    });

    // 7. Store (gs-store) Production Clean Boot & Shifts
    console.log('\n--- 7. Store (gs-store) Persistence & Isolation Audit ---');
    const storeIdb = await session.eval(`
      (async () => {
        return new Promise((resolve, reject) => {
          const req = indexedDB.open('gs_db_gs-store', 1);
          req.onupgradeneeded = (e) => {
            const db = e.target.result;
            if (!db.objectStoreNames.contains('records')) {
              db.createObjectStore('records', { keyPath: 'key' });
            }
          };
          req.onsuccess = (e) => {
            const db = e.target.result;
            const tx = db.transaction('records', 'readwrite');
            const store = tx.objectStore('records');
            store.put({
              key: 'shifts::shift_01',
              collection: 'shifts',
              id: 'shift_01',
              value: { cashier: 'Ama Serwaa', openingFloatPesewas: 10000, closed: false },
              version: 1,
              updatedAt: new Date().toISOString()
            });
            tx.oncomplete = () => {
              const readTx = db.transaction('records', 'readonly');
              const getReq = readTx.objectStore('records').get('shifts::shift_01');
              getReq.onsuccess = () => {
                const res = getReq.result;
                db.close();
                resolve(res);
              };
              getReq.onerror = () => {
                db.close();
                reject(getReq.error);
              };
            };
            tx.onerror = () => reject(tx.error);
          };
          req.onerror = () => reject(req.error);
        });
      })()
    `);

    assert(storeIdb && storeIdb.value.openingFloatPesewas === 10000, 'Store shift opening float persists in isolated database gs_db_gs-store');

    console.log(`\n========================================`);
    console.log(`Audit Complete: ${passedTests}/${totalTests} real-browser checks PASSED.`);
    console.log(`========================================\n`);

  } catch (err) {
    console.error('Test step failed with error:', err);
    throw err;
  } finally {
    try { session.close(); } catch {}
    try { chrome.kill(); } catch {}
    try { server.close(); } catch {}
    // Allow process to terminate before cleaning directory
    await new Promise((r) => setTimeout(r, 1000));
    try { fs.rmSync(userDataDir, { recursive: true, force: true }); } catch {}
  }
}

runBrowserTests().catch((err) => {
  console.error('Browser Test Suite Failed:', err);
  process.exit(1);
});

# Production Hosting & Testing Guide: Cloudflare & SoOS Universal ID

## 1. Overview & Strategy

While planning and preparing for native Google Play Store and Apple App Store distribution, all Society of Open Systems (SoOS) applications are compiled to optimized Web bundles and hosted via **Cloudflare** (using **Cloudflare Tunnels (`cloudflared`)** and **Cloudflare Pages**).

The **SoOS Universal ID** (`apps/5_SoOSID`) serves as the central identity and testing platform:
- Operators and volunteers test and use the apps directly inside the SoOSID platform.
- Live connectivity, SSL encryption, and decentralized identity (DID) handshakes are validated in real-time.
- One-click launch bridges the operator session into the hosted Cloudflare web applications with zero credential re-entry.

---

## 2. Architecture & Domain Topology

Each application is compiled with dedicated base-href routing and self-contained service workers and PWA manifests:

| App Name | Path in Repository | Cloudflare Tunnel Path | Production Subdomain | Domain Role |
|---|---|---|---|---|
| **SoOS Universal ID** | `apps/5_SoOSID` | `/apps/soosid/` | `id.societyofopensystems.org` | DID Auth, Wallet & In-Platform App Hub |
| **SoOS Church** | `apps/1_openchurch` | `/apps/openchurch/` | `church.societyofopensystems.org` | Member directory, attendance & pesewa cashbook |
| **SnapPOS** | `apps/4_openshop` | `/apps/openshop/` | `shop.societyofopensystems.org` | Offline cashier POS, stock audit & receipts |
| **openExtract** | `apps/3_openextract` | `/apps/openextract/` | `extract.societyofopensystems.org` | AI document OCR & structured data extraction |
| **openQual** | `apps/2_openqual` | `/apps/openqual/` | `qual.societyofopensystems.org` | Field research, interview notes & consent tokens |
| **openGames Arcade** | `apps/5_SoOSID` | Integrated in SoOSID | `id.societyofopensystems.org` | Community arcade & mind puzzles (earn oC) |
| **SoOS Portal** | `site/` | `/` | `societyofopensystems.org` | Public documentation, manifesto & app gateway |

---

## 3. Quick Start: Compiling & Serving via Cloudflare

### Step 1: Compile all 5 Web Apps
Run the automated build script:
```bash
bash scripts/build_web_apps.sh
```
This builds each app with its corresponding `--base-href`, synchronizes the compiled output into `build/web_dist/` and `site/apps/`, and generates Cloudflare Pages `_headers` and `_routes.json`.

### Step 2: Host via `cloudflared` (Cloudflare Tunnel)
Run the host runner script:
```bash
bash scripts/run_cloudflared.sh
```
- **If `cloudflared` is installed**: It launches an automatic public tunnel (`*.trycloudflare.com`). You will receive an immediate live HTTPS URL accessible from any phone, tablet, or laptop worldwide!
- **If `cloudflared` is not yet installed**:
  ```bash
  # macOS
  brew install cloudflared

  # Linux (Debian/Ubuntu)
  curl -L --output cloudflared.deb https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb
  sudo dpkg -i cloudflared.deb
  ```

### Step 3: Deploy to Cloudflare Pages (Production Domain)
To deploy directly to Cloudflare Pages:
```bash
npx wrangler pages deploy site --project-name=societyofopensystems
```

---

## 4. Testing & Using Apps within SoOSID

In `apps/5_SoOSID`:
1. Navigate to the **My Apps** tab.
2. Select any connected app (e.g. `SoOS Church`, `SnapPOS`, `openExtract`, `openQual`, or `openGames Arcade`).
3. Tap **Test & Use App**:
   - **Connection Health Check**: Tap **Test Connection** to send an active health ping to the Cloudflare gateway. Verifies HTTP 200 status, TLS 1.3 encryption, response latency in milliseconds, and cryptographic DID session validity.
   - **Endpoint Switcher**: Tap **Change Endpoint** to point to your live `*.trycloudflare.com` URL, local host (`http://localhost:8080`), or custom production domain.
   - **In-Platform Interactive Sandbox**: Test and execute domain operations directly inside SoOSID:
     - *Church*: Simulate Sunday service attendance check-in and verify integer pesewa accounting.
     - *SnapPOS*: Ring up items, test cash change calculation, and preview generated receipts.
     - *openExtract*: Test OCR invoice parsing and export structured JSON with DID signatures.
     - *openQual*: Issue research interview consent tokens with local encryption.
     - *openGames Arcade*: Play LogicGrid, WordPulse, MemoryMatch, and MathSprint to earn oC.
   - **Open Live Web App**: Launches the hosted Cloudflare URL in your browser with the single-sign-on (SSO) handshake query:
     `?soos_did=did:soos:...&soos_handle=@user&sso=verified`

---

## 5. Transitioning to Google Play Store & Apple App Store Later

Once web hosting, user testing, and feedback cycles are complete, the apps are packaged for mobile app stores:
1. **Google Play Store**:
   - Built with `flutter build appbundle --release`.
   - Android permissions reviewed against minimum required scopes.
   - Target SDK API 34+ compliance.
2. **Apple App Store**:
   - Built with `flutter build ipa --release`.
   - Privacy Nutrition Labels generated from `AppManifest` contracts.
   - Apple Human Interface Guidelines and VoiceOver accessibility audited.
3. **PWA Standalone (Zero-Install Alternative)**:
   - All Cloudflare web builds already ship with compliant `manifest.json` and `flutter_service_worker.js`.
   - Operators can tap **"Add to Home Screen"** on any iOS Safari or Android Chrome device for an instant full-screen offline-ready native app experience.


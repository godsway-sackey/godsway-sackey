# SoOS website form collection (Cloudflare Pages + KV)

The public app-request form posts to `/api/submissions` through `functions/api/submissions.js`. Successful POST requests create records with keys `submissions/app_request/<uuid>` in a private Workers KV namespace. No email is sent, and there is **no public list/read endpoint**. GET returns 405. The form shows success only after KV acknowledges the write.

## Cloudflare setup (account owner)
1. Create a Workers KV namespace, for example `soos-form-submissions`.
2. Open **Workers & Pages → soos-arena → Settings → Bindings → Add → KV namespace**.
3. Bind the namespace under the **exact variable name `SOOS_SUBMISSIONS`**. Apply it to the intended deployment environment (production and preview separately as needed).
4. **Redeploy the Pages project** after adding the binding. Without it, POST returns 503 and no submission is claimed.
5. For local testing use `npx wrangler pages dev site --kv=SOOS_SUBMISSIONS` at repository root, or the appropriate Pages dev environment. Git integration discovers `/functions` at the repository root (not inside the static `site/` output directory).

## How to review/export
Cloudflare dashboard → Storage & databases → KV → `soos-form-submissions` → filter keys starting with `submissions/app_request/`. Inspect entries there; use Wrangler KV key-list/get or an authorised export script to collect JSON for Python. Do not expose raw records through a public endpoint, a static JSON file or a browser token. The UUID/reference is not proof of identity or authorisation.

## Release precautions
- Test storage using a synthetic request and verify one matching KV key.
- Add Turnstile or equivalent abuse prevention and appropriate server-side rate limits before broadly advertising anonymous submissions. The included hidden honeypot is minimal and not an adequate standalone anti-abuse system.
- Publish a clear retention period and data subject request method before the public launch. Do not request patient data, payment credentials or confidential research material.
- No Cloudflare binding, account access, deployment, production test or Python export has been performed by this change.

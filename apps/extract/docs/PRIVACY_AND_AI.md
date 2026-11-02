# openExtract — Security, Provider Configuration and Cost Guide
Version 1.0 — 2026-10-13

## 1. What is genuinely free?
**Free offline OCR** can use on-device platform text recognition without a per-document API bill. Model SDK licenses, minimum supported OS, and handset hardware compatibility must still be checked. OCR output may be wrong for handwriting, blur, or complex tables.

**Gemini API Free Tier** is not a SoOS entitlement. It currently supports certain model usage within provider-set rate limits. Provider documentation says free-tier content can be used to improve products; production/paid services provide different data terms. This alone makes it inappropriate as a background default for confidential health records. Any model, geography, limit and price may change without warning.

**OpenAI API** has separate billing from ChatGPT. Trial/promotion balances are not promised; use only credits actually shown in the API account. No embedded SoOS key and no shared gratis AI service promised.

## 2. Recommended configuration UX
Settings > AI & Agents > Add agent:
- Agent label: e.g. `Register column extractor`.
- Provider: Gemini / OpenAI. Show privacy tier and link to terms.
- Model: selectable supported model fetched/validated when online; cached display when offline, never assume a model is free.
- Credential: user-provided personal key securely stored, masked after save, removable; production ideally via proxy-broker. Test connection with **synthetic text**, not a document.
- Processing scope: OCR text ONLY (default); OCR text + selected crop (requires separate consent).
- Instructions: bounded free text to define domain/column labels; always subordinate to no-invention rules.
- Safety: daily request and estimated-token cap, per-page approval, size/timeout limit; explicit cost warning. Do not claim exact cost without model usage numbers.
- Sensitive data switch: medical/sensitive blocks unapproved free-tier remote requests and logs warning.

## 3. Threat model and mitigations
| Threat | Mitigation / acceptance check |
|---|---|
| Lost/stolen phone | encrypted DB + files, OS Keychain/Keystore backed keys, app lock, no notifications with content |
| Cloud leakage of medical notes | offline default; consent-gated provider allowlist; sensitive free-tier cloud blocked by default; data minimization |
| Embedded secret extraction | no SoOS hardcoded key; backend credentials preferred; BYO key treated as revocable and device-bound, not tamper-proof |
| Provider outage/quota exhausted | retain local OCR results; fallback to manual review/export; no silent retry loops |
| Hallucinated amounts/clinical text | evidence-linked review, unknown->null, never auto-accept AI, raw OCR preserved |
| Document prompt injection | treat OCR/document content as data; validate against fixed policy/schema and column allowlist |
| Plaintext exports copied elsewhere | explicit user action/warning, generic filename, no auto-share, encrypted backup alternative |
| CSV formulas | escape/guard leading formula characters in text-type cells and test spreadsheet roundtrip |
| Improper key backup | secure-store ref only; backup contains no secrets |
| Image gallery leakage | app camera writes into encrypted vault, not auto gallery; control temporary files |
| Unauthorized multi-user sharing | single-user MVP; later repository level RBAC and cryptographic device pairing for P2P |

## 4. Prohibited claims and processing
No assertion of guaranteed 100% recognition. No local-privacy claim while remote AI is activated. No guarantee of regulatory compliance for health records without assessment, contractual assurances, and jurisdictional review. No patient info in demo logs, tests, screenshots, or hosted free AI trials. No automatic model training, cloud backups, or clinical diagnosis.

## 5. Primary references (check again before build/release)
- https://developers.google.com/ml-kit/guides
- https://developer.apple.com/documentation/vision/recognizing-text-in-images
- https://ai.google.dev/gemini-api/docs/pricing
- https://ai.google.dev/gemini-api/docs/billing
- https://ai.google.dev/gemini-api/docs/api-key
- https://ai.google.dev/gemini-api/docs/structured-output
- https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform
- https://help.openai.com/en/articles/8264644-how-can-i-set-up-prepaid-billing

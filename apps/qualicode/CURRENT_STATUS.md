# QualiCode App — Current Status

**Application:** QualiCode (Qualitative Research & Survey Codebook)  
**Target Domain:** `qualicode.godsway-sackey.org`  
**Location:** `apps/qualicode`  
**Current Milestone:** Architectural Foundation / Prototype Shell  
**Last Updated:** November 2026  

---

## 1. Executive Summary

QualiCode is an accessible, privacy-centric qualitative research and survey codebook management application designed for independent field researchers, evaluators, sociologists, and health policy analysts. It avoids expensive proprietary license traps ($800–$2,000/yr NVivo/ATLAS.ti fees) while enforcing rigorous research data ethics: keeping confidential informant transcripts, audio records, and field notes strictly on local hardware with verified encryption.

The current implementation provides the architectural shell, project metadata configuration, and cryptographic envelope foundation, while placeholder pages explicitly guard unbuilt data storage and coding features.

---

## 2. Feature Completeness Audit

| Feature Area | Implementation Status | Completeness | Details |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | Screen 2 6-digit PIN keypad layout, Ghana research ethics terms agreement checkbox (`terms_agreement_checkbox`), session isolation model. |
| **Navigation & Brand** | Complete | 100% | Exactly 4 bottom tabs (`Projects`, `Data`, `Coding`, `Analysis`) via `SoosBottomNav` (>=92sp height, >=34sp icons, >=15sp text, active high-contrast `#B42318` marker). Settings accessible as top-bar header action. Fully responsive at 200% text scaling. |
| **Project Setup** | Operational Foundation | 85% | Create research projects with Title, Study Type (Individual In-Depth Interviews [IDI], Focus Group Discussions [FGD], Mixed Sources), and Methodological Approach (Codebook Thematic Analysis, Reflexive Thematic, Framework Analysis, Custom). Title validation. |
| **Cryptographic Envelope** | Operational Foundation | 75% | `VaultCipher` unit-tested with AES-256 GCM envelope encryption for portable session export. |
| **Data Workspace (Transcripts)** | Stubbed / Guarded | 15% | Explicitly gated with `_UnavailableFeaturePage`. Recording, transcript import, and source storage are disabled until audited encrypted local storage is landed. |
| **Coding Workspace** | Stubbed / Guarded | 10% | Explicitly gated with `_UnavailableFeaturePage`. Text segment selection, code assignment, and coding stripes are not yet interactive. |
| **Codebook Management** | Incomplete | 20% | Code taxonomy data structures are designed, but UI codebook tree manager (parent codes, child codes, operational definitions, inclusion/exclusion rules) is not yet implemented. |
| **Analysis & Matrix** | Stubbed / Guarded | 10% | Framework matrix and query tools remain unavailable. |
| **Export & Portability** | Incomplete | 20% | Lacks REFI-QDA Codebook XML, CSV code frequency matrix, and Word report exports. |

---

## 3. Known Limitations & Technical Debt

1. **Gated Features**: Three out of four main workspaces (`Data`, `Coding`, `Analysis`) are non-interactive informational stubs to prevent silent data loss or fake functionality before real storage is built.
2. **Transcript Processing**: Needs a robust text segmenter supporting rich text, speaker turn identification, timestamps, and line numbers.
3. **Inter-Coder Reliability**: No mechanism to compare independent coder annotations on the same transcript (Cohen's Kappa / percentage agreement).
4. **Offline Persistence**: Project records currently live only in memory during the active session.

---

## 4. Verification & Testing

- Automated tests in `test/session_setup_test.dart`, `test/vault_cipher_test.dart`, and `test/app_smoke_test.dart` pass 7/7 test cases.
- Validates PIN setup validation, AES-256 envelope round-tripping, responsive navigation, and strict feature gating without layout overflow.
- Repository structure conforms to `scripts/verify_structure.py`.


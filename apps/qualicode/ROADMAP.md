# QualiCode App — Roadmap to Full Completion

**Application:** QualiCode (Qualitative Research & Survey Codebook)  
**Target Domain:** `qualicode.godsway-sackey.org`  
**Location:** `apps/qualicode`  
**Target Maturity:** Production-Grade Open Qualitative Analysis Workstation  

---

## 1. Vision & Strategic Direction

Evolve QualiCode into the premier free, accessible, and ethically air-gapped qualitative data analysis workstation (CAQDAS). It will empower independent researchers, university scholars, and NGO monitoring specialists across the Global South to transcribe, code, structure, and synthesize qualitative evidence without leaking vulnerable interviewees' narratives to commercial cloud servers.

---

## 2. Phased Development Plan

```mermaid
flowchart LR
    P1["Phase 1: Encrypted Transcript Vault"] --> P2["Phase 2: Interactive Text Coding & Memos"]
    P2 --> P3["Phase 3: Hierarchical Codebook & Framework Matrix"]
    P3 --> P4["Phase 4: Inter-Coder Reliability & REFI-QDA"]
```

### Phase 1: Encrypted Transcript Vault & Audio Player
- **Encrypted Source Storage**:
  - Implement SQLite/IndexedDB vault with AES-256 GCM authenticated encryption.
  - Multi-format transcript importer: plain text (`.txt`), Word documents (`.docx`), subtitle files (`.vtt`, `.srt`), and CSV survey responses.
- **Participant Metadata & Anonymization**:
  - Participant registry linking pseudo-identifiers (e.g. `P01_Female_Nurse_Accra`) to transcripts.
  - Built-in PII pseudonymizer tool to redact real names, hospital names, or locations before analysis.
- **Synchronized Audio Player**:
  - Lightweight audio player for `.m4a`, `.mp3`, `.wav` field recordings with slow-down (0.8x, 0.5x), rewind (5s), and timestamp auto-insertion.

### Phase 2: Interactive Text Coding Workspace
- **Rich Text Annotation Canvas**:
  - Fluid text selection on phone, tablet, and desktop: highlight text and attach codes instantly.
  - Visual coding stripes in the right margin showing overlapping applied codes.
  - Color-coded badges for thematic categories.
- **Analytical Field Memos**:
  - Attach reflexive researcher notes to specific text paragraphs, codes, or entire transcripts.
  - Filter memos by research question or date.

### Phase 3: Hierarchical Codebook & Framework Analysis Matrix
- **Visual Codebook Manager**:
  - Tree-structured hierarchy (Themes, Categories, Sub-codes).
  - Explicit code definitions: Short Label, Operational Definition, When to Use (Inclusion Criteria), When Not to Use (Exclusion Criteria), and Typical Exemplar Quote.
  - Merge, split, and rename codes with automatic retroactive propagation across all transcripts.
- **Framework Thematic Matrix**:
  - Grid view: Rows = Cases/Participants; Columns = Themes/Codes.
  - Cell synthesis: automatically aggregates coded quotations and allows the researcher to draft summary matrices.

### Phase 4: Inter-Coder Reliability & Standard Exports
- **Blind Multi-Coder Agreement**:
  - Independent double-coding mode on identical transcripts.
  - Calculate inter-rater agreement (Percentage agreement and Cohen's Kappa score) to establish research rigor.
- **Open Standards Interoperability (REFI-QDA)**:
  - Full import and export of REFI-QDA Codebook XML (`.qdc`) and Project (`.qdpx`) standards.
  - Export structured qualitative appendices (Codebook Table, Thematic Frequency Matrix, Quotation Reports) formatted directly for journal publication in Word (`.docx`) and PDF.


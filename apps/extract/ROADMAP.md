# Extract App — Roadmap to Full Completion

**Application:** Extract (Document Metadata Extraction & Record Processing)  
**Target Domain:** `extract.godsway-sackey.org`  
**Location:** `apps/extract`  
**Target Maturity:** Production-Grade On-Device Document Digitization Engine  

---

## 1. Vision & Strategic Direction

Position Extract as the premier zero-leakage, on-device document extraction tool for sensitive institutional records. It will allow public health officers, field researchers, clinic managers, and accountants to point a camera at messy paper logs or drop high-resolution PDFs, automatically reconstruct structured database rows, review cells visually with high-confidence snapping, and export directly to CSV/DHIS2/SQL without a single byte leaving the device.

---

## 2. Phased Development Plan

```mermaid
flowchart LR
    P1["Phase 1: On-Device Embedded OCR & Vault"] --> P2["Phase 2: Visual Bounding-Box Overlay & Snapping"]
    P2 --> P3["Phase 3: Visual Template Designer & PDF Splitting"]
    P3 --> P4["Phase 4: Direct System Connectors (DHIMS2, Excel)"]
```

### Phase 1: On-Device Embedded OCR & Encrypted Vault (High Priority)
- **Local OCR Engine Integration**:
  - Web: Embed compiled WebAssembly Tesseract.js / ONNX runtime with pre-bundled English character training data.
  - Mobile/Desktop: Integrate Google ML Kit on-device text recognizer (100% offline, zero internet permissions required).
  - Replace `UnavailableOcrEngine` with automatic text recognition returning word tokens, bounding polygons, and confidence scores.
- **Encrypted Job Vault**:
  - Persist document images and OCR results in local SQLite/IndexedDB encrypted with the admin PIN.
  - Resume interrupted review sessions seamlessly across device restarts.

### Phase 2: Visual Bounding-Box Overlay & Cell Snapping
- **Side-by-Side / Overlay Review Canvas**:
  - Interactive split screen: original scanned document on the left (or top), extracted table on the right.
  - Tapping any cell in the table highlights the exact corresponding bounding box on the original document image.
  - "Snap & Type" magnifier: zoom in on unclear handwritten numbers or faded ink stamps to assist rapid manual correction.
- **Enhanced Table Reconstruction Algorithm**:
  - Horizontal and vertical rule-line detector using computer vision heuristics to correctly segment irregular column widths and multi-line row entries.

### Phase 3: Visual Extraction Template Designer
- **Drag-and-Drop Template Studio**:
  - Allow users to upload a sample blank paper form (e.g. maternal health line list, delivery register, custom invoice).
  - Draw bounding boxes over columns, define column names, data types (Integer, Date, Phone, Choice), and validation rules.
  - Save and export reusable template definitions (`.json`) for team sharing.
- **Multi-Page Batch Processing**:
  - Split multi-page PDF files and batch image imports into ordered job queues with progress indicators.

### Phase 4: Direct Export Connectors & Automated Reconciliation
- **Advanced Export Formats**:
  - Direct Excel workbook generation (`.xlsx`) with formatted headers, auto-calculated column sums, and data validation drop-downs.
  - SQLite database export for direct import into institutional relational databases.
- **Automated Duplicate Detection**:
  - Flag potential duplicate document submissions based on invoice number, patient code, or date/amount collisions.


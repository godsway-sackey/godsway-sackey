import 'package:flutter/foundation.dart';
import 'package:gs_admin/gs_admin.dart';

import '../features/ai/privacy_policy_engine.dart';
import '../features/export/export_service.dart';
import '../features/ocr/ocr_engine.dart';
import '../features/ocr/table_reconstructor.dart';
import '../features/profiles/profile_repository.dart';
import '../features/review/field_validator.dart';
import 'job_state.dart';
import 'models.dart';

/// Session-only openExtract store.
///
/// DEMO STATUS: everything lives in memory and disappears when the app
/// closes. Nothing is written to device storage until the encrypted vault
/// (APP_SPEC §5) is implemented and tested.
class ExtractStore extends ChangeNotifier {
  ExtractStore({
    List<ExtractionProfile>? profiles,
    this.ocrEngine = const UnavailableOcrEngine(),
    String? initialAdminPin,
    bool initiallyUnlocked = false,
  })  : _profiles = [...(profiles ?? ProfileRepository.bundledProfiles())],
        authService = GsAuthService(adminPin: initialAdminPin) {
    if (initialAdminPin != null && initiallyUnlocked) {
      authService.unlockWithPin(initialAdminPin);
    }
    authService.addListener(notifyListeners);
  }

  final GsAuthService authService;
  final OcrEngine ocrEngine;
  final List<ExtractionProfile> _profiles;
  final List<ExtractionJob> _jobs = [];
  final List<ExportEvent> _exportEvents = [];
  final Map<String, List<OcrLine>> _stageALines = {};
  static const _reconstructor = TableReconstructor();
  static const _exporter = ExportService();
  static const _policy = PrivacyPolicyEngine();

  SensitivityLevel defaultSensitivity = SensitivityLevel.confidential;
  int _seq = 0;

  @override
  void dispose() {
    authService.removeListener(notifyListeners);
    super.dispose();
  }

  // -------------------------------------------------------------- auth

  bool get hasAdminPin => authService.isInitialized;
  bool get isUnlocked => authService.isUnlocked;
  String get actor => authService.currentUser?.name ?? 'Administrator';

  void setupAdminPin(String pin, {String name = 'Administrator'}) =>
      authService.initializeAdmin(pin: pin, name: name);
  bool unlockWithPin(String pin) => authService.unlockWithPin(pin);
  void lockApp() => authService.lock();

  // ----------------------------------------------------------- queries

  List<ExtractionProfile> get profiles => List.unmodifiable(_profiles);
  List<ExtractionJob> get jobs =>
      List.unmodifiable([..._jobs]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));
  List<ExportEvent> get exportEvents =>
      List.unmodifiable(_exportEvents.reversed.toList());
  List<ExtractionJob> get exportableJobs =>
      jobs.where((j) => j.isFullyReviewed).toList();

  ExtractionJob job(String id) => _jobs.firstWhere((j) => j.id == id,
      orElse: () => throw ArgumentError('Unknown job $id'));

  ExtractionProfile profile(String id) => _profiles.firstWhere((p) => p.id == id,
      orElse: () => throw ArgumentError('Unknown profile $id'));

  /// No AI provider ships in this build, so this always explains why AI is off.
  AiPolicyDecision aiDecisionFor(ExtractionJob job) => _policy.evaluate(
      AiRequestContext(jobId: job.id, sensitivity: job.sensitivity));

  String _id(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}-${++_seq}';

  void _move(ExtractionJob job, JobState to, {String? detail}) {
    job.state = checkedTransition(job.state, to);
    job.updatedAt = DateTime.now();
    job.history.add(ReviewEvent(
        at: job.updatedAt, actor: actor, action: 'state:${to.name}', detail: detail ?? ''));
  }

  // ---------------------------------------------------------- capture

  ExtractionJob createJob({
    required String sourceLabel,
    Uint8List? imageBytes,
    String? mimeType,
    String? profileId,
    SensitivityLevel? sensitivity,
  }) {
    final now = DateTime.now();
    final p = profileId != null ? profile(profileId) : _profiles.first;
    final job = ExtractionJob(
      id: _id('job'),
      document: SourceDocument(
        id: _id('doc'),
        sourceLabel: sourceLabel,
        originalBytes: imageBytes,
        mimeType: mimeType,
        createdAt: now,
      ),
      profile: p,
      sensitivity: sensitivity ?? _strictest(defaultSensitivity, p.sensitivity),
      createdAt: now,
    );
    _jobs.add(job);
    _move(job, JobState.captured, detail: sourceLabel);
    notifyListeners();
    return job;
  }

  static SensitivityLevel _strictest(SensitivityLevel a, SensitivityLevel b) =>
      a.index >= b.index ? a : b;

  /// Rotates the derivative view only; original bytes are untouched.
  void rotateImage(String jobId) {
    final j = job(jobId);
    if (!j.document.hasImage) return;
    j.document.quarterTurns = (j.document.quarterTurns + 1) % 4;
    if (j.state == JobState.captured || j.state == JobState.enhanced) {
      _move(j, JobState.enhanced, detail: 'rotate');
    }
    notifyListeners();
  }

  /// Changing the template discards unreviewed records (they are rebuilt
  /// from the same Stage A text) so nothing is duplicated.
  void setProfile(String jobId, String profileId) {
    final j = job(jobId);
    final p = profile(profileId);
    if (j.profile.id == p.id) return;
    j.profile = p;
    j.sensitivity = _strictest(j.sensitivity, p.sensitivity);
    if (_stageALines[j.id] != null) {
      _rebuild(j, _stageALines[j.id]!, j.ocrEngineId!);
    }
    notifyListeners();
  }

  void setSensitivity(String jobId, SensitivityLevel level) {
    job(jobId).sensitivity = level;
    notifyListeners();
  }

  // ---------------------------------------------------------- Stage A

  /// Runs the on-device engine. Returns an error message, or null on success.
  Future<String?> runOcr(String jobId) async {
    final j = job(jobId);
    if (!ocrEngine.isAvailable) return ocrEngine.unavailableReason;
    if (!j.document.hasImage) return 'This job has no image to read.';
    _move(j, JobState.ocrProcessing);
    notifyListeners();
    try {
      final result = await ocrEngine.recognize(OcrInput(
        bytes: j.document.originalBytes!,
        quarterTurns: j.document.quarterTurns,
        mimeType: j.document.mimeType,
      ));
      _rebuild(j, result.lines, result.engineId);
      return null;
    } on OcrException catch (e) {
      j.lastError = e.message;
      _move(j, JobState.error, detail: 'ocr');
      notifyListeners();
      return e.message;
    }
  }

  /// Uses text the person typed while looking at the source.
  void applyTranscription(String jobId, String text) {
    final j = job(jobId);
    _rebuild(j, text.split(RegExp(r'\r\n|\r|\n')).map(OcrLine.new).toList(),
        'manual-transcription');
  }

  void _rebuild(ExtractionJob j, List<OcrLine> lines, String engineId) {
    if (j.state != JobState.ocrReady) _move(j, JobState.ocrReady, detail: engineId);
    j.ocrEngineId = engineId;
    j.ocrAt = DateTime.now();
    j.lastError = null;
    j.transcript = lines.map((l) => l.text).join('\n');
    _stageALines[j.id] = List.unmodifiable(lines);
    final result = _reconstructor.reconstruct(lines, j.profile);
    j.jobNotes
      ..clear()
      ..addAll(result.notes);
    // Replace, never append: re-running Stage A cannot duplicate records.
    j.records
      ..clear()
      ..addAll(result.rows.map((row) => _toRecord(j, row)));
    _move(j, JobState.reviewInProgress);
    notifyListeners();
  }

  ExtractedRecord _toRecord(ExtractionJob j, CandidateRow row) {
    final fields = <String, ExtractedField>{};
    for (final c in j.profile.outputColumns) {
      final raw = row.cells[c.key];
      if (raw == null) {
        fields[c.key] = ExtractedField(key: c.key, status: FieldStatus.missing);
      } else if (FieldValidator.unreadableCell.hasMatch(raw)) {
        fields[c.key] = ExtractedField(key: c.key, rawValue: raw, status: FieldStatus.unreadable);
      } else {
        final flags = FieldValidator.check(c.type, raw);
        fields[c.key] = ExtractedField(
          key: c.key,
          rawValue: raw,
          value: raw,
          status: flags.contains('Marked unclear') ? FieldStatus.uncertain : FieldStatus.ok,
          flags: flags,
        );
      }
    }
    return ExtractedRecord(
        id: _id('rec'), sourceRow: row.sourceRow, fields: fields, warnings: row.warnings);
  }

  // ----------------------------------------------------------- review

  ExtractedRecord _record(ExtractionJob j, String recordId) =>
      j.records.firstWhere((r) => r.id == recordId);

  void _afterReview(ExtractionJob j) {
    if (j.isFullyReviewed && j.state == JobState.reviewInProgress) {
      _move(j, JobState.reviewed);
    } else if (!j.isFullyReviewed &&
        (j.state == JobState.reviewed || j.state == JobState.exported)) {
      _move(j, JobState.reviewInProgress);
    }
    j.updatedAt = DateTime.now();
    notifyListeners();
  }

  void updateField(String jobId, String recordId, String key, String? value,
      {FieldStatus? status}) {
    final j = job(jobId);
    final r = _record(j, recordId);
    final f = r.fields[key]!;
    final col = j.profile.outputColumns.firstWhere((c) => c.key == key);
    final clean = (value == null || value.trim().isEmpty)
        ? null
        : (col.key == ExtractionProfile.textColumn.key ? value : value.trim());
    final old = f.value;
    f.value = clean;
    f.flags
      ..clear()
      ..addAll(FieldValidator.check(col.type, clean));
    f.status = status ??
        (clean == null
            ? (f.status == FieldStatus.unreadable ? FieldStatus.unreadable : FieldStatus.missing)
            : (f.flags.contains('Marked unclear') ? FieldStatus.uncertain : FieldStatus.ok));
    if (old != clean || status != null) {
      r.history.add(ReviewEvent(
          at: DateTime.now(), actor: actor, action: 'edit', detail: '$key: ${f.status.name}'));
      r.status = RecordStatus.edited;
    }
    _afterReview(j);
  }

  void markUnreadable(String jobId, String recordId, String key) =>
      updateField(jobId, recordId, key, null, status: FieldStatus.unreadable);

  void acceptRecord(String jobId, String recordId) =>
      _decide(jobId, recordId, RecordStatus.accepted, 'accept');

  void rejectRecord(String jobId, String recordId) =>
      _decide(jobId, recordId, RecordStatus.rejected, 'reject');

  void reopenRecord(String jobId, String recordId) =>
      _decide(jobId, recordId, RecordStatus.pending, 'reopen');

  void _decide(String jobId, String recordId, RecordStatus status, String action) {
    final j = job(jobId);
    final r = _record(j, recordId);
    r.status = status;
    r.reviewedAt = status == RecordStatus.pending ? null : DateTime.now();
    r.reviewedBy = status == RecordStatus.pending ? null : actor;
    r.history.add(ReviewEvent(at: DateTime.now(), actor: actor, action: action));
    _afterReview(j);
  }

  /// Adds a blank record the person noticed was missed.
  ExtractedRecord addRecord(String jobId) {
    final j = job(jobId);
    if (j.records.isEmpty && j.state != JobState.reviewInProgress) {
      throw StateError('Read or type the text first.');
    }
    final next = j.records.fold<int>(0, (m, r) => r.sourceRow > m ? r.sourceRow : m) + 1;
    final r = ExtractedRecord(
      id: _id('rec'),
      sourceRow: next,
      fields: {
        for (final c in j.profile.outputColumns)
          c.key: ExtractedField(key: c.key, status: FieldStatus.missing),
      },
      warnings: ['Added by hand during review'],
    );
    r.history.add(ReviewEvent(at: DateTime.now(), actor: actor, action: 'add'));
    j.records.add(r);
    _afterReview(j);
    return r;
  }

  void deleteJob(String jobId) {
    _jobs.removeWhere((j) => j.id == jobId);
    _stageALines.remove(jobId);
    notifyListeners();
  }

  // ----------------------------------------------------------- export

  String buildExport(String jobId, ExportFormat format) =>
      _exporter.build(job(jobId), format);

  /// Records that the person explicitly copied/saved a plaintext export.
  ExportEvent recordExport(String jobId, ExportFormat format, {required String destination}) {
    final j = job(jobId);
    if (!j.isFullyReviewed) {
      throw const ExportNotAllowed('Review every record first.');
    }
    final e = ExportEvent(
      id: _id('exp'),
      jobId: j.id,
      format: format,
      at: DateTime.now(),
      actor: actor,
      recordCount: j.acceptedCount,
      sensitivity: j.sensitivity,
      destination: destination,
    );
    _exportEvents.add(e);
    _move(j, JobState.exported, detail: format.extension);
    notifyListeners();
    return e;
  }

  // --------------------------------------------------------- profiles

  /// Adds a custom template. Returns validation problems (empty = saved).
  List<String> addProfile({
    required String label,
    required ExtractionMode mode,
    required List<ColumnSpec> columns,
    SensitivityLevel sensitivity = SensitivityLevel.confidential,
  }) {
    final p = ExtractionProfile(
      id: _id('profile'),
      label: label.trim(),
      mode: mode,
      columns: mode == ExtractionMode.plainText ? const [] : columns,
      sensitivity: sensitivity,
    );
    final errors = ProfileRepository.validate(p);
    if (_profiles.any((x) => x.label.toLowerCase() == p.label.toLowerCase())) {
      errors.add('A template with this name already exists.');
    }
    if (errors.isEmpty) {
      _profiles.add(p);
      notifyListeners();
    }
    return errors;
  }

  void deleteProfile(String profileId) {
    final p = profile(profileId);
    if (p.builtIn) throw StateError('Built-in templates cannot be deleted.');
    _profiles.removeWhere((x) => x.id == profileId);
    notifyListeners();
  }

  void setDefaultSensitivity(SensitivityLevel level) {
    defaultSensitivity = level;
    notifyListeners();
  }
}

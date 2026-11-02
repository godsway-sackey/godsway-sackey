import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openextract/core/extract_store.dart';
import 'package:openextract/core/job_state.dart';
import 'package:openextract/core/models.dart';
import 'package:openextract/features/ai/privacy_policy_engine.dart';
import 'package:openextract/features/export/export_service.dart';
import 'package:openextract/features/ocr/ocr_engine.dart';
import 'package:openextract/features/ocr/table_reconstructor.dart';
import 'package:openextract/features/profiles/profile_repository.dart';
import 'package:openextract/features/review/field_validator.dart';

List<ExtractionProfile> loadProfiles() => ProfileRepository.parseBundle(
    File('resources/profiles/default_profiles.json').readAsStringSync());

class FakeOcrEngine implements OcrEngine {
  FakeOcrEngine(this.lines, {this.fail = false});
  final List<OcrLine> lines;
  final bool fail;
  int calls = 0;
  @override
  String get id => 'fake-ocr';
  @override
  bool get isAvailable => true;
  @override
  String get unavailableReason => '';
  @override
  Future<OcrResult> recognize(OcrInput input) async {
    calls++;
    if (fail) throw const OcrException('Image too blurry to read.');
    return OcrResult(engineId: id, lines: lines);
  }
}

OcrLine box(String t, double left, double top) =>
    OcrLine(t, box: NormalizedBox(left, top, 0.15, 0.03));

void main() {
  late List<ExtractionProfile> profiles;
  late ExtractionProfile register;
  late ExtractionProfile notes;
  late ExtractionProfile receipt;

  setUp(() {
    profiles = loadProfiles();
    register = profiles.firstWhere((p) => p.id == 'general-register');
    notes = profiles.firstWhere((p) => p.id == 'free-text-note');
    receipt = profiles.firstWhere((p) => p.id == 'receipt-fields');
  });

  group('Profiles', () {
    test('bundled resource parses with ordered typed columns and no credentials', () {
      expect(profiles.map((p) => p.id), ['general-register', 'free-text-note', 'receipt-fields']);
      expect(register.columns.map((c) => c.key), ['entry_id', 'name', 'date', 'amount']);
      expect(register.columns[3].type, ColumnType.decimal);
      expect(notes.sensitivity, SensitivityLevel.medical);
      expect(notes.outputColumns.single.key, 'text');
      for (final p in profiles) {
        expect(ProfileRepository.validate(p), isEmpty);
      }
      final raw = File('resources/profiles/default_profiles.json').readAsStringSync().toLowerCase();
      expect(raw.contains('api_key') || raw.contains('apikey'), isFalse);
    });

    test('validation catches duplicate keys and missing columns', () {
      const bad = ExtractionProfile(id: 'x', label: 'Bad', mode: ExtractionMode.table, columns: [
        ColumnSpec(key: 'name', label: 'Name'),
        ColumnSpec(key: 'name', label: 'Name again'),
      ]);
      expect(ProfileRepository.validate(bad).join(), contains('share the export key'));
      const empty = ExtractionProfile(id: 'y', label: 'Empty', mode: ExtractionMode.table, columns: []);
      expect(ProfileRepository.validate(empty), contains('Add at least one column.'));
      expect(ProfileRepository.keyFromLabel('Visit date (DMY)'), 'visit_date_dmy');
      expect(ProfileRepository.keyFromLabel('2nd phone'), 'f_2nd_phone');
    });
  });

  group('Job state machine', () {
    test('allows the documented path and rejects skipping review', () {
      var s = JobState.created;
      for (final next in [
        JobState.captured,
        JobState.ocrProcessing,
        JobState.ocrReady,
        JobState.reviewInProgress,
        JobState.reviewed,
        JobState.exported,
      ]) {
        s = checkedTransition(s, next);
      }
      expect(s, JobState.exported);
      expect(canTransition(JobState.ocrReady, JobState.exported), isFalse);
      expect(canTransition(JobState.captured, JobState.reviewed), isFalse);
      expect(() => checkedTransition(JobState.cancelled, JobState.captured),
          throwsA(isA<InvalidJobTransition>()));
      expect(canTransition(JobState.reviewInProgress, JobState.cancelled), isTrue);
    });
  });

  group('Table reconstruction', () {
    const r = TableReconstructor();

    test('header mapping outputs exactly the chosen columns in template order', () {
      final res = r.fromText(
        'Amount (GHS) | Phone | Name | Entry ID | Date\n'
        '15.50 | 024 111 2222 | Ama Mensah | 001 | 12/10/2026\n'
        '20.00 | 020 333 4444 | Kofi Boateng | 002 | ?',
        register,
      );
      expect(res.rows, hasLength(2));
      expect(res.rows.first.cells.keys, ['entry_id', 'name', 'date', 'amount']);
      expect(res.rows.first.cells['name'], 'Ama Mensah');
      expect(res.rows.first.cells['amount'], '15.50');
      expect(res.notes.join(), contains('Phone'));
      expect(res.rows.expand((x) => x.cells.values).join(), isNot(contains('024 111')));
    });

    test('without header, extra cells become warnings and missing cells null', () {
      final res = r.fromText('001 | Ama | 12/10/2026 | 15.50 | extra note\n002 | Kofi', register);
      expect(res.rows[0].warnings.single, contains('extra note'));
      expect(res.rows[1].cells['date'], isNull);
      expect(res.rows[1].cells['amount'], isNull);
      expect(res.notes.single, contains('No header'));
    });

    test('geometry groups OCR lines into rows by position', () {
      final res = r.reconstruct([
        box('Name', 0.3, 0.10), box('Entry ID', 0.05, 0.10), box('Amount', 0.8, 0.10),
        box('Date', 0.6, 0.10),
        box('Ama Mensah', 0.3, 0.20), box('001', 0.05, 0.205), box('15.50', 0.8, 0.198),
        box('12/10/2026', 0.6, 0.20),
      ], register);
      expect(res.rows, hasLength(1));
      expect(res.rows.single.cells, {
        'entry_id': '001', 'name': 'Ama Mensah', 'date': '12/10/2026', 'amount': '15.50',
      });
    });

    test('key/value form matches aliases and never guesses unmatched text', () {
      final res = r.fromText('Seller: Makola Stores\nGrand total: 54.00\nThank you!', receipt);
      final row = res.rows.single;
      expect(row.cells['vendor'], 'Makola Stores');
      expect(row.cells['total'], '54.00');
      expect(row.cells['receipt_date'], isNull);
      expect(row.warnings.single, contains('Thank you!'));
    });

    test('plain text keeps paragraphs and inner line breaks', () {
      final res = r.fromText('Line one\nLine two\n\nSecond paragraph [?]', notes);
      expect(res.rows.map((x) => x.cells['text']), ['Line one\nLine two', 'Second paragraph [?]']);
    });
  });

  group('Field validation', () {
    test('flags but never rewrites', () {
      expect(FieldValidator.check(ColumnType.decimal, '1,200.50'), isEmpty);
      expect(FieldValidator.check(ColumnType.decimal, 'l5.5O'), ['Not a number']);
      expect(FieldValidator.check(ColumnType.date, '31/02/2026'), ['Date not recognised']);
      expect(FieldValidator.check(ColumnType.date, '2026-10-12'), isEmpty);
      expect(FieldValidator.check(ColumnType.text, 'Amoxi[?]'), ['Marked unclear']);
    });
  });

  group('Store workflow (offline)', () {
    late ExtractStore store;
    setUp(() => store = ExtractStore(
        profiles: profiles, initialAdminPin: '123456', initiallyUnlocked: true));

    test('scenario 1: manual register -> correct row -> exact CSV/JSON', () {
      final job = store.createJob(sourceLabel: 'Typed text', profileId: register.id);
      expect(job.state, JobState.captured);
      store.applyTranscription(job.id,
          'Entry ID | Name | Date | Amount (GHS) | Phone\n001 | Ama Mensah | 12/10/2026 | l5.50 | 0241112222\n002 | Kofi | ? | 20.00 | 0203334444');
      expect(job.state, JobState.reviewInProgress);
      expect(job.records, hasLength(2));
      final r1 = job.records[0];
      final r2 = job.records[1];
      expect(r1.fields['amount']!.flags, ['Not a number']);
      expect(r2.fields['date']!.status, FieldStatus.unreadable);
      expect(r2.fields['date']!.value, isNull);

      expect(() => store.buildExport(job.id, ExportFormat.csv), throwsA(isA<ExportNotAllowed>()));

      store.updateField(job.id, r1.id, 'amount', '15.50');
      expect(r1.fields['amount']!.rawValue, 'l5.50', reason: 'raw OCR is preserved');
      expect(r1.status, RecordStatus.edited);
      store.acceptRecord(job.id, r1.id);
      store.acceptRecord(job.id, r2.id);
      expect(job.state, JobState.reviewed);

      final csv = store.buildExport(job.id, ExportFormat.csv);
      expect(csv, 'Entry ID,Name,Date,Amount (GHS)\r\n001,Ama Mensah,12/10/2026,15.50\r\n002,Kofi,,20.00\r\n');

      final json = jsonDecode(store.buildExport(job.id, ExportFormat.json)) as Map<String, dynamic>;
      expect(json['schema_version'], '1.0');
      expect((json['columns'] as List).map((c) => c['key']), ['entry_id', 'name', 'date', 'amount']);
      final recs = json['records'] as List;
      expect(recs[1]['fields']['date'], isNull);
      expect(recs[1]['field_status']['date'], 'unreadable');
      expect(json['job']['ai_used'], isFalse);
      expect(json['job']['ocr_engine'], 'manual-transcription');

      final event = store.recordExport(job.id, ExportFormat.csv, destination: 'Clipboard');
      expect(job.state, JobState.exported);
      expect(event.recordCount, 2);
      expect(store.exportEvents.single.destination, 'Clipboard');
      expect(r1.history.map((h) => h.action), ['edit', 'accept']);
    });

    test('scenario 2: notes keep unclear phrases and export reviewed TXT only', () {
      final job = store.createJob(sourceLabel: 'Typed text', profileId: notes.id);
      expect(job.sensitivity, SensitivityLevel.medical);
      store.applyTranscription(job.id, 'Pt seen today.\nTake Amoxi[?] 2x daily\n\nDraft line to drop');
      final p1 = job.records[0];
      expect(p1.fields['text']!.status, FieldStatus.uncertain);
      store.acceptRecord(job.id, p1.id);
      store.rejectRecord(job.id, job.records[1].id);
      expect(store.buildExport(job.id, ExportFormat.txt), 'Pt seen today.\nTake Amoxi[?] 2x daily\n');
      expect(() => store.buildExport(job.id, ExportFormat.csv), throwsA(isA<ExportNotAllowed>()));
    });

    test('rejecting everything is not exportable; reopening sends job back to review', () {
      final job = store.createJob(sourceLabel: 'Typed text', profileId: register.id);
      store.applyTranscription(job.id, '001 | Ama | 12/10/2026 | 1.00');
      store.rejectRecord(job.id, job.records.single.id);
      expect(job.isFullyReviewed, isFalse);
      store.acceptRecord(job.id, job.records.single.id);
      expect(job.state, JobState.reviewed);
      store.reopenRecord(job.id, job.records.single.id);
      expect(job.state, JobState.reviewInProgress);
    });

    test('re-running Stage A or switching template never duplicates records', () {
      final job = store.createJob(sourceLabel: 'Typed text', profileId: register.id);
      store.applyTranscription(job.id, '001 | A | 1/1/2026 | 1\n002 | B | 2/1/2026 | 2');
      store.applyTranscription(job.id, '001 | A | 1/1/2026 | 1\n002 | B | 2/1/2026 | 2');
      expect(job.records, hasLength(2));
      store.setProfile(job.id, notes.id);
      expect(job.records, hasLength(1));
      expect(job.sensitivity, SensitivityLevel.medical, reason: 'strictest sensitivity wins');
    });

    test('OCR unavailable is honest and leaves the job usable', () async {
      final job = store.createJob(
          sourceLabel: 'Photo', imageBytes: Uint8List.fromList([1, 2, 3]), profileId: register.id);
      final msg = await store.runOcr(job.id);
      expect(msg, contains('Enter document text directly'));
      expect(job.state, JobState.captured);
    });

    test('OCR engine success and failure follow the state machine', () async {
      final ok = ExtractStore(
        profiles: profiles,
        ocrEngine: FakeOcrEngine([box('001', 0.05, 0.2), box('Ama', 0.3, 0.2)]),
        initialAdminPin: '123456',
        initiallyUnlocked: true,
      );
      final job = ok.createJob(
          sourceLabel: 'Photo', imageBytes: Uint8List.fromList([1]), profileId: register.id);
      ok.rotateImage(job.id);
      expect(job.state, JobState.enhanced);
      expect(job.document.quarterTurns, 1);
      expect(job.document.originalBytes, [1], reason: 'original evidence untouched');
      expect(await ok.runOcr(job.id), isNull);
      expect(job.ocrEngineId, 'fake-ocr');
      expect(job.records.single.fields['name']!.value, 'Ama');

      final bad = ExtractStore(
        profiles: profiles,
        ocrEngine: FakeOcrEngine(const [], fail: true),
        initialAdminPin: '123456',
        initiallyUnlocked: true,
      );
      final j2 = bad.createJob(sourceLabel: 'Photo', imageBytes: Uint8List.fromList([1]));
      expect(await bad.runOcr(j2.id), contains('blurry'));
      expect(j2.state, JobState.error);
      bad.applyTranscription(j2.id, '001 | A | 1/1/2026 | 1');
      expect(j2.state, JobState.reviewInProgress, reason: 'manual fallback recovers from OCR error');
    });

    test('custom templates validate names and keys', () {
      final errs = store.addProfile(label: 'Clinic visits', mode: ExtractionMode.table, columns: const [
        ColumnSpec(key: 'patient_id', label: 'Patient ID'),
        ColumnSpec(key: 'visit_date', label: 'Visit date', type: ColumnType.date),
      ]);
      expect(errs, isEmpty);
      expect(store.addProfile(label: 'clinic visits', mode: ExtractionMode.plainText, columns: const []),
          contains('A template with this name already exists.'));
      expect(() => store.deleteProfile(register.id), throwsStateError);
    });
  });

  group('CSV safety (scenario 7)', () {
    test('formula injection, quotes, line breaks and accents', () {
      expect(ExportService.csvCell('=HYPERLINK("http://x","y")', ColumnType.text),
          '"\'=HYPERLINK(""http://x"",""y"")"');
      expect(ExportService.csvCell('+233 24', ColumnType.text), "'+233 24");
      expect(ExportService.csvCell('@SUM(A1)', ColumnType.text), "'@SUM(A1)");
      expect(ExportService.csvCell('\tcmd', ColumnType.text), "'\tcmd");
      expect(ExportService.csvCell('-5.00', ColumnType.decimal), '-5.00');
      expect(ExportService.csvCell('-5.00', ColumnType.text), "'-5.00");
      expect(ExportService.csvCell('-1+1', ColumnType.decimal), "'-1+1");
      expect(ExportService.csvCell('Line 1\nLine 2', ColumnType.text), '"Line 1\nLine 2"');
      expect(ExportService.csvCell('Kwabena Agyeman-Dúró, Jr', ColumnType.text),
          '"Kwabena Agyeman-Dúró, Jr"');
    });
  });

  group('AI privacy gate (scenario 3)', () {
    const engine = PrivacyPolicyEngine();
    const free = AiProviderInfo(label: 'Gemini free tier', tier: ProviderDataTier.freeContentMayBeUsed);
    const paid = AiProviderInfo(label: 'Contracted', tier: ProviderDataTier.contracted);
    AiTransmissionConsent consent(String job) => AiTransmissionConsent(
        jobId: job, at: DateTime(2026), providerLabel: 'x', sendsImage: false, disclosureVersion: '1');

    test('default context is blocked (AI off, no provider, no consent)', () {
      final d = engine.evaluate(const AiRequestContext(jobId: 'j', sensitivity: SensitivityLevel.standard));
      expect(d.allowed, isFalse);
      expect(d.reasons, containsAll([AiBlockReason.aiDisabled, AiBlockReason.noProvider, AiBlockReason.consentMissing]));
      expect(d.userMessage, contains('local'));
    });

    test('medical + free tier is blocked even with consent', () {
      final d = engine.evaluate(AiRequestContext(
          jobId: 'j', sensitivity: SensitivityLevel.medical, aiEnabled: true, provider: free,
          online: true, consent: consent('j'), organisationApprovedSensitive: true));
      expect(d.reasons, [AiBlockReason.freeTierSensitive]);
    });

    test('consent is per job; everything satisfied is allowed', () {
      final wrongJob = engine.evaluate(AiRequestContext(
          jobId: 'j', sensitivity: SensitivityLevel.standard, aiEnabled: true, provider: free,
          online: true, consent: consent('other')));
      expect(wrongJob.reasons, [AiBlockReason.consentMissing]);
      final ok = engine.evaluate(AiRequestContext(
          jobId: 'j', sensitivity: SensitivityLevel.medical, aiEnabled: true, provider: paid,
          online: true, consent: consent('j'), organisationApprovedSensitive: true));
      expect(ok.allowed, isTrue);
    });

    test('store never enables AI in this build', () {
      final store = ExtractStore(profiles: profiles, initialAdminPin: '123456', initiallyUnlocked: true);
      final job = store.createJob(sourceLabel: 'Typed text');
      expect(store.aiDecisionFor(job).allowed, isFalse);
    });
  });

  test('no hard-coded provider keys in lib/', () {
    final pattern = RegExp(r'AIza[0-9A-Za-z_\-]{20,}|sk-[A-Za-z0-9]{20,}');
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      expect(pattern.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}


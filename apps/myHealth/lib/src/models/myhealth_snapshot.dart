import 'diary_entry.dart';
import 'health_record.dart';

/// Severity of a locally derived care advisory.
enum MyHealthAlertLevel { info, attention }

/// A locally derived, non-diagnostic advisory shown on the home dashboard.
///
/// Advisories are produced only from data already on this device (patient
/// check-ins and received records) and never state a diagnosis or prescribe
/// treatment. They prompt the patient to seek professional review.
class MyHealthAlert {
  final String title;
  final String detail;
  final MyHealthAlertLevel level;

  const MyHealthAlert({
    required this.title,
    required this.detail,
    this.level = MyHealthAlertLevel.info,
  });

  bool get needsAttention => level == MyHealthAlertLevel.attention;
}

/// Derived home-dashboard view of the local vault.
///
/// The wellness indicator is a transparent local heuristic over the patient's
/// own check-ins. It is explicitly **not** a clinical risk score, diagnosis or
/// prediction, and it is never transmitted.
class MyHealthSnapshot {
  final int? wellnessScore;
  final String wellnessLabel;
  final int? latestSystolic;
  final int? latestDiastolic;
  final int? latestHeartRate;
  final double? latestBloodGlucose;
  final DateTime? latestVitalsAt;
  final int recordCount;
  final int diaryCount;
  final List<MyHealthAlert> alerts;

  const MyHealthSnapshot({
    this.wellnessScore,
    this.wellnessLabel = 'No check-ins yet',
    this.latestSystolic,
    this.latestDiastolic,
    this.latestHeartRate,
    this.latestBloodGlucose,
    this.latestVitalsAt,
    this.recordCount = 0,
    this.diaryCount = 0,
    this.alerts = const [],
  });

  bool get hasVitals => latestSystolic != null && latestDiastolic != null;

  String get vitalsLabel =>
      hasVitals ? '$latestSystolic/$latestDiastolic' : '--/--';

  /// Most recent patient-recorded measurement seen by the dashboard.
  DateTime? get lastUpdated => latestVitalsAt;

  int get attentionCount => alerts.where((a) => a.needsAttention).length;

  /// Builds the snapshot from local records and diary entries.
  factory MyHealthSnapshot.derive({
    required List<HealthRecord> records,
    required List<DiaryEntry> diaryEntries,
  }) {
    final vitals = diaryEntries
        .where((entry) => entry.systolicBp != null || entry.heartRate != null)
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final latest = vitals.isEmpty ? null : vitals.first;

    final alerts = <MyHealthAlert>[];

    if (latest?.systolicBp != null && latest?.diastolicBp != null) {
      final systolic = latest!.systolicBp!;
      final diastolic = latest.diastolicBp!;
      if (systolic >= 140 || diastolic >= 90) {
        alerts.add(
          MyHealthAlert(
            title: 'Blood pressure reading above the usual range',
            detail:
                'Your latest check-in recorded $systolic/$diastolic mmHg. Re-measure while resting, and ask a clinic to review it if it stays high.',
            level: MyHealthAlertLevel.attention,
          ),
        );
      }
    }

    if (latest?.bloodGlucose != null && latest!.bloodGlucose! >= 7.8) {
      alerts.add(
        MyHealthAlert(
          title: 'Blood glucose reading above the usual range',
          detail:
              'Your latest check-in recorded ${latest.bloodGlucose} mmol/L. Ask a clinic or pharmacy to review it before changing anything.',
          level: MyHealthAlertLevel.attention,
        ),
      );
    }

    if (records.isEmpty && diaryEntries.isEmpty) {
      alerts.add(
        const MyHealthAlert(
          title: 'No health data on this device yet',
          detail:
              'Claim a screening pass, receive a released clinic summary, or add a diary check-in to build your personal timeline.',
        ),
      );
    }

    return MyHealthSnapshot(
      wellnessScore: _score(diaryEntries),
      wellnessLabel: _label(diaryEntries),
      latestSystolic: latest?.systolicBp,
      latestDiastolic: latest?.diastolicBp,
      latestHeartRate: latest?.heartRate,
      latestBloodGlucose: latest?.bloodGlucose,
      latestVitalsAt: latest?.timestamp,
      recordCount: records.length,
      diaryCount: diaryEntries.length,
      alerts: alerts,
    );
  }

  static int? _score(List<DiaryEntry> entries) {
    if (entries.isEmpty) return null;
    var score = 70;
    var signals = 0;

    for (final entry in entries.take(10)) {
      final systolic = entry.systolicBp;
      final diastolic = entry.diastolicBp;
      if (systolic != null && diastolic != null) {
        signals++;
        if (systolic >= 140 || diastolic >= 90) {
          score -= 8;
        } else if (systolic >= 130 || diastolic >= 85) {
          score -= 3;
        } else {
          score += 6;
        }
      }

      final glucose = entry.bloodGlucose;
      if (glucose != null) {
        signals++;
        if (glucose >= 7.8) {
          score -= 6;
        } else if (glucose >= 5.6) {
          score -= 2;
        } else {
          score += 4;
        }
      }

      final sleep = entry.sleepHours;
      if (sleep != null) {
        signals++;
        score += sleep >= 7 ? 4 : -3;
      }

      final activity = entry.activityMinutes;
      if (activity != null) {
        signals++;
        score += activity >= 30 ? 4 : -1;
      }

      switch (entry.mood.toLowerCase()) {
        case 'great':
          score += 3;
        case 'good':
        case 'calm':
          score += 2;
        case 'low':
        case 'anxious':
        case 'fatigued':
          score -= 3;
      }
    }

    if (signals == 0) return null;
    return score.clamp(0, 100);
  }

  static String _label(List<DiaryEntry> entries) {
    final score = _score(entries);
    if (score == null) return 'No check-ins yet';
    if (score >= 85) return 'Strong standing';
    if (score >= 70) return 'Good standing';
    if (score >= 55) return 'Keep monitoring';
    return 'Needs attention';
  }
}

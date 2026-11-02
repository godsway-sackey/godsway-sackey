import 'dart:convert';
import 'package:gs_mpi/gs_mpi.dart';

/// Patient-generated health data (PGHD) entered in the personal health diary.
class DiaryEntry {
  final EntityId id;
  final DateTime timestamp;
  final String
  category; // 'vitals', 'mental_wellbeing', 'symptoms', 'activity_sleep', 'general'
  final String
  mood; // e.g. 'Great', 'Good', 'Neutral', 'Fatigued', 'Low', 'Anxious'
  final int? systolicBp;
  final int? diastolicBp;
  final int? heartRate;
  final double? bloodGlucose;
  final double? temperature;
  final double? sleepHours;
  final int? activityMinutes;
  final String notes;
  final String? dssResponse;
  final Map<String, dynamic> extraDetails;
  final bool isPatientEntered;

  const DiaryEntry({
    required this.id,
    required this.timestamp,
    this.category = 'general',
    required this.mood,
    this.systolicBp,
    this.diastolicBp,
    this.heartRate,
    this.bloodGlucose,
    this.temperature,
    this.sleepHours,
    this.activityMinutes,
    required this.notes,
    this.dssResponse,
    this.extraDetails = const {},
    this.isPatientEntered = true,
  });

  String get categoryLabel => switch (category) {
    'vitals' => 'Vital Signs',
    'mental_wellbeing' => 'Mental Wellbeing',
    'symptoms' => 'Symptoms & Notes',
    'activity_sleep' => 'Activity & Sleep',
    'body_measurements' => 'Body Measurements',
    _ => 'General Wellness',
  };

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'timestamp': timestamp.toUtc().toIso8601String(),
    'category': category,
    'mood': mood,
    if (systolicBp != null) 'systolicBp': systolicBp,
    if (diastolicBp != null) 'diastolicBp': diastolicBp,
    if (heartRate != null) 'heartRate': heartRate,
    if (bloodGlucose != null) 'bloodGlucose': bloodGlucose,
    if (temperature != null) 'temperature': temperature,
    if (sleepHours != null) 'sleepHours': sleepHours,
    if (activityMinutes != null) 'activityMinutes': activityMinutes,
    'notes': notes,
    if (dssResponse != null && dssResponse!.isNotEmpty)
      'dssResponse': dssResponse,
    if (extraDetails.isNotEmpty) 'extraDetails': extraDetails,
    'isPatientEntered': isPatientEntered,
  };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    return DiaryEntry(
      id: EntityId(json['id'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
      category: json['category'] as String? ?? 'general',
      mood: json['mood'] as String? ?? 'Neutral',
      systolicBp: json['systolicBp'] as int?,
      diastolicBp: json['diastolicBp'] as int?,
      heartRate: json['heartRate'] as int?,
      bloodGlucose: (json['bloodGlucose'] as num?)?.toDouble(),
      temperature: (json['temperature'] as num?)?.toDouble(),
      sleepHours: (json['sleepHours'] as num?)?.toDouble(),
      activityMinutes: json['activityMinutes'] as int?,
      notes: json['notes'] as String? ?? '',
      dssResponse: json['dssResponse'] as String?,
      extraDetails: json['extraDetails'] != null
          ? Map<String, dynamic>.from(
              json['extraDetails'] is String
                  ? jsonDecode(json['extraDetails'] as String) as Map
                  : json['extraDetails'] as Map,
            )
          : const {},
      isPatientEntered: json['isPatientEntered'] as bool? ?? true,
    );
  }
}

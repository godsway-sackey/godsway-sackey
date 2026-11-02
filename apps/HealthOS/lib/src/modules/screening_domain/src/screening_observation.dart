/// Clinical measurement or observation recorded during a screening event.
class ScreeningObservation {
  final String code; // Standard code (e.g. LOINC)
  final String display;
  final num value;
  final String unit;
  final String source; // 'manual', 'device', 'imported'
  final bool isElevatedOrAbnormal;
  final DateTime timestamp;

  const ScreeningObservation({
    required this.code,
    required this.display,
    required this.value,
    required this.unit,
    this.source = 'manual',
    this.isElevatedOrAbnormal = false,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'code': code,
        'display': display,
        'value': value,
        'unit': unit,
        'source': source,
        'isElevatedOrAbnormal': isElevatedOrAbnormal,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };

  factory ScreeningObservation.fromJson(Map<String, dynamic> json) {
    return ScreeningObservation(
      code: json['code'] as String,
      display: json['display'] as String,
      value: json['value'] as num,
      unit: json['unit'] as String,
      source: json['source'] as String? ?? 'manual',
      isElevatedOrAbnormal: json['isElevatedOrAbnormal'] as bool? ?? false,
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
    );
  }
}

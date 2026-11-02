import 'package:health_centre_app/gs_domain_common.dart';

/// Configuration definition for an approved clinical screening programme.
class ScreeningProgramme {
  final EntityId id;
  final String name;
  final String version;
  final String targetPopulation;
  final String? description;

  const ScreeningProgramme({
    required this.id,
    required this.name,
    required this.version,
    required this.targetPopulation,
    this.description,
  });

  Map<String, dynamic> toJson() => {
        'id': id.value,
        'name': name,
        'version': version,
        'targetPopulation': targetPopulation,
        if (description != null) 'description': description,
      };

  factory ScreeningProgramme.fromJson(Map<String, dynamic> json) {
    return ScreeningProgramme(
      id: EntityId(json['id'] as String),
      name: json['name'] as String,
      version: json['version'] as String,
      targetPopulation: json['targetPopulation'] as String,
      description: json['description'] as String?,
    );
  }
}

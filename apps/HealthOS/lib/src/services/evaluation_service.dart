import 'package:health_centre_app/gs_healthos_core.dart';
import 'persistent_evaluation_repository.dart';

/// Dependency injection boundary. Replace only the repository implementation
/// when Terra's local encrypted store + HealthOS cloud API become available.
class EvaluationService {
  EvaluationService._(this.repository);
  factory EvaluationService() {
    try {
      return EvaluationService._(PersistentEvaluationRepository());
    } on StateError {
      // Widget tests do not register a SharedPreferences platform. This keeps
      // UI tests deterministic; deployed synthetic builds use persistence.
      return EvaluationService._(MemoryHealthRepository());
    }
  }

  final HealthRepository repository;
}

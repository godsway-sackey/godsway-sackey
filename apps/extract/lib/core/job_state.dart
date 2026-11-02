/// Job lifecycle from APP_SPEC §3.2.
enum JobState {
  created('New'),
  captured('Captured'),
  enhanced('Image adjusted'),
  ocrProcessing('Reading text'),
  ocrReady('Text ready'),
  aiProcessing('AI working'),
  aiReady('AI suggestion ready'),
  aiFailed('AI failed'),
  reviewInProgress('In review'),
  reviewed('Reviewed'),
  exported('Exported'),
  cancelled('Cancelled'),
  error('Error');

  const JobState(this.label);
  final String label;
}

class InvalidJobTransition implements Exception {
  InvalidJobTransition(this.from, this.to);
  final JobState from;
  final JobState to;

  @override
  String toString() => 'Cannot move job from ${from.name} to ${to.name}';
}

/// Allowed transitions. Anything not listed is rejected.
const Map<JobState, Set<JobState>> _allowed = {
  JobState.created: {JobState.captured},
  JobState.captured: {
    JobState.enhanced,
    JobState.ocrProcessing,
    JobState.ocrReady, // manual transcription skips the OCR engine
  },
  JobState.enhanced: {
    JobState.enhanced,
    JobState.ocrProcessing,
    JobState.ocrReady,
  },
  JobState.ocrProcessing: {JobState.ocrReady, JobState.error},
  JobState.ocrReady: {
    JobState.reviewInProgress,
    JobState.aiProcessing,
    JobState.ocrReady,
    JobState.ocrProcessing,
  },
  JobState.aiProcessing: {JobState.aiReady, JobState.aiFailed},
  JobState.aiReady: {JobState.reviewInProgress},
  JobState.aiFailed: {JobState.reviewInProgress, JobState.ocrReady},
  JobState.reviewInProgress: {
    JobState.reviewed,
    JobState.ocrReady, // redo Stage A (replaces records, never duplicates)
    JobState.ocrProcessing,
  },
  JobState.reviewed: {
    JobState.reviewInProgress,
    JobState.exported,
    JobState.ocrReady,
    JobState.ocrProcessing,
  },
  JobState.exported: {
    JobState.exported,
    JobState.reviewInProgress,
    JobState.ocrReady,
    JobState.ocrProcessing,
  },
  JobState.error: {JobState.captured, JobState.ocrProcessing, JobState.ocrReady},
  JobState.cancelled: {},
};

bool canTransition(JobState from, JobState to) {
  if (to == JobState.cancelled) return from != JobState.cancelled;
  return _allowed[from]?.contains(to) ?? false;
}

JobState checkedTransition(JobState from, JobState to) {
  if (!canTransition(from, to)) throw InvalidJobTransition(from, to);
  return to;
}


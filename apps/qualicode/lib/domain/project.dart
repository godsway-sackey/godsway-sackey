enum StudyType { idi, fgd, mixed }

enum MethodApproach { codebookThematic, reflexiveThematic, framework, other }

class ResearchProject {
  const ResearchProject({
    required this.id,
    required this.title,
    required this.studyType,
    required this.method,
  });

  final String id;
  final String title;
  final StudyType studyType;
  final MethodApproach method;
}

String? validateProjectTitle(String? value) {
  if ((value ?? '').trim().isEmpty) return 'Enter a project title.';
  return null;
}

String studyTypeLabel(StudyType value) => switch (value) {
  StudyType.idi => 'Individual interviews (IDI)',
  StudyType.fgd => 'Focus group discussions (FGD)',
  StudyType.mixed => 'Mixed sources',
};

String methodLabel(MethodApproach value) => switch (value) {
  MethodApproach.codebookThematic => 'Codebook thematic analysis',
  MethodApproach.reflexiveThematic => 'Reflexive thematic analysis',
  MethodApproach.framework => 'Framework analysis',
  MethodApproach.other => 'Other / custom approach',
};

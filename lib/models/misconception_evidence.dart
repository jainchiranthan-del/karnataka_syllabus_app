enum EvidenceLevel { low, medium, high }

class MisconceptionEvidence {
  final String conceptId;
  final String? misconceptionTag;
  final List<String> questionIds;
  final int occurrenceCount;
  final int recentOccurrenceCount;
  final DateTime firstDetected;
  final DateTime lastDetected;
  final EvidenceLevel evidenceLevel;
  final String concept;
  final String title;
  final String explanation;
  final String recommendedAction;

  const MisconceptionEvidence({
    required this.conceptId,
    required this.misconceptionTag,
    required this.questionIds,
    required this.occurrenceCount,
    required this.recentOccurrenceCount,
    required this.firstDetected,
    required this.lastDetected,
    required this.evidenceLevel,
    required this.concept,
    required this.title,
    required this.explanation,
    required this.recommendedAction,
  });
}

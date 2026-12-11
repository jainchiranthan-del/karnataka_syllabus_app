enum MasteryState { notStarted, needsPractice, developing, strong }

class ConceptMastery {
  final String conceptId;
  final MasteryState state;
  final double masteryScore;
  final double confidence;
  final int attempts;
  final int correctAttempts;
  final DateTime? lastAttemptAt;

  const ConceptMastery({
    required this.conceptId,
    required this.state,
    required this.masteryScore,
    required this.confidence,
    required this.attempts,
    required this.correctAttempts,
    required this.lastAttemptAt,
  });

  String get stateLabel {
    switch (state) {
      case MasteryState.notStarted:
        return 'Not Started';
      case MasteryState.needsPractice:
        return 'Needs Practice';
      case MasteryState.developing:
        return 'Developing';
      case MasteryState.strong:
        return 'Strong';
    }
  }
}

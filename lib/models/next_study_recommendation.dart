import 'concept_mastery.dart';

class NextStudyReason {
  final String type;
  final String title;
  final String detail;
  final double contribution;

  const NextStudyReason({
    required this.type,
    required this.title,
    required this.detail,
    required this.contribution,
  });
}

class NextStudyRecommendation {
  final String conceptId;
  final String displayName;
  final double score;
  final MasteryState masteryState;
  final double? masteryValue;
  final List<NextStudyReason> reasons;
  final String evidence;
  final String recommendedAction;
  final int priority;
  final bool isFallback;
  final String? grade;
  final String? subject;
  final String? chapter;

  const NextStudyRecommendation({
    required this.conceptId,
    required this.displayName,
    required this.score,
    required this.masteryState,
    required this.masteryValue,
    required this.reasons,
    required this.evidence,
    required this.recommendedAction,
    required this.priority,
    this.isFallback = false,
    this.grade,
    this.subject,
    this.chapter,
  });

  String get masteryLabel {
    switch (masteryState) {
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

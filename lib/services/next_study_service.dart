import '../data/question_concept_mapping.dart';
import '../models/concept_mastery.dart';
import '../models/learning_dna_profile.dart';
import '../models/misconception_evidence.dart';
import '../models/next_study_recommendation.dart';
import '../models/performance_attempt.dart';
import 'learning_dna_service.dart';
import 'misconception_service.dart';
import 'performance_repository.dart';

class NextStudyService {
  static const recentWindowDays = 30;
  static const recentMistakeCap = 3;
  static const weaknessWeight = 0.40;
  static const recentMistakeWeight = 0.25;
  static const misconceptionWeight = 0.20;
  static const recencyWeight = 0.10;
  static const practiceNeedWeight = 0.05;

  final PerformanceRepository? repository;
  final LearningDnaService? learningDnaService;
  final MisconceptionService? misconceptionService;

  NextStudyService({
    this.repository,
    this.learningDnaService,
    this.misconceptionService,
  });

  Future<NextStudyRecommendation> loadRecommendation() async {
    final source = repository ?? PerformanceRepository();
    final attempts = await source.loadAttempts();
    final profile =
        await (learningDnaService ?? LearningDnaService(repository: source))
            .loadProfile();
    final evidence =
        await (misconceptionService ?? MisconceptionService(repository: source))
            .loadEvidence();
    return recommend(
      profile: profile,
      attempts: attempts,
      misconceptionEvidence: evidence,
    );
  }

  NextStudyRecommendation recommend({
    required LearningDnaProfile profile,
    required List<PerformanceAttempt> attempts,
    required List<MisconceptionEvidence> misconceptionEvidence,
  }) {
    if (attempts.isEmpty) return _fallback();

    final candidates = <NextStudyRecommendation>[];
    for (final concept in questionConcepts.values) {
      final mastery = profile.masteryByConcept[concept.conceptId];
      if (mastery == null) continue;
      final conceptAttempts = attempts
          .where((attempt) => attempt.conceptId == concept.conceptId)
          .toList();
      final evidence = misconceptionEvidence
          .where((item) => item.conceptId == concept.conceptId)
          .toList();
      final recentIncorrect = conceptAttempts.where((attempt) {
        final age = DateTime.now().difference(attempt.timestamp).inDays;
        return !attempt.isCorrect && age >= 0 && age <= recentWindowDays;
      }).length;
      final daysSincePractice = _daysSincePractice(conceptAttempts);

      final weakness = _weakness(mastery.state, mastery.masteryScore);
      final mistakeFactor = _normalized(recentIncorrect, recentMistakeCap);
      final misconceptionFactor = evidence.isEmpty
          ? 0.0
          : _normalized(
              evidence.fold<int>(
                0,
                (total, item) => total + item.recentOccurrenceCount,
              ),
              recentMistakeCap,
            );
      final recencyFactor = daysSincePractice == null
          ? 1.0
          : _normalized(daysSincePractice, recentWindowDays);
      final practiceNeed = 1 / (conceptAttempts.length + 1);
      final score =
          weakness * weaknessWeight +
          mistakeFactor * recentMistakeWeight +
          misconceptionFactor * misconceptionWeight +
          recencyFactor * recencyWeight +
          practiceNeed * practiceNeedWeight;

      final reasons = <NextStudyReason>[];
      if (mastery.state == MasteryState.needsPractice ||
          mastery.state == MasteryState.developing) {
        reasons.add(
          NextStudyReason(
            type: 'mastery',
            title: 'Mastery is ${mastery.stateLabel.toLowerCase()}',
            detail:
                'Current mastery evidence is ${(mastery.masteryScore * 100).round()}%.',
            contribution: weakness * weaknessWeight,
          ),
        );
      }
      if (recentIncorrect > 0) {
        reasons.add(
          NextStudyReason(
            type: 'recentMistakes',
            title: 'Recent mistakes',
            detail:
                '$recentIncorrect incorrect attempt${recentIncorrect == 1 ? '' : 's'} in the last $recentWindowDays days.',
            contribution: mistakeFactor * recentMistakeWeight,
          ),
        );
      }
      if (evidence.isNotEmpty) {
        reasons.add(
          NextStudyReason(
            type: 'misconception',
            title: 'Possible misconception detected',
            detail:
                '${evidence.first.occurrenceCount} repeated answer pattern${evidence.first.occurrenceCount == 1 ? '' : 's'} found.',
            contribution: misconceptionFactor * misconceptionWeight,
          ),
        );
      }
      if (daysSincePractice == null || daysSincePractice >= recentWindowDays) {
        reasons.add(
          NextStudyReason(
            type: 'recency',
            title: 'Not practised recently',
            detail: daysSincePractice == null
                ? 'This mapped concept has not been attempted yet.'
                : 'It has been $daysSincePractice days since the last attempt.',
            contribution: recencyFactor * recencyWeight,
          ),
        );
      }
      if (conceptAttempts.length <= 1) {
        reasons.add(
          NextStudyReason(
            type: 'practiceNeed',
            title: 'More practice is useful',
            detail: 'There is limited attempt evidence for this concept.',
            contribution: practiceNeed * practiceNeedWeight,
          ),
        );
      }

      candidates.add(
        NextStudyRecommendation(
          conceptId: concept.conceptId,
          displayName: concept.conceptName,
          score: score,
          masteryState: mastery.state,
          masteryValue: mastery.masteryScore,
          reasons: reasons,
          evidence:
              '${mastery.attempts} attempt${mastery.attempts == 1 ? '' : 's'} recorded for this concept.',
          recommendedAction:
              'Review the concept and attempt targeted practice.',
          priority: _priority(score),
          grade: concept.grade,
          subject: concept.subject,
          chapter: concept.chapter,
        ),
      );
    }

    if (candidates.isEmpty) return _fallback();
    candidates.sort((a, b) {
      final scoreOrder = b.score.compareTo(a.score);
      if (scoreOrder != 0) return scoreOrder;
      return a.conceptId.compareTo(b.conceptId);
    });
    return candidates.first;
  }

  double _weakness(MasteryState state, double mastery) {
    switch (state) {
      case MasteryState.needsPractice:
        return 1.0;
      case MasteryState.developing:
        return 0.70;
      case MasteryState.notStarted:
        return 0.40;
      case MasteryState.strong:
        return mastery < 0.9 ? 0.20 : 0.05;
    }
  }

  int? _daysSincePractice(List<PerformanceAttempt> attempts) {
    if (attempts.isEmpty) return null;
    final latest = attempts
        .map((attempt) => attempt.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final days = DateTime.now().difference(latest).inDays;
    return days < 0 ? 0 : days;
  }

  double _normalized(num value, num cap) =>
      (value / cap).clamp(0.0, 1.0).toDouble();

  int _priority(double score) {
    if (score >= 0.75) return 1;
    if (score >= 0.50) return 2;
    if (score >= 0.25) return 3;
    return 4;
  }

  NextStudyRecommendation _fallback() {
    return const NextStudyRecommendation(
      conceptId: '',
      displayName: 'Start with an unpracticed mapped concept',
      score: 0,
      masteryState: MasteryState.notStarted,
      masteryValue: null,
      reasons: [],
      evidence:
          'There is not enough activity for a personalized recommendation.',
      recommendedAction:
          'Choose a mapped concept and complete a practice question.',
      priority: 4,
      isFallback: true,
    );
  }
}

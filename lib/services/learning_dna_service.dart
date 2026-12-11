import '../data/question_concept_mapping.dart';
import '../models/concept_mastery.dart';
import '../models/learning_concept.dart';
import '../models/learning_dna_profile.dart';
import '../models/performance_attempt.dart';
import 'mastery_engine.dart';
import 'performance_repository.dart';

class LearningDnaService {
  final PerformanceRepository repository;
  final MasteryEngine masteryEngine;

  LearningDnaService({
    PerformanceRepository? repository,
    MasteryEngine? masteryEngine,
  }) : repository = repository ?? PerformanceRepository(),
       masteryEngine = masteryEngine ?? MasteryEngine();

  Future<LearningDnaProfile> loadProfile() async {
    final attempts = await repository.loadAttempts();
    final concepts = questionConcepts.values.toList();
    final grouped = <String, List<PerformanceAttempt>>{};
    for (final attempt in attempts) {
      grouped.putIfAbsent(attempt.conceptId, () => []).add(attempt);
    }
    final mastery = <String, ConceptMastery>{};
    for (final concept in concepts) {
      mastery[concept.conceptId] = masteryEngine.calculate(
        concept.conceptId,
        grouped[concept.conceptId] ?? [],
      );
    }
    final attempted = concepts
        .where((concept) => mastery[concept.conceptId]!.attempts > 0)
        .toList();
    final strongest = _best(attempted, mastery, ascending: false);
    final weakest = _best(
      attempted
          .where(
            (concept) =>
                mastery[concept.conceptId]!.state != MasteryState.strong,
          )
          .toList(),
      mastery,
      ascending: true,
    );
    final recommended =
        weakest ??
        concepts.firstWhere(
          (concept) =>
              mastery[concept.conceptId]!.state == MasteryState.notStarted,
          orElse: () => concepts.first,
        );
    return LearningDnaProfile(
      trackedQuestionCount: attempts.length,
      concepts: concepts,
      masteryByConcept: mastery,
      strongestConcept: strongest,
      weakestConcept: weakest,
      recommendedConcept: recommended,
      hasRecentImprovement: _hasRecentImprovement(attempts),
    );
  }

  LearningConcept? _best(
    List<LearningConcept> concepts,
    Map<String, ConceptMastery> mastery, {
    required bool ascending,
  }) {
    if (concepts.isEmpty) return null;
    final sorted = [...concepts]
      ..sort((a, b) {
        final comparison = mastery[a.conceptId]!.masteryScore.compareTo(
          mastery[b.conceptId]!.masteryScore,
        );
        return ascending ? comparison : -comparison;
      });
    return sorted.first;
  }

  bool _hasRecentImprovement(List<PerformanceAttempt> attempts) {
    if (attempts.length < 4) return false;
    final now = DateTime.now();
    final recent = attempts
        .where((item) => now.difference(item.timestamp).inDays <= 14)
        .toList();
    final previous = attempts.where((item) {
      final age = now.difference(item.timestamp).inDays;
      return age > 14 && age <= 28;
    }).toList();
    if (recent.length < 2 || previous.length < 2) return false;
    final recentAccuracy =
        recent.where((item) => item.isCorrect).length / recent.length;
    final previousAccuracy =
        previous.where((item) => item.isCorrect).length / previous.length;
    return recentAccuracy > previousAccuracy;
  }
}

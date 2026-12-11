import 'concept_mastery.dart';
import 'learning_concept.dart';

class LearningDnaProfile {
  final int trackedQuestionCount;
  final List<LearningConcept> concepts;
  final Map<String, ConceptMastery> masteryByConcept;
  final LearningConcept? strongestConcept;
  final LearningConcept? weakestConcept;
  final LearningConcept? recommendedConcept;
  final bool hasRecentImprovement;

  const LearningDnaProfile({
    required this.trackedQuestionCount,
    required this.concepts,
    required this.masteryByConcept,
    required this.strongestConcept,
    required this.weakestConcept,
    required this.recommendedConcept,
    required this.hasRecentImprovement,
  });
}

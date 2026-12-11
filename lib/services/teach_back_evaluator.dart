import '../data/question_concept_mapping.dart';
import '../models/learning_concept.dart';
import '../models/teach_back_attempt.dart';

class TeachBackEvaluator {
  TeachBackAttempt evaluate({
    required String attemptId,
    required String conceptId,
    required String response,
    DateTime? timestamp,
  }) {
    final concept = questionConcepts.values.cast<LearningConcept?>().firstWhere(
      (item) => item!.conceptId == conceptId,
      orElse: () => null,
    );
    final now = timestamp ?? DateTime.now();
    if (concept == null) {
      return TeachBackAttempt(
        attemptId: attemptId,
        conceptId: conceptId,
        studentResponse: response,
        evaluationState: TeachBackState.needsClarification,
        evidenceDetected: const [],
        timestamp: now,
        evaluatorConfidence: 0,
        feedback:
            'This reviewed concept is not available for offline evaluation.',
      );
    }

    final expected = _evidenceTokens(concept);
    final normalizedResponse = _normalize(response);
    final detected = expected
        .where((token) => normalizedResponse.contains(token))
        .toList();
    final state = response.trim().isEmpty || detected.isEmpty
        ? TeachBackState.needsClarification
        : detected.length == expected.length
        ? TeachBackState.goodUnderstanding
        : TeachBackState.partialUnderstanding;
    final confidence = expected.isEmpty
        ? 0.0
        : detected.length / expected.length;
    final feedback = detected.isEmpty
        ? 'Add the main idea from the concept name and explain it in your own words.'
        : detected.length == expected.length
        ? 'Your response includes the reviewed concept evidence: ${detected.join(', ')}.'
        : 'Your response includes: ${detected.join(', ')}. Add the remaining idea(s) from the concept name.';
    return TeachBackAttempt(
      attemptId: attemptId,
      conceptId: conceptId,
      studentResponse: response,
      evaluationState: state,
      evidenceDetected: detected,
      timestamp: now,
      evaluatorConfidence: confidence,
      feedback: feedback,
    );
  }

  List<String> _evidenceTokens(LearningConcept concept) {
    final ignored = {'and', 'of', 'the', 'in', 'a'};
    return _normalize(concept.conceptName)
        .split(' ')
        .where((token) => token.length > 2 && !ignored.contains(token))
        .toSet()
        .toList();
  }

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

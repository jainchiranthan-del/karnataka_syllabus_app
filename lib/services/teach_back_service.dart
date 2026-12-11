import '../models/learning_concept.dart';
import '../models/teach_back_attempt.dart';
import 'ai_teach_back_evaluator.dart';
import 'teach_back_evaluator.dart';
import 'teach_back_repository.dart';

class TeachBackService {
  final AiTeachBackEvaluator? aiEvaluator;
  final TeachBackEvaluator deterministicEvaluator;
  final TeachBackRepository repository;

  TeachBackService({
    this.aiEvaluator,
    TeachBackEvaluator? deterministicEvaluator,
    TeachBackRepository? repository,
  }) : deterministicEvaluator = deterministicEvaluator ?? TeachBackEvaluator(),
       repository = repository ?? TeachBackRepository();

  Future<TeachBackAttempt> evaluateAndSave({
    required LearningConcept concept,
    required String response,
    required String attemptId,
    Map<String, dynamic>? learningDnaContext,
  }) async {
    TeachBackAttempt attempt;
    final evaluator = aiEvaluator;
    if (evaluator != null && response.trim().isNotEmpty) {
      try {
        final evaluation = await evaluator.evaluate(
          concept: concept,
          studentExplanation: response,
          learningDnaContext: learningDnaContext,
        );
        attempt = evaluation.toAttempt(
          attemptId: attemptId,
          studentResponse: response,
        );
      } catch (_) {
        attempt = deterministicEvaluator.evaluate(
          attemptId: attemptId,
          conceptId: concept.conceptId,
          response: response,
        );
      }
    } else {
      attempt = deterministicEvaluator.evaluate(
        attemptId: attemptId,
        conceptId: concept.conceptId,
        response: response,
      );
    }
    if (response.trim().isNotEmpty) {
      await repository.saveAttempt(attempt);
    }
    return attempt;
  }
}

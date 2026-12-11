import 'dart:math' as math;

import '../models/concept_mastery.dart';
import '../models/performance_attempt.dart';

class MasteryEngine {
  static const halfLifeDays = 14.0;
  static const priorEvidence = 2.0;
  static const needsPracticeThreshold = 0.50;
  static const strongThreshold = 0.75;
  static const strongConfidenceThreshold = 0.60;

  ConceptMastery calculate(
    String conceptId,
    List<PerformanceAttempt> attempts,
  ) {
    if (attempts.isEmpty) {
      return ConceptMastery(
        conceptId: conceptId,
        state: MasteryState.notStarted,
        masteryScore: 0,
        confidence: 0,
        attempts: 0,
        correctAttempts: 0,
        lastAttemptAt: null,
      );
    }

    final now = DateTime.now();
    var weightedCorrect = 0.0;
    var weightedTotal = 0.0;
    for (final attempt in attempts) {
      final ageDays = now.difference(attempt.timestamp).inSeconds / 86400;
      final weight = math
          .pow(0.5, ageDays < 0 ? 0 : ageDays / halfLifeDays)
          .toDouble();
      weightedCorrect += weight * attempt.score;
      weightedTotal += weight * attempt.maximumScore;
    }
    final score = weightedTotal == 0 ? 0.0 : weightedCorrect / weightedTotal;
    final confidence = attempts.length / (attempts.length + priorEvidence);
    final recentIncorrect = attempts
        .where((attempt) => now.difference(attempt.timestamp).inDays <= 14)
        .where((attempt) => !attempt.isCorrect)
        .length;

    final state = score < needsPracticeThreshold || recentIncorrect >= 2
        ? MasteryState.needsPractice
        : score >= strongThreshold && confidence >= strongConfidenceThreshold
        ? MasteryState.strong
        : MasteryState.developing;
    final sorted = [...attempts]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return ConceptMastery(
      conceptId: conceptId,
      state: state,
      masteryScore: score,
      confidence: confidence,
      attempts: attempts.length,
      correctAttempts: attempts.where((attempt) => attempt.isCorrect).length,
      lastAttemptAt: sorted.first.timestamp,
    );
  }
}

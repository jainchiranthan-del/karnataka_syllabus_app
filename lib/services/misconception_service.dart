import 'dart:math' as math;

import '../data/question_concept_mapping.dart';
import '../models/misconception_evidence.dart';
import '../models/performance_attempt.dart';
import 'performance_repository.dart';

class MisconceptionService {
  static const recentWindowDays = 30;
  static const minimumOccurrences = 2;
  static const halfLifeDays = 14.0;
  final PerformanceRepository? repository;

  MisconceptionService({this.repository});

  Future<List<MisconceptionEvidence>> loadEvidence() async {
    final source = repository ?? PerformanceRepository();
    return detectPatterns(await source.loadAttempts());
  }

  List<MisconceptionEvidence> detectPatterns(
    List<PerformanceAttempt> attempts,
  ) {
    final wrongAttempts = attempts.where((attempt) => !attempt.isCorrect);
    final grouped = <String, List<PerformanceAttempt>>{};
    for (final attempt in wrongAttempts) {
      final group = attempt.misconceptionTag == null
          ? '${attempt.conceptId}|${attempt.questionId}|${attempt.selectedAnswer}'
          : '${attempt.conceptId}|tag:${attempt.misconceptionTag}';
      grouped.putIfAbsent(group, () => []).add(attempt);
    }

    final results = <MisconceptionEvidence>[];
    for (final group in grouped.values) {
      if (group.length < minimumOccurrences) continue;
      final conceptId = group.first.conceptId;
      final tag = group.first.misconceptionTag;
      final concept = questionConcepts[conceptId];
      final allConceptAttempts = attempts.where(
        (attempt) => attempt.conceptId == conceptId,
      );
      final now = DateTime.now();
      var effectiveEvidence = 0.0;
      for (final attempt in group) {
        effectiveEvidence += _weight(attempt.timestamp, now);
      }
      for (final attempt in allConceptAttempts.where(
        (item) => item.isCorrect,
      )) {
        effectiveEvidence -= _weight(attempt.timestamp, now);
      }
      if (effectiveEvidence < 1.0) continue;

      final recentCount = group
          .where(
            (attempt) =>
                now.difference(attempt.timestamp).inDays <= recentWindowDays,
          )
          .length;
      final level = effectiveEvidence >= 3
          ? EvidenceLevel.high
          : effectiveEvidence >= 1.5
          ? EvidenceLevel.medium
          : EvidenceLevel.low;
      final name = concept?.conceptName ?? group.first.chapter;
      final title = tag == null
          ? 'Repeated answer pattern'
          : 'Possible misconception';
      results.add(
        MisconceptionEvidence(
          conceptId: conceptId,
          misconceptionTag: tag,
          questionIds: group
              .map((attempt) => attempt.questionId)
              .toSet()
              .toList(),
          occurrenceCount: group.length,
          recentOccurrenceCount: recentCount,
          firstDetected: group
              .map((item) => item.timestamp)
              .reduce((a, b) => a.isBefore(b) ? a : b),
          lastDetected: group
              .map((item) => item.timestamp)
              .reduce((a, b) => a.isAfter(b) ? a : b),
          evidenceLevel: level,
          concept: name,
          title: title,
          explanation: tag == null
              ? 'You selected the same incorrect answer pattern more than once.'
              : 'The same distractor pattern appeared repeatedly for this concept.',
          recommendedAction: 'Review $name before attempting another test.',
        ),
      );
    }
    results.sort((a, b) => b.lastDetected.compareTo(a.lastDetected));
    return results;
  }

  double _weight(DateTime timestamp, DateTime now) {
    final ageDays = now.difference(timestamp).inSeconds / 86400;
    return math.pow(0.5, ageDays <= 0 ? 0 : ageDays / halfLifeDays).toDouble();
  }
}

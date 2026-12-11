import 'package:flutter_test/flutter_test.dart';
import 'package:karnataka_syllabus_app/data/question_concept_mapping.dart';
import 'package:karnataka_syllabus_app/models/concept_mastery.dart';
import 'package:karnataka_syllabus_app/models/learning_dna_profile.dart';
import 'package:karnataka_syllabus_app/models/misconception_evidence.dart';
import 'package:karnataka_syllabus_app/models/performance_attempt.dart';
import 'package:karnataka_syllabus_app/services/next_study_service.dart';

final now = DateTime.now();
final conceptA = questionConcepts.values.elementAt(0);
final conceptB = questionConcepts.values.elementAt(1);

PerformanceAttempt attempt({
  required String id,
  required String conceptId,
  required bool correct,
  int ageDays = 0,
}) {
  return PerformanceAttempt(
    attemptId: id,
    questionId: 'question-$id',
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Test',
    conceptId: conceptId,
    difficulty: 'Easy',
    selectedAnswer: correct ? 'right' : 'wrong',
    correctAnswer: 'right',
    isCorrect: correct,
    score: correct ? 1 : 0,
    maximumScore: 1,
    timestamp: now.subtract(Duration(days: ageDays)),
    quizSessionId: 'session-$id',
  );
}

LearningDnaProfile profile({
  required ConceptMastery masteryA,
  required ConceptMastery masteryB,
}) {
  final mastery = {
    for (final concept in questionConcepts.values)
      concept.conceptId: ConceptMastery(
        conceptId: concept.conceptId,
        state: MasteryState.notStarted,
        masteryScore: 0,
        confidence: 0,
        attempts: 0,
        correctAttempts: 0,
        lastAttemptAt: null,
      ),
  };
  mastery[conceptA.conceptId] = masteryA;
  mastery[conceptB.conceptId] = masteryB;
  return LearningDnaProfile(
    trackedQuestionCount: 0,
    concepts: questionConcepts.values.toList(),
    masteryByConcept: mastery,
    strongestConcept: null,
    weakestConcept: null,
    recommendedConcept: null,
    hasRecentImprovement: false,
  );
}

ConceptMastery mastery(
  String conceptId,
  MasteryState state,
  double score,
  int attempts,
) {
  return ConceptMastery(
    conceptId: conceptId,
    state: state,
    masteryScore: score,
    confidence: attempts / (attempts + 2),
    attempts: attempts,
    correctAttempts: (score * attempts).round(),
    lastAttemptAt: now,
  );
}

MisconceptionEvidence evidenceFor(String conceptId) {
  return MisconceptionEvidence(
    conceptId: conceptId,
    misconceptionTag: 'test_tag',
    questionIds: const ['question-a'],
    occurrenceCount: 3,
    recentOccurrenceCount: 3,
    firstDetected: now,
    lastDetected: now,
    evidenceLevel: EvidenceLevel.high,
    concept: 'Test concept',
    title: 'Possible misconception',
    explanation: 'Repeated tagged pattern.',
    recommendedAction: 'Review the concept.',
  );
}

void main() {
  final service = NextStudyService();

  test('no attempts returns a safe fallback', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(conceptA.conceptId, MasteryState.notStarted, 0, 0),
        masteryB: mastery(conceptB.conceptId, MasteryState.notStarted, 0, 0),
      ),
      attempts: const [],
      misconceptionEvidence: const [],
    );
    expect(result.isFallback, isTrue);
    expect(result.displayName, 'Start with an unpracticed mapped concept');
  });

  test('a weak concept outranks a strong concept', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(
          conceptA.conceptId,
          MasteryState.needsPractice,
          0.2,
          3,
        ),
        masteryB: mastery(conceptB.conceptId, MasteryState.strong, 0.95, 4),
      ),
      attempts: [
        attempt(id: 'a', conceptId: conceptA.conceptId, correct: false),
        attempt(id: 'b', conceptId: conceptB.conceptId, correct: true),
      ],
      misconceptionEvidence: const [],
    );
    expect(result.conceptId, conceptA.conceptId);
  });

  test('recent mistakes increase priority and appear in reasons', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(conceptA.conceptId, MasteryState.developing, 0.6, 2),
        masteryB: mastery(conceptB.conceptId, MasteryState.developing, 0.6, 2),
      ),
      attempts: [
        attempt(id: 'a1', conceptId: conceptA.conceptId, correct: false),
        attempt(id: 'a2', conceptId: conceptA.conceptId, correct: false),
        attempt(
          id: 'b1',
          conceptId: conceptB.conceptId,
          correct: true,
          ageDays: 3,
        ),
      ],
      misconceptionEvidence: const [],
    );
    expect(result.conceptId, conceptA.conceptId);
    expect(
      result.reasons.map((reason) => reason.type),
      contains('recentMistakes'),
    );
  });

  test('misconception evidence increases priority and is explained', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(conceptA.conceptId, MasteryState.developing, 0.6, 2),
        masteryB: mastery(conceptB.conceptId, MasteryState.developing, 0.6, 2),
      ),
      attempts: [
        attempt(id: 'a', conceptId: conceptA.conceptId, correct: false),
        attempt(
          id: 'b',
          conceptId: conceptB.conceptId,
          correct: true,
          ageDays: 3,
        ),
      ],
      misconceptionEvidence: [evidenceFor(conceptA.conceptId)],
    );
    expect(result.conceptId, conceptA.conceptId);
    expect(
      result.reasons.map((reason) => reason.title),
      contains('Possible misconception detected'),
    );
  });

  test('recent correct practice reduces a previous weak priority', () {
    final before = service.recommend(
      profile: profile(
        masteryA: mastery(
          conceptA.conceptId,
          MasteryState.needsPractice,
          0.2,
          2,
        ),
        masteryB: mastery(conceptB.conceptId, MasteryState.notStarted, 0, 0),
      ),
      attempts: [
        attempt(id: 'a1', conceptId: conceptA.conceptId, correct: false),
        attempt(id: 'a2', conceptId: conceptA.conceptId, correct: false),
      ],
      misconceptionEvidence: const [],
    );
    final after = service.recommend(
      profile: profile(
        masteryA: mastery(conceptA.conceptId, MasteryState.strong, 0.95, 3),
        masteryB: mastery(conceptB.conceptId, MasteryState.notStarted, 0, 0),
      ),
      attempts: [
        attempt(
          id: 'a1',
          conceptId: conceptA.conceptId,
          correct: false,
          ageDays: 20,
        ),
        attempt(
          id: 'a2',
          conceptId: conceptA.conceptId,
          correct: false,
          ageDays: 20,
        ),
        attempt(id: 'a3', conceptId: conceptA.conceptId, correct: true),
      ],
      misconceptionEvidence: const [],
    );
    expect(before.conceptId, conceptA.conceptId);
    expect(after.conceptId, isNot(conceptA.conceptId));
  });

  test('strong concept without problems does not outrank a weak concept', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(conceptA.conceptId, MasteryState.strong, 0.98, 5),
        masteryB: mastery(
          conceptB.conceptId,
          MasteryState.needsPractice,
          0.2,
          2,
        ),
      ),
      attempts: [
        attempt(id: 'a', conceptId: conceptA.conceptId, correct: true),
        attempt(id: 'b', conceptId: conceptB.conceptId, correct: false),
      ],
      misconceptionEvidence: const [],
    );
    expect(result.conceptId, conceptB.conceptId);
  });

  test(
    'ranking is deterministic and reasons identify the selected factors',
    () {
      final arguments = {
        'profile': profile(
          masteryA: mastery(
            conceptA.conceptId,
            MasteryState.developing,
            0.6,
            2,
          ),
          masteryB: mastery(
            conceptB.conceptId,
            MasteryState.developing,
            0.6,
            2,
          ),
        ),
        'attempts': [
          attempt(id: 'a', conceptId: conceptA.conceptId, correct: false),
        ],
        'evidence': const <MisconceptionEvidence>[],
      };
      final first = service.recommend(
        profile: arguments['profile'] as LearningDnaProfile,
        attempts: arguments['attempts'] as List<PerformanceAttempt>,
        misconceptionEvidence:
            arguments['evidence'] as List<MisconceptionEvidence>,
      );
      final second = service.recommend(
        profile: arguments['profile'] as LearningDnaProfile,
        attempts: arguments['attempts'] as List<PerformanceAttempt>,
        misconceptionEvidence:
            arguments['evidence'] as List<MisconceptionEvidence>,
      );
      expect(second.conceptId, first.conceptId);
      expect(first.reasons, isNotEmpty);
    },
  );

  test('unmapped attempts cannot become recommendation candidates', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(conceptA.conceptId, MasteryState.notStarted, 0, 0),
        masteryB: mastery(conceptB.conceptId, MasteryState.notStarted, 0, 0),
      ),
      attempts: [
        attempt(id: 'unknown', conceptId: 'unknown|concept', correct: false),
      ],
      misconceptionEvidence: const [],
    );
    expect(
      questionConcepts.containsValue(
        questionConcepts.values.firstWhere(
          (concept) => concept.conceptId == result.conceptId,
        ),
      ),
      isTrue,
    );
  });

  test('canonical IDs are used in recommendations', () {
    final result = service.recommend(
      profile: profile(
        masteryA: mastery(
          conceptA.conceptId,
          MasteryState.needsPractice,
          0.2,
          2,
        ),
        masteryB: mastery(conceptB.conceptId, MasteryState.notStarted, 0, 0),
      ),
      attempts: [
        attempt(id: 'a', conceptId: conceptA.conceptId, correct: false),
      ],
      misconceptionEvidence: const [],
    );
    expect(result.conceptId, startsWith('9|Science|'));
  });
}

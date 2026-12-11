import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:karnataka_syllabus_app/data/quiz_data/class6_quiz.dart';
import 'package:karnataka_syllabus_app/data/quiz_data/class7_quiz.dart';
import 'package:karnataka_syllabus_app/data/quiz_data/class8_quiz.dart';
import 'package:karnataka_syllabus_app/data/quiz_data/class9_quiz.dart';
import 'package:karnataka_syllabus_app/data/quiz_data/class10_quiz.dart';
import 'package:karnataka_syllabus_app/data/question_concept_mapping.dart';
import 'package:karnataka_syllabus_app/models/concept_mastery.dart';
import 'package:karnataka_syllabus_app/models/performance_attempt.dart';
import 'package:karnataka_syllabus_app/services/learning_dna_service.dart';
import 'package:karnataka_syllabus_app/services/mastery_engine.dart';
import 'package:karnataka_syllabus_app/services/performance_repository.dart';

PerformanceAttempt attempt({
  required String id,
  required bool correct,
  required DateTime timestamp,
  String conceptId = 'concept-a',
}) {
  return PerformanceAttempt(
    attemptId: id,
    questionId: 'question-$id',
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Electricity',
    conceptId: conceptId,
    difficulty: 'Easy',
    selectedAnswer: correct ? 'right' : 'wrong',
    correctAnswer: 'right',
    isCorrect: correct,
    score: correct ? 1 : 0,
    maximumScore: 1,
    timestamp: timestamp,
    quizSessionId: 'session-a',
  );
}

void main() {
  test('reviewed registry contains thirty reviewed Science mappings', () {
    expect(questionConceptRegistry, hasLength(30));
    expect(
      questionConceptRegistry.values.every(
        (item) =>
            item.reviewStatus == 'reviewed' &&
            item.conceptId.split('|').length == 4,
      ),
      isTrue,
    );
    expect(
      questionMisconceptionTags.keys,
      containsAll(questionConceptRegistry.keys),
    );
  });

  test('all active quiz question IDs are unique', () {
    final questions = [
      ...class6Questions,
      ...class7Questions,
      ...class8Questions,
      ...class9Questions,
      ...class10Questions,
    ];
    expect(
      questions.map((question) => question.id).toSet(),
      hasLength(questions.length),
    );
  });

  test('known Class 9 Science mappings retain canonical IDs', () {
    expect(
      questionConcepts[class9Questions[0].id]!.conceptId,
      '9|Science|Electricity|SIUnitsOfCurrent',
    );
    expect(
      questionConcepts[class9Questions[4].id]!.conceptId,
      '9|Science|TheHumanEye|IrisAndLightControl',
    );
  });

  test('misconception metadata refers only to distractors', () {
    final questions = [
      ...class6Questions,
      ...class7Questions,
      ...class8Questions,
      ...class9Questions,
      ...class10Questions,
    ];
    for (final entry in questionMisconceptionTags.entries) {
      final question = questions.firstWhere((item) => item.id == entry.key);
      expect(entry.value.keys, everyElement(isNot(question.answer)));
      expect(questionConceptRegistry, contains(entry.key));
    }
  });

  test('PerformanceAttempt serializes and deserializes', () {
    final original = attempt(
      id: 'a1',
      correct: true,
      timestamp: DateTime.utc(2026, 1, 2, 3, 4),
    );
    final restored = PerformanceAttempt.fromJson(original.toJson());
    expect(restored.attemptId, original.attemptId);
    expect(restored.questionId, original.questionId);
    expect(restored.isCorrect, isTrue);
    expect(restored.timestamp, original.timestamp);
  });

  test('no attempts returns Not Started', () {
    final result = MasteryEngine().calculate('concept-a', []);
    expect(result.state, MasteryState.notStarted);
    expect(result.masteryScore, 0);
    expect(result.confidence, 0);
  });

  test('one correct attempt produces measurable developing evidence', () {
    final result = MasteryEngine().calculate('concept-a', [
      attempt(id: 'a1', correct: true, timestamp: DateTime.now()),
    ]);
    expect(result.state, MasteryState.developing);
    expect(result.masteryScore, greaterThan(0.9));
    expect(result.confidence, closeTo(1 / 3, 0.001));
  });

  test('repeated incorrect attempts need practice', () {
    final now = DateTime.now();
    final result = MasteryEngine().calculate('concept-a', [
      attempt(
        id: 'a1',
        correct: false,
        timestamp: now.subtract(const Duration(days: 1)),
      ),
      attempt(id: 'a2', correct: false, timestamp: now),
    ]);
    expect(result.state, MasteryState.needsPractice);
    expect(result.correctAttempts, 0);
  });

  test('recent correct attempts can improve a previous weak history', () {
    final now = DateTime.now();
    final result = MasteryEngine().calculate('concept-a', [
      attempt(
        id: 'old-1',
        correct: false,
        timestamp: now.subtract(const Duration(days: 30)),
      ),
      attempt(
        id: 'old-2',
        correct: false,
        timestamp: now.subtract(const Duration(days: 29)),
      ),
      attempt(
        id: 'new-1',
        correct: true,
        timestamp: now.subtract(const Duration(days: 1)),
      ),
      attempt(id: 'new-2', correct: true, timestamp: now),
    ]);
    expect(result.state, MasteryState.strong);
    expect(result.masteryScore, greaterThan(0.5));
  });

  test('older attempts have less influence through recency weighting', () {
    final now = DateTime.now();
    final recentCorrect = MasteryEngine().calculate('concept-a', [
      attempt(id: 'recent', correct: true, timestamp: now),
      attempt(
        id: 'old',
        correct: false,
        timestamp: now.subtract(const Duration(days: 14)),
      ),
    ]);
    final oldCorrect = MasteryEngine().calculate('concept-a', [
      attempt(id: 'recent', correct: false, timestamp: now),
      attempt(
        id: 'old',
        correct: true,
        timestamp: now.subtract(const Duration(days: 14)),
      ),
    ]);
    expect(recentCorrect.masteryScore, greaterThan(oldCorrect.masteryScore));
  });

  test('repository persists and filters attempts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = PerformanceRepository(preferences: Future.value(prefs));
    final first = attempt(
      id: 'a1',
      correct: true,
      timestamp: DateTime.now(),
      conceptId: 'concept-a',
    );
    final second = attempt(
      id: 'a2',
      correct: false,
      timestamp: DateTime.now(),
      conceptId: 'concept-b',
    );
    await repository.saveAttempt(first);
    await repository.saveAttempt(second);
    await repository.saveAttempt(first);
    expect((await repository.loadAttempts()).length, 2);
    expect(
      (await repository.getAttemptsForConcept('concept-a')).single.attemptId,
      'a1',
    );
    expect((await repository.getRecentAttempts()).length, 2);
    await repository.clearAttempts();
    expect(await repository.loadAttempts(), isEmpty);
  });

  test('Learning DNA groups attempts by mapped concept', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = PerformanceRepository(preferences: Future.value(prefs));
    await repository.saveAttempt(
      attempt(
        id: 'a1',
        correct: true,
        timestamp: DateTime.now(),
        conceptId: '9|Science|Electricity|SIUnitsOfCurrent',
      ),
    );
    final profile = await LearningDnaService(
      repository: repository,
    ).loadProfile();
    expect(profile.trackedQuestionCount, 1);
    expect(
      profile.masteryByConcept.values.where((item) => item.attempts == 1),
      hasLength(1),
    );
    expect(profile.strongestConcept?.conceptName, 'SI units of current');
  });
}

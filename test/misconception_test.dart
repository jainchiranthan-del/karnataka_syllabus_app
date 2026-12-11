import 'package:flutter_test/flutter_test.dart';
import 'package:karnataka_syllabus_app/models/performance_attempt.dart';
import 'package:karnataka_syllabus_app/services/misconception_service.dart';

PerformanceAttempt attempt({
  required String id,
  required bool correct,
  required DateTime timestamp,
  String conceptId = 'concept-a',
  String questionId = 'question-a',
  String selectedAnswer = 'wrong',
  String? misconceptionTag,
}) {
  return PerformanceAttempt(
    attemptId: id,
    questionId: questionId,
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Electricity',
    conceptId: conceptId,
    difficulty: 'Easy',
    selectedAnswer: correct ? 'right' : selectedAnswer,
    correctAnswer: 'right',
    isCorrect: correct,
    score: correct ? 1 : 0,
    maximumScore: 1,
    timestamp: timestamp,
    quizSessionId: 'session-a',
    misconceptionTag: misconceptionTag,
  );
}

void main() {
  test('one wrong answer is insufficient evidence', () {
    final result = MisconceptionService().detectPatterns([
      attempt(
        id: 'a1',
        correct: false,
        timestamp: DateTime.now(),
        misconceptionTag: 'tag-a',
      ),
    ]);
    expect(result, isEmpty);
  });

  test('two repeated tagged mistakes produce possible misconception', () {
    final now = DateTime.now();
    final result = MisconceptionService().detectPatterns([
      attempt(
        id: 'a1',
        correct: false,
        timestamp: now,
        misconceptionTag: 'tag-a',
      ),
      attempt(
        id: 'a2',
        correct: false,
        timestamp: now,
        misconceptionTag: 'tag-a',
      ),
    ]);
    expect(result, hasLength(1));
    expect(result.single.title, 'Possible misconception');
    expect(result.single.occurrenceCount, 2);
  });

  test('different tagged mistakes are not falsely grouped', () {
    final now = DateTime.now();
    final result = MisconceptionService().detectPatterns([
      attempt(
        id: 'a1',
        correct: false,
        timestamp: now,
        misconceptionTag: 'tag-a',
      ),
      attempt(
        id: 'a2',
        correct: false,
        timestamp: now,
        misconceptionTag: 'tag-b',
      ),
    ]);
    expect(result, isEmpty);
  });

  test('a later correct attempt reduces an old pattern', () {
    final now = DateTime.now();
    final result = MisconceptionService().detectPatterns([
      attempt(
        id: 'a1',
        correct: false,
        timestamp: now.subtract(const Duration(days: 20)),
        misconceptionTag: 'tag-a',
      ),
      attempt(
        id: 'a2',
        correct: false,
        timestamp: now.subtract(const Duration(days: 20)),
        misconceptionTag: 'tag-a',
      ),
      attempt(id: 'a3', correct: true, timestamp: now),
    ]);
    expect(result, isEmpty);
  });

  test('unstructured repeated answers produce only a repeated pattern', () {
    final now = DateTime.now();
    final result = MisconceptionService().detectPatterns([
      attempt(id: 'a1', correct: false, timestamp: now),
      attempt(id: 'a2', correct: false, timestamp: now),
    ]);
    expect(result, hasLength(1));
    expect(result.single.title, 'Repeated answer pattern');
    expect(result.single.misconceptionTag, isNull);
  });

  test('different unstructured answer choices are not grouped', () {
    final now = DateTime.now();
    final result = MisconceptionService().detectPatterns([
      attempt(
        id: 'a1',
        correct: false,
        timestamp: now,
        selectedAnswer: 'wrong-a',
      ),
      attempt(
        id: 'a2',
        correct: false,
        timestamp: now,
        selectedAnswer: 'wrong-b',
      ),
    ]);
    expect(result, isEmpty);
  });

  test('misconception metadata survives attempt serialization', () {
    final original = attempt(
      id: 'a1',
      correct: false,
      timestamp: DateTime.now(),
      misconceptionTag: 'tag-a',
    );
    final restored = PerformanceAttempt.fromJson(original.toJson());
    expect(restored.misconceptionTag, 'tag-a');
  });
}

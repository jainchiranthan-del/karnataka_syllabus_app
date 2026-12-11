import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:karnataka_syllabus_app/models/performance_attempt.dart';
import 'package:karnataka_syllabus_app/services/performance_repository.dart';

PerformanceAttempt makeAttempt({
  required String id,
  required String conceptId,
}) {
  return PerformanceAttempt(
    attemptId: id,
    questionId: 'question-$id',
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Electricity',
    conceptId: conceptId,
    difficulty: 'Easy',
    selectedAnswer: 'Volt',
    correctAnswer: 'Ampere',
    isCorrect: false,
    score: 0,
    maximumScore: 1,
    timestamp: DateTime.utc(2026, 1, 1),
    quizSessionId: 'session-$id',
  );
}

void main() {
  test('migrates known legacy IDs and preserves all attempts', () async {
    final legacy = makeAttempt(
      id: 'legacy',
      conceptId: '9th grade|science|electricity|si units of current',
    );
    final canonical = makeAttempt(
      id: 'canonical',
      conceptId: '9|Science|Electricity|SIUnitsOfCurrent',
    );
    final unknown = makeAttempt(id: 'unknown', conceptId: 'future|concept');
    SharedPreferences.setMockInitialValues({
      PerformanceRepository.storageKey: jsonEncode([
        legacy.toJson(),
        canonical.toJson(),
        unknown.toJson(),
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = PerformanceRepository(preferences: Future.value(prefs));

    final attempts = await repository.loadAttempts();

    expect(attempts, hasLength(3));
    expect(attempts[0].conceptId, '9|Science|Electricity|SIUnitsOfCurrent');
    expect(attempts[1].conceptId, canonical.conceptId);
    expect(attempts[2].conceptId, unknown.conceptId);
    final persisted =
        jsonDecode(prefs.getString(PerformanceRepository.storageKey)!)
            as List<dynamic>;
    expect(persisted, hasLength(3));
    expect(persisted[0]['conceptId'], '9|Science|Electricity|SIUnitsOfCurrent');
  });

  test('migration is safe to run repeatedly', () async {
    final legacy = makeAttempt(
      id: 'legacy',
      conceptId: '9th grade|science|the human eye|iris and light control',
    );
    SharedPreferences.setMockInitialValues({
      PerformanceRepository.storageKey: jsonEncode([legacy.toJson()]),
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = PerformanceRepository(preferences: Future.value(prefs));

    await repository.loadAttempts();
    final firstMigration = prefs.getString(PerformanceRepository.storageKey);
    await repository.loadAttempts();
    final secondMigration = prefs.getString(PerformanceRepository.storageKey);

    expect(firstMigration, secondMigration);
    expect(
      (await repository.loadAttempts()).single.conceptId,
      '9|Science|TheHumanEye|IrisAndLightControl',
    );
  });
}

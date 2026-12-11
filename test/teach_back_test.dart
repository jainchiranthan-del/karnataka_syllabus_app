import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:karnataka_syllabus_app/data/question_concept_mapping.dart';
import 'package:karnataka_syllabus_app/models/teach_back_attempt.dart';
import 'package:karnataka_syllabus_app/services/teach_back_evaluator.dart';
import 'package:karnataka_syllabus_app/services/teach_back_repository.dart';

void main() {
  final conceptId = questionConcepts.values
      .firstWhere((concept) => concept.conceptName == 'Transpiration')
      .conceptId;
  final evaluator = TeachBackEvaluator();

  test('strong response detects all evidence from the concept name', () {
    final result = evaluator.evaluate(
      attemptId: 'strong',
      conceptId: conceptId,
      response: 'Transpiration is how plants lose water.',
    );
    expect(result.evaluationState, TeachBackState.goodUnderstanding);
    expect(result.evidenceDetected, contains('transpiration'));
    expect(result.evaluatorConfidence, 1);
  });

  test('partial response detects only some reviewed evidence', () {
    final result = evaluator.evaluate(
      attemptId: 'partial',
      conceptId: questionConcepts.values
          .firstWhere(
            (concept) => concept.conceptName == 'Iris and light control',
          )
          .conceptId,
      response: 'The iris is part of the eye.',
    );
    expect(result.evaluationState, TeachBackState.partialUnderstanding);
    expect(result.evidenceDetected, contains('iris'));
    expect(result.evidenceDetected, isNot(contains('light')));
  });

  test('irrelevant response needs clarification', () {
    final result = evaluator.evaluate(
      attemptId: 'insufficient',
      conceptId: conceptId,
      response: 'I like reading books.',
    );
    expect(result.evaluationState, TeachBackState.needsClarification);
    expect(result.evidenceDetected, isEmpty);
  });

  test(
    'empty response needs clarification without claiming a misconception',
    () {
      final result = evaluator.evaluate(
        attemptId: 'empty',
        conceptId: conceptId,
        response: '   ',
      );
      expect(result.evaluationState, TeachBackState.needsClarification);
      expect(result.feedback, isNot(contains('misconception')));
    },
  );

  test('unknown concept is handled safely', () {
    final result = evaluator.evaluate(
      attemptId: 'unknown',
      conceptId: '9|Science|Unknown|UnknownConcept',
      response: 'Transpiration happens in plants.',
    );
    expect(result.evaluationState, TeachBackState.needsClarification);
    expect(result.evaluatorConfidence, 0);
    expect(result.evidenceDetected, isEmpty);
  });

  test('canonical concept IDs are preserved in evaluation', () {
    final result = evaluator.evaluate(
      attemptId: 'canonical',
      conceptId: conceptId,
      response: 'Transpiration is water loss from plants.',
    );
    expect(result.conceptId, startsWith('9|Science|'));
  });

  test(
    'repository persists attempts, preserves fields, and prevents duplicates',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = TeachBackRepository(preferences: Future.value(prefs));
      final result = evaluator.evaluate(
        attemptId: 'saved',
        conceptId: conceptId,
        response: 'Transpiration is water loss from plants.',
      );
      await repository.saveAttempt(result);
      await repository.saveAttempt(result);
      final loaded = await repository.loadAttempts();
      expect(loaded, hasLength(1));
      expect(loaded.single.conceptId, conceptId);
      expect(loaded.single.stateLabel, 'Good Understanding');
    },
  );

  test(
    'repository skips malformed records and preserves future fields',
    () async {
      final valid =
          evaluator
              .evaluate(
                attemptId: 'valid',
                conceptId: conceptId,
                response: 'Transpiration is water loss from plants.',
              )
              .toJson()
            ..['futureField'] = 'preserve-me';
      SharedPreferences.setMockInitialValues({
        TeachBackRepository.storageKey: jsonEncode([
          valid,
          {'attemptId': 'broken'},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final repository = TeachBackRepository(preferences: Future.value(prefs));
      final loaded = await repository.loadAttempts();
      expect(loaded, hasLength(1));
      expect(loaded.single.extraFields['futureField'], 'preserve-me');
    },
  );

  test(
    'empty storage is backward compatible and returns no attempts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = TeachBackRepository(preferences: Future.value(prefs));
      expect(await repository.loadAttempts(), isEmpty);
    },
  );
}

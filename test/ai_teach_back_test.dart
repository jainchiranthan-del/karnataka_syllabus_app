import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:karnataka_syllabus_app/data/question_concept_mapping.dart';
import 'package:karnataka_syllabus_app/models/teach_back_attempt.dart';
import 'package:karnataka_syllabus_app/services/ai_provider.dart';
import 'package:karnataka_syllabus_app/services/ai_teach_back_evaluator.dart';
import 'package:karnataka_syllabus_app/services/teach_back_service.dart';
import 'package:karnataka_syllabus_app/services/teach_back_repository.dart';
import 'fake_http_client.dart';

void main() {
  final concept = questionConcepts.values.first;

  test('parses a structured AI evaluation and bounds confidence', () async {
    final client = FakeHttpClient(
      http.Response(
        jsonEncode({
          'data': {
            'conceptId': concept.conceptId,
            'level': 'goodUnderstanding',
            'confidence': 1.4,
            'strengths': ['Current identified'],
            'missingIdeas': [],
            'misconceptions': [],
            'feedback': 'Good explanation.',
            'nextStep': 'Try another question.',
            'evaluatedBy': 'ai',
            'timestamp': '2026-09-04T00:00:00Z',
          },
        }),
        200,
      ),
    );
    final evaluator = AiTeachBackEvaluator(
      endpoint: Uri.parse('http://backend.test/api/v1/ai/teach-back'),
      client: client,
    );
    final result = await evaluator.evaluate(
      concept: concept,
      studentExplanation: 'The current explanation.',
    );
    expect(result.level, TeachBackState.goodUnderstanding);
    expect(result.confidence, 1);
    expect(result.strengths, ['Current identified']);
  });

  test('safely handles missing optional fields', () async {
    final client = FakeHttpClient(
      http.Response(
        jsonEncode({
          'data': {
            'conceptId': concept.conceptId,
            'level': 'partialUnderstanding',
            'confidence': 0.4,
            'feedback': 'Add more detail.',
            'nextStep': 'Review the concept.',
          },
        }),
        200,
      ),
    );
    final result = await AiTeachBackEvaluator(
      endpoint: Uri.parse('http://backend.test/api/v1/ai/teach-back'),
      client: client,
    ).evaluate(concept: concept, studentExplanation: 'Some detail.');
    expect(result.level, TeachBackState.partialUnderstanding);
    expect(result.strengths, isEmpty);
    expect(result.misconceptions, isEmpty);
  });

  test('malformed AI output is rejected', () async {
    final evaluator = AiTeachBackEvaluator(
      endpoint: Uri.parse('http://backend.test/api/v1/ai/teach-back'),
      client: FakeHttpClient(
        http.Response('{"data":{"conceptId":"wrong"}}', 200),
      ),
    );
    expect(
      () => evaluator.evaluate(concept: concept, studentExplanation: 'Answer.'),
      throwsA(isA<AiProviderException>()),
    );
  });

  test(
    'backend request contains minimum explanation and optional DNA only when supplied',
    () async {
      final client = FakeHttpClient(
        http.Response(
          jsonEncode({
            'data': {
              'conceptId': concept.conceptId,
              'level': 'partialUnderstanding',
              'confidence': 0.5,
              'feedback': 'Keep going.',
              'nextStep': 'Review.',
            },
          }),
          200,
        ),
      );
      await AiTeachBackEvaluator(
        endpoint: Uri.parse('http://backend.test/api/v1/ai/teach-back'),
        client: client,
      ).evaluate(
        concept: concept,
        studentExplanation: 'My explanation.',
        learningDnaContext: {'mastery': 'developing'},
      );
      final body = jsonDecode(client.lastBody!) as Map<String, dynamic>;
      expect(body['conceptId'], concept.conceptId);
      expect(body['studentExplanation'], 'My explanation.');
      expect(body['learningDnaContext'], {'mastery': 'developing'});
    },
  );

  test(
    'AI failure falls back to deterministic evaluation and saves it',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = TeachBackRepository(preferences: Future.value(prefs));
      final service = TeachBackService(
        aiEvaluator: AiTeachBackEvaluator(
          endpoint: Uri.parse('http://backend.test/api/v1/ai/teach-back'),
          client: FakeHttpClient(http.Response('offline', 503)),
        ),
        repository: repository,
      );
      final result = await service.evaluateAndSave(
        concept: concept,
        response: concept.conceptName,
        attemptId: 'fallback',
      );
      expect(result.extraFields['evaluationSource'], isNull);
      expect(result.evaluationState, TeachBackState.goodUnderstanding);
      expect((await repository.loadAttempts()), hasLength(1));
    },
  );

  test('empty explanation remains offline and is not persisted', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = TeachBackRepository(preferences: Future.value(prefs));
    final result = await TeachBackService(
      repository: repository,
    ).evaluateAndSave(concept: concept, response: ' ', attemptId: 'empty');
    expect(result.evaluationState, TeachBackState.needsClarification);
    expect(await repository.loadAttempts(), isEmpty);
  });
}

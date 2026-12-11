import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/learning_concept.dart';
import '../models/teach_back_evaluation.dart';
import 'ai_provider.dart';

class AiTeachBackEvaluator {
  final Uri endpoint;
  final http.Client client;
  final Duration timeout;

  AiTeachBackEvaluator({
    required this.endpoint,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : client = client ?? http.Client();

  Future<TeachBackEvaluation> evaluate({
    required LearningConcept concept,
    required String studentExplanation,
    Map<String, dynamic>? learningDnaContext,
  }) async {
    final response = await client
        .post(
          endpoint,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'conceptId': concept.conceptId,
            'conceptName': concept.conceptName,
            'grade': concept.grade,
            'subject': concept.subject,
            'chapter': concept.chapter,
            'studentExplanation': studentExplanation,
            if (learningDnaContext != null)
              'learningDnaContext': learningDnaContext,
          }),
        )
        .timeout(timeout)
        .catchError((Object error) {
          throw const AiProviderException(
            'AI Teach Me Back service is unavailable.',
          );
        });
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const AiProviderException('AI Teach Me Back evaluation failed.');
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['data'] is! Map) {
        throw const AiProviderException(
          'AI Teach Me Back returned invalid evaluation data.',
        );
      }
      final data = Map<String, dynamic>.from(decoded['data'] as Map);
      if (data['conceptId'] != concept.conceptId) {
        throw const AiProviderException(
          'AI Teach Me Back returned mismatched concept data.',
        );
      }
      return TeachBackEvaluation.fromJson(data);
    } on AiProviderException {
      rethrow;
    } on Object {
      throw const AiProviderException(
        'AI Teach Me Back returned invalid evaluation data.',
      );
    }
  }
}

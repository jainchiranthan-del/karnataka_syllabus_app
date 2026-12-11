import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:karnataka_syllabus_app/data/question_concept_mapping.dart';
import 'package:karnataka_syllabus_app/models/ai_tutor_request.dart';
import 'package:karnataka_syllabus_app/models/teach_back_attempt.dart';
import 'package:karnataka_syllabus_app/services/teach_back_repository.dart';
import 'package:karnataka_syllabus_app/services/tutor_context_service.dart';

void main() {
  test('enriches a mapped concept with local learning context', () async {
    SharedPreferences.setMockInitialValues({});
    final concept = questionConcepts.values.first;
    final request = await TutorContextService().enrichRequest(
      AiTutorRequest(
        studentMessage: 'What is ${concept.conceptName}?',
        conceptId: concept.conceptId,
      ),
    );
    expect(request.grade, concept.grade);
    expect(request.subject, concept.subject);
    expect(request.chapter, concept.chapter);
    expect(request.learningDnaContext?['mastery']['state'], 'Not Started');
  });

  test(
    'includes previous Teach Me Back evidence for the mapped concept',
    () async {
      SharedPreferences.setMockInitialValues({});
      final concept = questionConcepts.values.first;
      final prefs = await SharedPreferences.getInstance();
      final repository = TeachBackRepository(preferences: Future.value(prefs));
      await repository.saveAttempt(
        TeachBackAttempt(
          attemptId: 'teach-1',
          conceptId: concept.conceptId,
          studentResponse: concept.conceptName,
          evaluationState: TeachBackState.partialUnderstanding,
          evidenceDetected: [concept.conceptName],
          timestamp: DateTime.now(),
          evaluatorConfidence: 0.5,
          feedback: 'Add detail.',
        ),
      );
      final request = await TutorContextService(teachBackRepository: repository)
          .enrichRequest(
            AiTutorRequest(
              studentMessage: 'Explain ${concept.conceptName}',
              conceptId: concept.conceptId,
            ),
          );
      final context = request.learningDnaContext!;
      expect(context['previousTeachBack'], isNotNull);
      expect(context['previousTeachBack']['level'], 'Partial Understanding');
    },
  );

  test('keeps unrelated questions free of invented learning context', () async {
    SharedPreferences.setMockInitialValues({});
    final request = await TutorContextService().enrichRequest(
      const AiTutorRequest(studentMessage: 'What is a black hole?'),
    );
    expect(request.learningDnaContext, isNull);
    expect(request.conceptId, isNull);
  });
}

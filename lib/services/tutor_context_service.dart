import '../data/question_concept_mapping.dart';
import '../models/ai_tutor_request.dart';
import '../models/learning_concept.dart';
import 'learning_dna_service.dart';
import 'misconception_service.dart';
import 'teach_back_repository.dart';

class TutorContextService {
  final LearningDnaService learningDnaService;
  final MisconceptionService misconceptionService;
  final TeachBackRepository teachBackRepository;

  TutorContextService({
    LearningDnaService? learningDnaService,
    MisconceptionService? misconceptionService,
    TeachBackRepository? teachBackRepository,
  }) : learningDnaService = learningDnaService ?? LearningDnaService(),
       misconceptionService = misconceptionService ?? MisconceptionService(),
       teachBackRepository = teachBackRepository ?? TeachBackRepository();

  Future<AiTutorRequest> enrichRequest(AiTutorRequest request) async {
    final concept = _findConcept(request);
    if (concept == null) return request;

    final profile = await learningDnaService.loadProfile();
    final mastery = profile.masteryByConcept[concept.conceptId];
    final evidence = await misconceptionService.loadEvidence();
    final conceptEvidence = evidence
        .where((item) => item.conceptId == concept.conceptId)
        .toList();
    final teachBackAttempts = await teachBackRepository.loadAttempts();
    final latestTeachBack =
        teachBackAttempts
            .where((item) => item.conceptId == concept.conceptId)
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final context = <String, dynamic>{
      if (mastery != null)
        'mastery': {
          'state': mastery.stateLabel,
          'score': mastery.masteryScore,
          'confidence': mastery.confidence,
          'attempts': mastery.attempts,
        },
      if (conceptEvidence.isNotEmpty)
        'repeatedMistakes': conceptEvidence
            .map(
              (item) => {
                'title': item.title,
                'occurrences': item.occurrenceCount,
                'evidenceLevel': item.evidenceLevel.name,
              },
            )
            .toList(),
      if (latestTeachBack.isNotEmpty)
        'previousTeachBack': {
          'level': latestTeachBack.first.stateLabel,
          'confidence': latestTeachBack.first.evaluatorConfidence,
          'evidence': latestTeachBack.first.evidenceDetected,
        },
    };
    return AiTutorRequest(
      studentMessage: request.studentMessage,
      conversationHistory: request.conversationHistory,
      grade: request.grade ?? concept.grade,
      subject: request.subject ?? concept.subject,
      chapter: request.chapter ?? concept.chapter,
      conceptId: request.conceptId ?? concept.conceptId,
      learningDnaContext: context.isEmpty ? null : context,
      language: request.language,
      responsePreferences: request.responsePreferences,
    );
  }

  LearningConcept? _findConcept(AiTutorRequest request) {
    if (request.conceptId != null) {
      for (final concept in questionConcepts.values) {
        if (concept.conceptId == request.conceptId) return concept;
      }
    }
    final query = request.studentMessage.toLowerCase();
    for (final concept in questionConcepts.values) {
      if (query.contains(concept.conceptName.toLowerCase()) ||
          query.contains(concept.chapter.toLowerCase())) {
        return concept;
      }
    }
    return null;
  }
}

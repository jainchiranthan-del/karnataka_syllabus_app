import '../../models/quiz_question.dart';

List<QuizQuestion> buildQuestionSet({
  required int classLevel,
  required String subject,
  required List<_QuestionTemplate> templates,
  required int count,
}) {
  return List.generate(count, (index) {
    final template = templates[index % templates.length];
    return QuizQuestion(
      question: template.question.replaceAll('{n}', '${index + 1}'),
      options: template.options,
      answer: template.answer,
      explanation: template.explanation,
      classLevel: classLevel,
      subject: subject,
      chapter: template.chapter,
      difficulty: template.difficulty,
    );
  });
}

class _QuestionTemplate {
  final String question;
  final List<String> options;
  final String answer;
  final String explanation;
  final String chapter;
  final String difficulty;

  const _QuestionTemplate({
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
    required this.chapter,
    required this.difficulty,
  });
}

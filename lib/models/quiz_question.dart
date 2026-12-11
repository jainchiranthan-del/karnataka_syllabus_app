class QuizQuestion {
  final String? questionId;
  final String question;
  final List<String> options;
  final String answer;
  final String explanation;
  final int classLevel;
  final String subject;
  final String chapter;
  final String difficulty;

  const QuizQuestion({
    this.questionId,
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
    required this.classLevel,
    required this.subject,
    required this.chapter,
    required this.difficulty,
  });

  /// Stable for the same question metadata and backwards compatible with
  /// existing question constructors that do not provide an explicit ID.
  String get id =>
      questionId ??
      'q_${classLevel}_${Uri.encodeComponent(subject)}_${Uri.encodeComponent(chapter)}_${Uri.encodeComponent(question)}';

  factory QuizQuestion.fromMap(Map<String, dynamic> map) {
    return QuizQuestion(
      questionId: map['id'] as String?,
      question: map['question'] as String,
      options: List<String>.from(map['options'] as List),
      answer: map['answer'] as String,
      explanation: map['explanation'] as String,
      classLevel: map['class'] as int,
      subject: map['subject'] as String,
      chapter: map['chapter'] as String,
      difficulty: map['difficulty'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (questionId != null) 'id': questionId,
      'question': question,
      'options': options,
      'answer': answer,
      'explanation': explanation,
      'class': classLevel,
      'subject': subject,
      'chapter': chapter,
      'difficulty': difficulty,
    };
  }
}

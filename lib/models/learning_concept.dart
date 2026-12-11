class LearningConcept {
  final String conceptId;
  final String grade;
  final String subject;
  final String chapter;
  final String conceptName;
  final String difficulty;
  final String reviewStatus;
  final String sourceReference;

  const LearningConcept({
    required this.conceptId,
    required this.grade,
    required this.subject,
    required this.chapter,
    required this.conceptName,
    required this.difficulty,
    this.reviewStatus = 'reviewed',
    this.sourceReference = 'Existing Class 9 Science quiz question',
  });
}

class QuestionConceptMetadata {
  final String questionId;
  final String conceptId;
  final String reviewStatus;
  final String sourceReference;

  const QuestionConceptMetadata({
    required this.questionId,
    required this.conceptId,
    this.reviewStatus = 'reviewed',
    this.sourceReference = 'Existing Class 9 Science quiz question',
  });
}

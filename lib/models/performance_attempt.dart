class PerformanceAttempt {
  final String attemptId;
  final String questionId;
  final String grade;
  final String subject;
  final String chapter;
  final String conceptId;
  final String difficulty;
  final String selectedAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final double score;
  final double maximumScore;
  final DateTime timestamp;
  final String quizSessionId;
  final Duration? timeTaken;
  final String? misconceptionTag;

  const PerformanceAttempt({
    required this.attemptId,
    required this.questionId,
    required this.grade,
    required this.subject,
    required this.chapter,
    required this.conceptId,
    required this.difficulty,
    required this.selectedAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.score,
    required this.maximumScore,
    required this.timestamp,
    required this.quizSessionId,
    this.timeTaken,
    this.misconceptionTag,
  });

  Map<String, dynamic> toJson() => {
    'attemptId': attemptId,
    'questionId': questionId,
    'grade': grade,
    'subject': subject,
    'chapter': chapter,
    'conceptId': conceptId,
    'difficulty': difficulty,
    'selectedAnswer': selectedAnswer,
    'correctAnswer': correctAnswer,
    'isCorrect': isCorrect,
    'score': score,
    'maximumScore': maximumScore,
    'timestamp': timestamp.toIso8601String(),
    'quizSessionId': quizSessionId,
    if (timeTaken != null) 'timeTakenSeconds': timeTaken!.inMilliseconds / 1000,
    if (misconceptionTag != null) 'misconceptionTag': misconceptionTag,
  };

  factory PerformanceAttempt.fromJson(Map<String, dynamic> json) {
    final seconds = (json['timeTakenSeconds'] as num?)?.toDouble();
    return PerformanceAttempt(
      attemptId: json['attemptId'] as String,
      questionId: json['questionId'] as String,
      grade: json['grade'] as String,
      subject: json['subject'] as String,
      chapter: json['chapter'] as String,
      conceptId: json['conceptId'] as String,
      difficulty: json['difficulty'] as String,
      selectedAnswer: json['selectedAnswer'] as String,
      correctAnswer: json['correctAnswer'] as String,
      isCorrect: json['isCorrect'] as bool,
      score: (json['score'] as num).toDouble(),
      maximumScore: (json['maximumScore'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
      quizSessionId: json['quizSessionId'] as String,
      timeTaken: seconds == null
          ? null
          : Duration(milliseconds: (seconds * 1000).round()),
      misconceptionTag: json['misconceptionTag'] as String?,
    );
  }

  PerformanceAttempt copyWith({String? conceptId}) {
    return PerformanceAttempt(
      attemptId: attemptId,
      questionId: questionId,
      grade: grade,
      subject: subject,
      chapter: chapter,
      conceptId: conceptId ?? this.conceptId,
      difficulty: difficulty,
      selectedAnswer: selectedAnswer,
      correctAnswer: correctAnswer,
      isCorrect: isCorrect,
      score: score,
      maximumScore: maximumScore,
      timestamp: timestamp,
      quizSessionId: quizSessionId,
      timeTaken: timeTaken,
      misconceptionTag: misconceptionTag,
    );
  }
}

class AiTutorMessage {
  final String role;
  final String content;

  const AiTutorMessage({required this.role, required this.content});

  Map<String, String> toJson() => {'role': role, 'content': content};
}

class AiTutorRequest {
  final String studentMessage;
  final List<AiTutorMessage> conversationHistory;
  final String? grade;
  final String? subject;
  final String? chapter;
  final String? conceptId;
  final Map<String, dynamic>? learningDnaContext;
  final String? language;
  final Map<String, dynamic> responsePreferences;

  const AiTutorRequest({
    required this.studentMessage,
    this.conversationHistory = const [],
    this.grade,
    this.subject,
    this.chapter,
    this.conceptId,
    this.learningDnaContext,
    this.language,
    this.responsePreferences = const {},
  });

  List<AiTutorMessage> get providerMessages => [
    ...conversationHistory,
    AiTutorMessage(role: 'user', content: studentMessage),
  ];
}

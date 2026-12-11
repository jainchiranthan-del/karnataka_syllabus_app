import 'teach_back_attempt.dart';

class TeachBackEvaluation {
  final String conceptId;
  final TeachBackState level;
  final double confidence;
  final List<String> strengths;
  final List<String> missingIdeas;
  final List<String> misconceptions;
  final String feedback;
  final String nextStep;
  final String evaluatedBy;
  final DateTime timestamp;

  const TeachBackEvaluation({
    required this.conceptId,
    required this.level,
    required this.confidence,
    required this.strengths,
    required this.missingIdeas,
    required this.misconceptions,
    required this.feedback,
    required this.nextStep,
    required this.evaluatedBy,
    required this.timestamp,
  });

  factory TeachBackEvaluation.fromJson(Map<String, dynamic> json) {
    final confidence = (json['confidence'] as num?)?.toDouble() ?? 0;
    final levelName = json['level'];
    final level = TeachBackState.values.firstWhere(
      (item) => item.name == levelName,
      orElse: () => TeachBackState.needsClarification,
    );
    return TeachBackEvaluation(
      conceptId: json['conceptId'] as String,
      level: level,
      confidence: confidence.clamp(0.0, 1.0).toDouble(),
      strengths: _strings(json['strengths']),
      missingIdeas: _strings(json['missingIdeas']),
      misconceptions: _strings(json['misconceptions']),
      feedback: json['feedback'] as String,
      nextStep: json['nextStep'] as String,
      evaluatedBy: json['evaluatedBy'] as String? ?? 'ai',
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  TeachBackAttempt toAttempt({
    required String attemptId,
    required String studentResponse,
  }) {
    return TeachBackAttempt(
      attemptId: attemptId,
      conceptId: conceptId,
      studentResponse: studentResponse,
      evaluationState: level,
      evidenceDetected: strengths,
      timestamp: timestamp,
      evaluatorConfidence: confidence,
      feedback: feedback,
      extraFields: {
        'evaluationSource': evaluatedBy,
        'missingIdeas': missingIdeas,
        'misconceptions': misconceptions,
        'nextStep': nextStep,
      },
    );
  }

  static List<String> _strings(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }
}

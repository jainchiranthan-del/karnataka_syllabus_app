enum TeachBackState {
  needsClarification,
  partialUnderstanding,
  goodUnderstanding,
}

class TeachBackAttempt {
  final String attemptId;
  final String conceptId;
  final String studentResponse;
  final TeachBackState evaluationState;
  final List<String> evidenceDetected;
  final DateTime timestamp;
  final double evaluatorConfidence;
  final String feedback;
  final Map<String, dynamic> extraFields;

  const TeachBackAttempt({
    required this.attemptId,
    required this.conceptId,
    required this.studentResponse,
    required this.evaluationState,
    required this.evidenceDetected,
    required this.timestamp,
    required this.evaluatorConfidence,
    required this.feedback,
    this.extraFields = const {},
  });

  String get stateLabel {
    switch (evaluationState) {
      case TeachBackState.needsClarification:
        return 'Needs Clarification';
      case TeachBackState.partialUnderstanding:
        return 'Partial Understanding';
      case TeachBackState.goodUnderstanding:
        return 'Good Understanding';
    }
  }

  Map<String, dynamic> toJson() => {
    ...extraFields,
    'attemptId': attemptId,
    'conceptId': conceptId,
    'studentResponse': studentResponse,
    'evaluationState': evaluationState.name,
    'evidenceDetected': evidenceDetected,
    'timestamp': timestamp.toIso8601String(),
    'evaluatorConfidence': evaluatorConfidence,
    'feedback': feedback,
  };

  factory TeachBackAttempt.fromJson(Map<String, dynamic> json) {
    final known = {
      'attemptId',
      'conceptId',
      'studentResponse',
      'evaluationState',
      'evidenceDetected',
      'timestamp',
      'evaluatorConfidence',
      'feedback',
    };
    final state = TeachBackState.values.firstWhere(
      (item) => item.name == json['evaluationState'],
      orElse: () => TeachBackState.needsClarification,
    );
    return TeachBackAttempt(
      attemptId: json['attemptId'] as String,
      conceptId: json['conceptId'] as String,
      studentResponse: json['studentResponse'] as String,
      evaluationState: state,
      evidenceDetected: List<String>.from(json['evidenceDetected'] as List),
      timestamp: DateTime.parse(json['timestamp'] as String),
      evaluatorConfidence: (json['evaluatorConfidence'] as num).toDouble(),
      feedback: json['feedback'] as String,
      extraFields: {
        for (final entry in json.entries)
          if (!known.contains(entry.key)) entry.key: entry.value,
      },
    );
  }
}

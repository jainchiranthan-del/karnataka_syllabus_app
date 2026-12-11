import '../models/ai_tutor_request.dart';
import '../models/ai_tutor_response.dart';

abstract interface class AiProvider {
  String get name;
  Future<AiTutorResponse> complete(AiTutorRequest request);
}

class AiProviderException implements Exception {
  final String message;

  const AiProviderException(this.message);

  @override
  String toString() => message;
}

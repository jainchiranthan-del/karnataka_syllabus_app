import '../models/ai_tutor_request.dart';
import '../models/ai_tutor_response.dart';
import 'ai_provider.dart';
import 'kaedu_backend_provider.dart';

class AiTutorService {
  final AiProvider provider;

  AiTutorService({AiProvider? provider, String? Function()? authTokenProvider})
    : provider =
          provider ??
          KaEduBackendProvider(authTokenProvider: authTokenProvider);

  Future<AiTutorResponse> send(AiTutorRequest request) async {
    try {
      final response = await provider.complete(request);
      if (response.content.trim().isEmpty) {
        throw const AiProviderException(
          'AI provider returned an empty response.',
        );
      }
      return response;
    } catch (_) {
      rethrow;
    }
  }
}

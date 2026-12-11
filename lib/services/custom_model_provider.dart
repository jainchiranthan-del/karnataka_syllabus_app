import '../models/ai_tutor_request.dart';
import '../models/ai_tutor_response.dart';
import 'ai_provider.dart';
import 'custom_model_service.dart';

class CustomModelProvider implements AiProvider {
  final CustomModelService service;

  const CustomModelProvider(this.service);

  @override
  String get name => 'custom';

  @override
  Future<AiTutorResponse> complete(AiTutorRequest request) async {
    final content = await service.sendMessage(request.studentMessage);
    if (content.trim().isEmpty) {
      throw const AiProviderException(
        'Custom provider returned an empty response.',
      );
    }
    return AiTutorResponse(content: content.trim(), providerName: name);
  }
}

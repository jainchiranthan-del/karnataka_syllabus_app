import 'package:karnataka_syllabus_app/models/ai_tutor_request.dart';
import 'package:karnataka_syllabus_app/models/ai_tutor_response.dart';
import 'package:karnataka_syllabus_app/services/ai_provider.dart';

class FakeAiProvider implements AiProvider {
  final AiTutorResponse response;
  AiTutorRequest? lastRequest;
  Object? error;

  FakeAiProvider(this.response);

  @override
  String get name => 'fake';

  @override
  Future<AiTutorResponse> complete(AiTutorRequest request) async {
    lastRequest = request;
    if (error != null) throw error!;
    return response;
  }
}

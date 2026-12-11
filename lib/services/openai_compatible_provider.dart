import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ai_tutor_request.dart';
import '../models/ai_tutor_response.dart';
import 'ai_provider.dart';

class OpenAiCompatibleProvider implements AiProvider {
  final Uri endpoint;
  final String apiKey;
  final String model;
  final http.Client client;
  final int maxTokens;

  OpenAiCompatibleProvider({
    required this.endpoint,
    required this.apiKey,
    this.model = 'gpt-3.5-turbo',
    http.Client? client,
    this.maxTokens = 512,
  }) : client = client ?? http.Client();

  @override
  String get name => 'openai-compatible';

  @override
  Future<AiTutorResponse> complete(AiTutorRequest request) async {
    if (apiKey.trim().isEmpty) {
      throw const AiProviderException('AI provider API key is not configured.');
    }
    final response = await client.post(
      endpoint,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': model,
        'messages': [
          ...request.providerMessages.map((message) => message.toJson()),
        ],
        'max_tokens': maxTokens,
        if (request.language != null) 'language': request.language,
        if (request.responsePreferences.isNotEmpty)
          'response_preferences': request.responsePreferences,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiProviderException(
        'AI provider request failed with HTTP ${response.statusCode}.',
      );
    }
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = decoded['choices'];
      final content = choices is List && choices.isNotEmpty
          ? (choices.first as Map<String, dynamic>)['message'] is Map
                ? ((choices.first as Map<String, dynamic>)['message']
                      as Map)['content']
                : (choices.first as Map<String, dynamic>)['text']
          : null;
      if (content is! String || content.trim().isEmpty) {
        throw const AiProviderException(
          'AI provider returned an empty response.',
        );
      }
      return AiTutorResponse(content: content.trim(), providerName: name);
    } on AiProviderException {
      rethrow;
    } catch (_) {
      throw const AiProviderException(
        'AI provider returned an invalid response.',
      );
    }
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/ai_tutor_request.dart';
import '../models/ai_tutor_response.dart';
import 'ai_provider.dart';
import 'kaedu_backend_config.dart';

String _resolveBaseUrl(String? baseUrl) {
  final override = baseUrl?.trim();
  if (override != null && override.isNotEmpty) return override;
  return KaEduBackendConfig.baseUrl;
}

class KaEduBackendProvider implements AiProvider {
  final Uri endpoint;
  final http.Client client;
  final Duration timeout;
  final String? Function()? authTokenProvider;

  KaEduBackendProvider({
    String? baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 60),
    this.authTokenProvider,
  }) : endpoint = Uri.parse(
         '${_resolveBaseUrl(baseUrl).replaceAll(RegExp(r'/$'), '')}/api/v1/ai/chat',
       ),
       client = client ?? http.Client();

  void _log(String message) {
    if (kDebugMode) debugPrint(message);
  }

  @override
  String get name => 'kaedu-backend';

  @override
  Future<AiTutorResponse> complete(AiTutorRequest request) async {
    _log('CHAT_BACKEND_URL=$endpoint');
    final payload = <String, dynamic>{
      'studentMessage': request.studentMessage,
      'conversationHistory': request.conversationHistory
          .map((message) => message.toJson())
          .toList(),
      if (request.grade != null) 'grade': request.grade,
      if (request.subject != null) 'subject': request.subject,
      if (request.chapter != null) 'chapter': request.chapter,
      if (request.conceptId != null) 'conceptId': request.conceptId,
      if (request.learningDnaContext != null)
        'learningDnaContext': request.learningDnaContext,
      if (request.language != null) 'language': request.language,
      if (request.responsePreferences.isNotEmpty)
        'responsePreferences': request.responsePreferences,
    };

    late final http.Response response;
    try {
      final token = authTokenProvider?.call();
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (token != null && token.isNotEmpty)
        headers['Authorization'] = 'Bearer $token';
      response = await client
          .post(endpoint, headers: headers, body: jsonEncode(payload))
          .timeout(timeout);
    } on TimeoutException {
      _log('CHAT_BACKEND_ERROR=timeout');
      throw const AiProviderException('KAEdu backend request timed out.');
    } on Object catch (error) {
      _log('CHAT_BACKEND_EXCEPTION=${error.runtimeType}');
      _log('CHAT_BACKEND_ERROR=unavailable');
      throw const AiProviderException('KAEdu backend is unavailable.');
    }

    _log('CHAT_BACKEND_STATUS=${response.statusCode}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _log('CHAT_BACKEND_ERROR=http_${response.statusCode}');
      throw AiProviderException(
        'KAEdu backend request failed with HTTP ${response.statusCode}.',
      );
    }

    try {
      _log('CHAT_BACKEND_RESPONSE=${response.body}');
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['data'] is! Map) {
        throw const AiProviderException(
          'KAEdu backend returned an invalid response.',
        );
      }
      final data = Map<String, dynamic>.from(decoded['data'] as Map);
      final content = data['content'];
      final provider = data['provider'];
      if (content is! String || content.trim().isEmpty) {
        throw const AiProviderException(
          'KAEdu backend returned an empty response.',
        );
      }
      return AiTutorResponse(
        content: content.trim(),
        providerName: provider is String && provider.isNotEmpty
            ? provider
            : name,
      );
    } on AiProviderException catch (error) {
      _log('CHAT_BACKEND_PARSE_ERROR=${error.message}');
      rethrow;
    } on Object catch (error) {
      _log('CHAT_BACKEND_PARSE_ERROR=${error.runtimeType}');
      throw const AiProviderException(
        'KAEdu backend returned an invalid response.',
      );
    }
  }
}

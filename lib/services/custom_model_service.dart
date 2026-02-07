import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CustomModelService {
  static const _endpointKey = 'CUSTOM_MODEL_ENDPOINT';
  static const _tokenKey = 'CUSTOM_MODEL_TOKEN';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> setEndpoint(String url) async {
    await _storage.write(key: _endpointKey, value: url);
  }

  Future<void> setToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clear() async {
    await _storage.delete(key: _endpointKey);
    await _storage.delete(key: _tokenKey);
  }

  Future<String?> getEndpoint() async => await _storage.read(key: _endpointKey);
  Future<String?> getToken() async => await _storage.read(key: _tokenKey);

  /// Sends a POST request to the configured endpoint with a JSON body of
  /// {"input": "<message>"}. If a token is stored, it will be sent as
  /// a Bearer token in Authorization header. The method returns the raw
  /// text response body. This is intentionally generic; adapt to the
  /// provider's expected payload/response shape if needed.
  Future<String> sendMessage(String message) async {
    final endpoint = await getEndpoint();
    if (endpoint == null || endpoint.trim().isEmpty) {
      throw StateError('Custom endpoint not configured');
    }
    final token = await getToken();
    final uri = Uri.parse(endpoint);
    final headers = {'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    // Support OpenAI-compatible endpoints (LocalAI / other local servers)
    http.Response resp;
    if (endpoint.contains('/v1/chat/completions')) {
      final body = jsonEncode({
        'model': 'llama',
        'messages': [
          {'role': 'user', 'content': message},
        ],
        'max_tokens': 512,
      });
      resp = await http.post(uri, headers: headers, body: body);
    } else if (endpoint.contains('/v1/completions')) {
      final body = jsonEncode({
        'model': 'llama',
        'prompt': message,
        'max_tokens': 512,
      });
      resp = await http.post(uri, headers: headers, body: body);
    } else {
      final body = jsonEncode({'input': message});
      resp = await http.post(uri, headers: headers, body: body);
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception(
        'Custom model request failed: ${resp.statusCode}: ${resp.body}',
      );
    }

    // If response is JSON with a 'text' or 'output' field, try to extract it.
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) {
        // OpenAI-compatible responses
        if (decoded.containsKey('choices')) {
          try {
            final c = decoded['choices'][0];
            if (c is Map && c.containsKey('message')) {
              return (c['message']['content'] ?? '').toString();
            }
            if (c is Map && c.containsKey('text')) {
              return c['text'].toString();
            }
          } catch (_) {}
        }
        if (decoded.containsKey('text')) return decoded['text'].toString();
        if (decoded.containsKey('output')) return decoded['output'].toString();
        if (decoded.containsKey('result')) return decoded['result'].toString();
      }
    } catch (_) {}

    // Fallback: return body as plain text.
    return resp.body;
  }
}

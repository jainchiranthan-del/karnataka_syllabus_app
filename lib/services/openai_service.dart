import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class OpenAiService {
  static const _keyName = 'OPENAI_API_KEY';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> setApiKey(String key) async {
    await _storage.write(key: _keyName, value: key);
  }

  Future<void> clearApiKey() async {
    await _storage.delete(key: _keyName);
  }

  Future<String?> getApiKey() async {
    return await _storage.read(key: _keyName);
  }

  /// Send the user's message to OpenAI Chat Completions API and return the reply.
  Future<String> sendMessage(
    String message, {
    String model = 'gpt-3.5-turbo',
  }) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw StateError('OpenAI API key not set');
    }

    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final body = jsonEncode({
      'model': model,
      'messages': [
        {'role': 'user', 'content': message},
      ],
      'max_tokens': 512,
      'temperature': 0.2,
    });

    final resp = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: body,
    );

    if (resp.statusCode != 200) {
      final msg = resp.body.isNotEmpty ? resp.body : 'HTTP ${resp.statusCode}';
      throw Exception('OpenAI request failed: $msg');
    }

    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    try {
      final content = decoded['choices'][0]['message']['content'] as String?;
      return content?.trim() ?? 'No reply from OpenAI.';
    } catch (e) {
      return 'Unexpected OpenAI response format.';
    }
  }
}

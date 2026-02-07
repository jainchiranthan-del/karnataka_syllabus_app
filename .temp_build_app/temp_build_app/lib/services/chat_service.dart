import 'dart:convert';
import 'package:http/http.dart' as http;
import '../secrets.dart' as secrets;
import '../data/syllabus_data.dart' as syllabus;

/// A small chat service that tries OpenAI first (if `secrets.openaiApiKey` is
/// provided). If no API key is found it falls back to a simple local Q/A
/// over the packaged `syllabus` data.
class ChatService {
  final String _openaiKey = secrets.openaiApiKey;

  Future<String> sendMessage(String message) async {
    if (_openaiKey.isNotEmpty) {
      return await _sendToOpenAI(message);
    }
    return _localAnswer(message);
  }

  Future<String> _sendToOpenAI(String message) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_openaiKey',
    };

    final body = jsonEncode({
      'model': 'gpt-3.5-turbo',
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a helpful assistant for a Karnataka syllabus app.',
        },
        {'role': 'user', 'content': message},
      ],
      'max_tokens': 400,
    });

    try {
      final resp = await http
          .post(url, headers: headers, body: body)
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final text = data['choices']?[0]?['message']?['content'] as String?;
        return text?.trim() ?? 'Sorry, I could not parse the response.';
      }
      return 'OpenAI error ${resp.statusCode}: ${resp.body}';
    } catch (e) {
      return 'Failed to contact OpenAI: $e';
    }
  }

  // Very small local fallback that looks for keywords in the syllabus and
  // returns matching chapter titles and available assets.
  String _localAnswer(String message) {
    final m = message.toLowerCase().trim();

    // Basic conversational intents (small talk) handled locally.
    final greetings = ['hi', 'hello', 'hey', 'namaste', 'hai'];
    for (final g in greetings) {
      if (m == g || m.startsWith('$g ') || m.contains(' $g ')) {
        return 'Hello! I can help with the Karnataka syllabus, textbooks and chapters. Ask me for a grade, subject or a topic.';
      }
    }
    if (m.contains('how are you') ||
        m.contains('how r you') ||
        m.contains('how are u')) {
      return 'I\'m just code, but I\'m ready to help! Ask me about grades, subjects or textbooks.';
    }
    if (m.contains('thank') ||
        m.contains('thanks') ||
        m.contains('thank you')) {
      return 'You\'re welcome — happy to help!';
    }
    if (m.contains('who are you') || m.contains('what are you')) {
      return 'I\'m a small assistant bundled with this app. I can show which textbooks and chapters match your query.';
    }

    final matches = <String>[];
    for (final gradeEntry in syllabus.syllabus.entries) {
      final grade = gradeEntry.key;
      for (final subjectEntry in gradeEntry.value.entries) {
        final subject = subjectEntry.key;
        for (final chapter in subjectEntry.value) {
          final title = (chapter['title'] ?? '').toLowerCase();
          final content = (chapter['content'] ?? '').toLowerCase();
          if (m.contains(grade.toLowerCase()) ||
              m.contains(subject.toLowerCase()) ||
              m.contains(title) ||
              m.contains(content)) {
            final asset = chapter['textbookAsset'] ?? '';
            final line =
                '- $grade / $subject / ${chapter['title']} ${asset.isNotEmpty ? '(asset: $asset)' : ''}';
            matches.add(line);
          }
        }
      }
    }
    if (matches.isEmpty)
      return 'No matching syllabus entries found locally. Try a different query or provide an API key for AI answers.';
    return 'Found these relevant entries:\n' + matches.join('\n');
  }
}

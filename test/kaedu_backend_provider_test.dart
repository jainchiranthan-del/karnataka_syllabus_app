import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:karnataka_syllabus_app/models/ai_tutor_request.dart';
import 'package:karnataka_syllabus_app/services/ai_provider.dart';
import 'package:karnataka_syllabus_app/services/kaedu_backend_provider.dart';
import 'package:karnataka_syllabus_app/services/kaedu_backend_config.dart';
import 'fake_http_client.dart';

class DelayedHttpClient extends http.BaseClient {
  final Duration delay;

  DelayedHttpClient(this.delay);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await Future<void>.delayed(delay);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode('{}')),
      200,
      request: request,
    );
  }
}

void main() {
  test('new and legacy provider preferences resolve to backend', () {
    expect(KaEduBackendConfig.normalizeStoredProvider(null), 'backend');
    expect(KaEduBackendConfig.normalizeStoredProvider('openai'), 'backend');
    expect(KaEduBackendConfig.normalizeStoredProvider('custom'), 'backend');
    expect(KaEduBackendConfig.normalizeStoredProvider('backend'), 'backend');
    expect(KaEduBackendConfig.normalizeStoredProvider('local'), 'backend');
  });

  const request = AiTutorRequest(
    studentMessage: 'Explain current.',
    conversationHistory: [
      AiTutorMessage(role: 'user', content: 'Hello'),
      AiTutorMessage(role: 'assistant', content: 'Hi'),
    ],
    grade: '9th Grade',
    subject: 'Science',
    chapter: 'Electricity',
    conceptId: '9|Science|Electricity|SIUnitsOfCurrent',
    language: 'English',
    learningDnaContext: {'mastery': 'developing'},
    responsePreferences: {'short': true},
  );

  test('serializes the structured request to the backend endpoint', () async {
    final client = FakeHttpClient(
      http.Response(
        jsonEncode({
          'data': {'content': 'Answer', 'provider': 'backend-ai'},
        }),
        200,
      ),
    );
    final provider = KaEduBackendProvider(
      baseUrl: 'http://backend.test/',
      client: client,
    );
    await provider.complete(request);
    expect(
      client.lastRequest?.url.toString(),
      'http://backend.test/api/v1/ai/chat',
    );
    final body = jsonDecode(client.lastBody!) as Map<String, dynamic>;
    expect(body['studentMessage'], 'Explain current.');
    expect(body['conversationHistory'], [
      {'role': 'user', 'content': 'Hello'},
      {'role': 'assistant', 'content': 'Hi'},
    ]);
    expect(body['grade'], '9th Grade');
    expect(body['conceptId'], '9|Science|Electricity|SIUnitsOfCurrent');
    expect(body['learningDnaContext'], {'mastery': 'developing'});
  });

  test('parses the exact successful backend response shape', () async {
    final provider = KaEduBackendProvider(
      baseUrl: 'http://backend.test',
      client: FakeHttpClient(
        http.Response(
          jsonEncode({
            'data': {
              'content': 'The SI unit of electric current is the ampere (A).',
              'provider': 'openai-compatible',
            },
          }),
          200,
        ),
      ),
    );
    final response = await provider.complete(request);
    expect(
      response.content,
      'The SI unit of electric current is the ampere (A).',
    );
    expect(response.providerName, 'openai-compatible');
  });

  test('converts HTTP errors to safe provider errors', () async {
    final provider = KaEduBackendProvider(
      baseUrl: 'http://backend.test',
      client: FakeHttpClient(http.Response('private backend details', 502)),
    );
    expect(
      () => provider.complete(request),
      throwsA(
        predicate<AiProviderException>(
          (error) =>
              error.toString().contains('HTTP 502') &&
              !error.toString().contains('private backend details'),
        ),
      ),
    );
  });

  test('handles timeout without exposing internals', () async {
    final provider = KaEduBackendProvider(
      baseUrl: 'http://backend.test',
      timeout: const Duration(milliseconds: 1),
      client: DelayedHttpClient(const Duration(milliseconds: 30)),
    );
    expect(
      () => provider.complete(request),
      throwsA(
        predicate<AiProviderException>(
          (error) => error.toString().contains('timed out'),
        ),
      ),
    );
  });

  test('handles malformed and empty responses', () async {
    final malformed = KaEduBackendProvider(
      baseUrl: 'http://backend.test',
      client: FakeHttpClient(http.Response('not-json', 200)),
    );
    final empty = KaEduBackendProvider(
      baseUrl: 'http://backend.test',
      client: FakeHttpClient(
        http.Response(
          jsonEncode({
            'data': {'content': ' '},
          }),
          200,
        ),
      ),
    );
    expect(
      () => malformed.complete(request),
      throwsA(isA<AiProviderException>()),
    );
    expect(() => empty.complete(request), throwsA(isA<AiProviderException>()));
  });

  test('backend request contains no API key or authorization header', () async {
    final client = FakeHttpClient(
      http.Response(
        jsonEncode({
          'data': {'content': 'Answer'},
        }),
        200,
      ),
    );
    final provider = KaEduBackendProvider(
      baseUrl: 'http://backend.test',
      client: client,
    );
    await provider.complete(request);
    expect(client.lastRequest?.headers.containsKey('authorization'), isFalse);
    expect(client.lastBody, isNot(contains('apiKey')));
    expect(client.lastBody, isNot(contains('Authorization')));
  });
}

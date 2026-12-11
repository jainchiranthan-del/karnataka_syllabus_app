import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:karnataka_syllabus_app/models/ai_tutor_request.dart';
import 'package:karnataka_syllabus_app/models/ai_tutor_response.dart';
import 'package:karnataka_syllabus_app/services/ai_tutor_service.dart';
import 'package:karnataka_syllabus_app/services/ai_provider.dart';
import 'package:karnataka_syllabus_app/services/kaedu_backend_provider.dart';
import 'package:karnataka_syllabus_app/services/openai_compatible_provider.dart';
import 'fake_http_client.dart';
import 'fakes.dart';

void main() {
  test('AiTutorService defaults to the KAEdu backend provider', () {
    expect(AiTutorService().provider, isA<KaEduBackendProvider>());
  });

  test('request construction preserves context and history order', () {
    const request = AiTutorRequest(
      studentMessage: 'Explain photosynthesis.',
      conversationHistory: [
        AiTutorMessage(role: 'user', content: 'Hello'),
        AiTutorMessage(role: 'assistant', content: 'Hi'),
      ],
      grade: '6th Grade',
      subject: 'Science',
      chapter: 'Plants',
      conceptId: '6|Science|Plants|Photosynthesis',
      language: 'English',
    );
    expect(request.providerMessages.map((item) => item.content), [
      'Hello',
      'Hi',
      'Explain photosynthesis.',
    ]);
    expect(request.grade, '6th Grade');
    expect(request.conceptId, '6|Science|Plants|Photosynthesis');
  });

  test('OpenAI-compatible provider parses assistant message content', () async {
    final client = FakeHttpClient(
      http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': '  Answer  '},
            },
          ],
        }),
        200,
      ),
    );
    final provider = OpenAiCompatibleProvider(
      endpoint: Uri.parse('https://example.test/v1/chat/completions'),
      apiKey: 'test-key',
      client: client,
    );
    final response = await provider.complete(
      const AiTutorRequest(studentMessage: 'Question'),
    );
    expect(response.content, 'Answer');
    expect(response.providerName, 'openai-compatible');
    expect(jsonDecode(client.lastBody!)['messages'], [
      {'role': 'user', 'content': 'Question'},
    ]);
  });

  test('provider parses completion text response', () async {
    final provider = OpenAiCompatibleProvider(
      endpoint: Uri.parse('https://example.test/v1/completions'),
      apiKey: 'test-key',
      client: FakeHttpClient(
        http.Response(
          jsonEncode({
            'choices': [
              {'text': 'Completion'},
            ],
          }),
          200,
        ),
      ),
    );
    final response = await provider.complete(
      const AiTutorRequest(studentMessage: 'Question'),
    );
    expect(response.content, 'Completion');
  });

  test('empty provider response fails clearly', () async {
    final provider = OpenAiCompatibleProvider(
      endpoint: Uri.parse('https://example.test'),
      apiKey: 'test-key',
      client: FakeHttpClient(
        http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': ' '},
              },
            ],
          }),
          200,
        ),
      ),
    );
    expect(
      () => provider.complete(const AiTutorRequest(studentMessage: 'Question')),
      throwsA(isA<AiProviderException>()),
    );
  });

  test('missing API key fails without exposing a secret', () async {
    const secret = 'super-secret-key';
    final provider = OpenAiCompatibleProvider(
      endpoint: Uri.parse('https://example.test'),
      apiKey: '',
    );
    try {
      await provider.complete(const AiTutorRequest(studentMessage: 'Question'));
      fail('Expected provider error');
    } catch (error) {
      expect(error.toString(), isNot(contains(secret)));
      expect(error.toString(), contains('not configured'));
    }
  });

  test(
    'HTTP failure is sanitized and does not include response body',
    () async {
      final provider = OpenAiCompatibleProvider(
        endpoint: Uri.parse('https://example.test'),
        apiKey: 'test-key',
        client: FakeHttpClient(http.Response('private-provider-body', 500)),
      );
      try {
        await provider.complete(
          const AiTutorRequest(studentMessage: 'Question'),
        );
        fail('Expected provider error');
      } catch (error) {
        expect(error.toString(), contains('HTTP 500'));
        expect(error.toString(), isNot(contains('private-provider-body')));
        expect(error.toString(), isNot(contains('test-key')));
      }
    },
  );

  test('invalid JSON response is handled as provider failure', () async {
    final provider = OpenAiCompatibleProvider(
      endpoint: Uri.parse('https://example.test'),
      apiKey: 'test-key',
      client: FakeHttpClient(http.Response('not-json', 200)),
    );
    expect(
      () => provider.complete(const AiTutorRequest(studentMessage: 'Question')),
      throwsA(isA<AiProviderException>()),
    );
  });

  test('AiTutorService delegates to provider and returns response', () async {
    final provider = FakeAiProvider(
      const AiTutorResponse(content: 'Tutor answer', providerName: 'fake'),
    );
    final service = AiTutorService(provider: provider);
    final response = await service.send(
      const AiTutorRequest(studentMessage: 'Question'),
    );
    expect(response.content, 'Tutor answer');
    expect(provider.lastRequest?.studentMessage, 'Question');
  });

  test(
    'AiTutorService exposes backend failure without a local fallback',
    () async {
      final provider = FakeAiProvider(
        const AiTutorResponse(content: 'unused', providerName: 'fake'),
      )..error = const AiProviderException('network failed');
      expect(
        () => AiTutorService(
          provider: provider,
        ).send(const AiTutorRequest(studentMessage: 'Question')),
        throwsA(isA<AiProviderException>()),
      );
    },
  );

  test('AiTutorService exposes failure when no fallback exists', () async {
    final provider = FakeAiProvider(
      const AiTutorResponse(content: 'unused', providerName: 'fake'),
    )..error = const AiProviderException('network failed');
    expect(
      () => AiTutorService(
        provider: provider,
      ).send(const AiTutorRequest(studentMessage: 'Question')),
      throwsA(isA<AiProviderException>()),
    );
  });
}

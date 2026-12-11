import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:karnataka_syllabus_app/services/auth_service.dart';

class SequenceClient extends http.BaseClient {
  final List<http.Response> responses;
  final List<http.BaseRequest> requests = [];

  SequenceClient(this.responses);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final response = responses.removeAt(0);
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

class FailingClient extends http.BaseClient {
  final Object error;

  FailingClient(this.error);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw error;
  }
}

Map<String, dynamic> studentJson() => {
  'id': 'student-1',
  'name': 'Ananya Rao',
  'email': 'ananya@example.com',
  'grade': 'Class 9',
  'createdAt': '2026-09-06T00:00:00.000Z',
};

void main() {
  test('signup validation rejects invalid input before HTTP', () async {
    final client = SequenceClient([]);
    final service = AuthService(
      client: client,
      tokenStore: MemoryAuthTokenStore(),
    );
    expect(
      () => service.signup(
        name: '',
        email: 'bad',
        password: 'short',
        grade: 'Class 5',
      ),
      throwsA(isA<AuthServiceException>()),
    );
    expect(client.requests, isEmpty);
  });

  test('signup uses the configured URL and expected JSON payload', () async {
    final client = SequenceClient([
      http.Response(
        jsonEncode({
          'data': {'token': 'session-token', 'student': studentJson()},
        }),
        201,
      ),
    ]);
    final service = AuthService(
      baseUrl: 'https://kaedu.example',
      client: client,
      tokenStore: MemoryAuthTokenStore(),
    );

    await service.signup(
      name: ' Ananya Rao ',
      email: ' ananya@example.com ',
      password: 'temporary-password-123',
      grade: ' Class 9 ',
    );

    final request = client.requests.single as http.Request;
    expect(request.url.toString(), 'https://kaedu.example/api/v1/auth/signup');
    expect(jsonDecode(request.body), {
      'name': 'Ananya Rao',
      'email': 'ananya@example.com',
      'password': 'temporary-password-123',
      'grade': 'Class 9',
    });
    expect(request.headers['content-type'], startsWith('application/json'));
  });

  test(
    'signup keeps backend 503 responses distinct from connection errors',
    () async {
      final service = AuthService(
        client: SequenceClient([
          http.Response(
            jsonEncode({'error': 'Authentication is not configured.'}),
            503,
          ),
        ]),
        tokenStore: MemoryAuthTokenStore(),
      );

      expect(
        () => service.signup(
          name: 'Ananya Rao',
          email: 'ananya@example.com',
          password: 'temporary-password-123',
          grade: 'Class 9',
        ),
        throwsA(
          predicate<AuthServiceException>(
            (error) => error.message == 'Authentication is not configured.',
          ),
        ),
      );
    },
  );

  test('signup reports an unstructured 503 as temporary unavailability', () {
    final service = AuthService(
      client: SequenceClient([http.Response('upstream unavailable', 503)]),
      tokenStore: MemoryAuthTokenStore(),
    );

    expect(
      () => service.signup(
        name: 'Ananya Rao',
        email: 'ananya@example.com',
        password: 'temporary-password-123',
        grade: 'Class 9',
      ),
      throwsA(
        predicate<AuthServiceException>(
          (error) => error.message.contains('temporarily unavailable'),
        ),
      ),
    );
  });

  test('signup reports network and timeout failures separately', () async {
    AuthService serviceWithError(Object error) => AuthService(
      client: FailingClient(error),
      tokenStore: MemoryAuthTokenStore(),
    );

    Future<void> signup(AuthService service) => service.signup(
      name: 'Ananya Rao',
      email: 'ananya@example.com',
      password: 'temporary-password-123',
      grade: 'Class 9',
    );

    await expectLater(
      signup(serviceWithError(http.ClientException('Failed to fetch'))),
      throwsA(
        predicate<AuthServiceException>(
          (error) => error.message.contains('Could not reach KAEdu'),
        ),
      ),
    );
    await expectLater(
      signup(serviceWithError(TimeoutException('timed out'))),
      throwsA(
        predicate<AuthServiceException>(
          (error) => error.message.contains('timed out'),
        ),
      ),
    );
  });

  test('login stores the session and authenticated student', () async {
    final store = MemoryAuthTokenStore();
    final client = SequenceClient([
      http.Response(
        jsonEncode({
          'data': {'token': 'session-token', 'student': studentJson()},
        }),
        200,
      ),
    ]);
    final service = AuthService(client: client, tokenStore: store);
    await service.login(email: 'ananya@example.com', password: 'password123');
    expect(service.state, AuthState.signedIn);
    expect(service.currentUser?.name, 'Ananya Rao');
    expect(await store.read(), 'session-token');
    expect(
      client.requests.single.headers['content-type'],
      startsWith('application/json'),
    );
  });

  test('invalid credentials are surfaced safely', () async {
    final service = AuthService(
      client: SequenceClient([
        http.Response(jsonEncode({'error': 'Invalid email or password.'}), 401),
      ]),
      tokenStore: MemoryAuthTokenStore(),
    );
    expect(
      () => service.login(
        email: 'ananya@example.com',
        password: 'wrong-password',
      ),
      throwsA(
        predicate<AuthServiceException>(
          (error) => error.message == 'Invalid email or password.',
        ),
      ),
    );
  });

  test('session restoration loads /me and logout clears it', () async {
    final store = MemoryAuthTokenStore()..value = 'existing-token';
    final client = SequenceClient([
      http.Response(jsonEncode({'data': studentJson()}), 200),
      http.Response('', 204),
    ]);
    final service = AuthService(client: client, tokenStore: store);
    await service.restoreSession();
    expect(service.state, AuthState.signedIn);
    expect(service.currentUser?.email, 'ananya@example.com');
    expect(
      client.requests.first.headers['authorization'],
      'Bearer existing-token',
    );
    await service.logout();
    expect(service.state, AuthState.signedOut);
    expect(await store.read(), isNull);
  });

  test('malformed auth response is rejected', () async {
    final service = AuthService(
      client: SequenceClient([
        http.Response(jsonEncode({'data': {}}), 200),
      ]),
      tokenStore: MemoryAuthTokenStore(),
    );
    expect(
      () => service.login(email: 'ananya@example.com', password: 'password123'),
      throwsA(isA<AuthServiceException>()),
    );
  });
}

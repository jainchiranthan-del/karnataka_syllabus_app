import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/auth_user.dart';
import 'kaedu_backend_config.dart';

class AuthServiceException implements Exception {
  final String message;
  const AuthServiceException(this.message);

  @override
  String toString() => message;
}

enum AuthState { loading, signedOut, signedIn }

abstract interface class AuthTokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureAuthTokenStore implements AuthTokenStore {
  const SecureAuthTokenStore();
  static const _key = 'kaedu_auth_session_token';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class MemoryAuthTokenStore implements AuthTokenStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> clear() async => value = null;
}

class AuthService extends ChangeNotifier {
  static final AuthService instance = AuthService._();
  static const _requestTimeout = Duration(seconds: 20);

  final String baseUrl;
  final http.Client client;
  final AuthTokenStore tokenStore;
  AuthState state = AuthState.loading;
  AuthUser? currentUser;
  String? _sessionToken;
  bool _restored = false;

  AuthService({
    String? baseUrl,
    http.Client? client,
    AuthTokenStore? tokenStore,
  }) : baseUrl = baseUrl ?? KaEduBackendConfig.baseUrl,
       client = client ?? http.Client(),
       tokenStore = tokenStore ?? const SecureAuthTokenStore();

  AuthService._() : this();

  bool get isSignedIn => state == AuthState.signedIn && currentUser != null;
  String? get sessionToken => _sessionToken;

  Future<void> restoreSession() async {
    if (_restored) return;
    _restored = true;
    try {
      final token = await tokenStore.read();
      if (token == null || token.trim().isEmpty) {
        state = AuthState.signedOut;
        notifyListeners();
        return;
      }
      final response = await _request('GET', '/api/v1/auth/me', token: token);
      if (response.statusCode != 200) {
        await tokenStore.clear();
        state = AuthState.signedOut;
        notifyListeners();
        return;
      }
      currentUser = _parseUser(response);
      _sessionToken = token;
      state = AuthState.signedIn;
    } catch (_) {
      await tokenStore.clear();
      state = AuthState.signedOut;
    }
    notifyListeners();
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
    required String grade,
  }) async {
    _validateSignup(name, email, password, grade);
    final response = await _request(
      'POST',
      '/api/v1/auth/signup',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'grade': grade.trim(),
      },
    );
    await _acceptSession(response, expectedStatus: 201);
  }

  Future<void> login({required String email, required String password}) async {
    if (!_validEmail(email))
      throw const AuthServiceException('Enter a valid email address.');
    if (password.isEmpty)
      throw const AuthServiceException('Password is required.');
    final response = await _request(
      'POST',
      '/api/v1/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    await _acceptSession(response, expectedStatus: 200);
  }

  Future<void> logout() async {
    final token = _sessionToken;
    try {
      if (token != null)
        await _request('POST', '/api/v1/auth/logout', token: token);
    } finally {
      await tokenStore.clear();
      _sessionToken = null;
      currentUser = null;
      state = AuthState.signedOut;
      notifyListeners();
    }
  }

  Future<http.Response> _request(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}$path');
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (token != null) headers['Authorization'] = 'Bearer $token';
      final encoded = body == null ? null : jsonEncode(body);
      return method == 'GET'
          ? await client.get(uri, headers: headers).timeout(_requestTimeout)
          : await client
                .post(uri, headers: headers, body: encoded)
                .timeout(_requestTimeout);
    } on TimeoutException {
      throw const AuthServiceException(
        'The request to KAEdu timed out. Please try again.',
      );
    } on http.ClientException {
      throw const AuthServiceException(
        'Could not reach KAEdu. Check your connection and try again.',
      );
    }
  }

  Future<void> _acceptSession(
    http.Response response, {
    required int expectedStatus,
  }) async {
    if (response.statusCode != expectedStatus)
      throw AuthServiceException(_errorMessage(response));
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final data = decoded['data'];
      if (data is! Map ||
          data['token'] is! String ||
          (data['token'] as String).isEmpty ||
          data['student'] is! Map)
        throw const FormatException();
      currentUser = AuthUser.fromJson(
        Map<String, dynamic>.from(data['student'] as Map),
      );
      _sessionToken = data['token'] as String;
      await tokenStore.write(_sessionToken!);
      state = AuthState.signedIn;
      notifyListeners();
    } catch (_) {
      throw const AuthServiceException(
        'Authentication service returned an invalid response.',
      );
    }
  }

  AuthUser _parseUser(http.Response response) {
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return AuthUser.fromJson(
        Map<String, dynamic>.from(decoded['data'] as Map),
      );
    } catch (_) {
      throw const AuthServiceException(
        'Authentication service returned an invalid response.',
      );
    }
  }

  String _errorMessage(http.Response response) {
    try {
      final error =
          (jsonDecode(response.body) as Map<String, dynamic>)['error'];
      if (error is String && error.isNotEmpty) return error;
    } catch (_) {}
    if (response.statusCode == 503) {
      return 'Authentication service is temporarily unavailable. Please try again later.';
    }
    return 'Authentication request failed. Please try again.';
  }

  static void _validateSignup(
    String name,
    String email,
    String password,
    String grade,
  ) {
    if (name.trim().isEmpty)
      throw const AuthServiceException('Name is required.');
    if (!_validEmail(email))
      throw const AuthServiceException('Enter a valid email address.');
    if (password.length < 8)
      throw const AuthServiceException(
        'Password must be at least 8 characters.',
      );
    if (!RegExp(
      r'^(Class\s*)?(6|7|8|9|10)(st|th|nd|rd)?(\s*Grade)?$',
      caseSensitive: false,
    ).hasMatch(grade.trim()))
      throw const AuthServiceException(
        'Choose a grade from Class 6 to Class 10.',
      );
  }

  static bool _validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());
}

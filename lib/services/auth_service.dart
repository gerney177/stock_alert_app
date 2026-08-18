import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthSession {
  const AuthSession({required this.userId, required this.email});

  final int userId;
  final String email;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

class AuthService {
  AuthService._();

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'stock_advice_access_token';
  static const _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static Future<AuthSession> signUp({
    required String email,
    required String password,
  }) =>
      _authenticate('/api/v1/auth/signup', email, password);

  static Future<AuthSession> login({
    required String email,
    required String password,
  }) =>
      _authenticate('/api/v1/auth/login', email, password);

  static Future<AuthSession> _authenticate(
    String path,
    String email,
    String password,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 12));
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          payload['success'] != true) {
        throw AuthException(_messageForCode(payload['code'] as String?));
      }
      final data = payload['data'] as Map<String, dynamic>;
      await _storage.write(
          key: _tokenKey, value: data['accessToken'] as String);
      return AuthSession(
        userId: data['userId'] as int,
        email: data['email'] as String,
      );
    } on AuthException {
      rethrow;
    } on Exception {
      throw const AuthException(
          'Unable to connect to the server. Try again shortly.');
    }
  }

  static Future<String?> accessToken() => _storage.read(key: _tokenKey);

  static Future<void> signOut() => _storage.delete(key: _tokenKey);

  static String _messageForCode(String? code) {
    switch (code) {
      case 'EMAIL_ALREADY_REGISTERED':
        return 'This email is already registered.';
      case 'INVALID_CREDENTIALS':
        return 'Incorrect email or password.';
      case 'INVALID_INPUT':
        return 'Check your email and password.';
      default:
        return 'Unable to process the request. Try again shortly.';
    }
  }
}

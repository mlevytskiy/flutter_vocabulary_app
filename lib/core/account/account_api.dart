import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/vocab_api_config.dart';
import 'account.dart';

/// Why an account call failed: the Worker's `code`, or `network`.
class AccountApiException implements Exception {
  const AccountApiException(this.code, {this.suggestions = const []});

  final String code;

  /// Free usernames close to the taken one (`username_taken`).
  final List<String> suggestions;

  /// What the person reads, in the app's words.
  String get message => switch (code) {
        'bad_email' => 'Enter a valid email address.',
        'weak_password' => 'Enter a password.',
        'bad_username' => 'Use 3 to 30 letters, digits, dots or underscores, starting with a letter or digit.',
        'username_taken' => 'This username is taken. Pick one of the free ones below or try another.',
        'bad_role' => 'Choose whether you learn or teach.',
        'email_in_use' =>
          'This email already has an account. Sign in with its password, then connect Google on the Account page.',
        'bad_credentials' => 'Wrong email, username or password.',
        'use_google' => 'This account signs in with Google. Use the Google button.',
        'bad_google_token' => 'Google could not confirm your account. Try again.',
        'google_in_use' => 'This Google account is already used by another account.',
        'no_password' => 'This account signs in only with Google, so Google stays connected.',
        'not_signed_in' => 'You were signed out. Sign in again.',
        'google_not_set_up' => 'Google sign-in is not set up in this build yet.',
        _ => 'No connection to the server. Check the internet and try again.',
      };

  @override
  String toString() => 'AccountApiException($code)';
}

/// A sign-in: the token to keep and the account.
typedef SignedIn = ({String token, Account account});

/// Whether a username is free, and free ones close to it when not.
typedef UsernameCheck = ({bool available, List<String> suggestions});

/// What Google sign-in answered: signed in, or the Worker needs a role
/// before it makes a new account.
sealed class GoogleAnswer {
  const GoogleAnswer();
}

class GoogleSignedIn extends GoogleAnswer {
  const GoogleSignedIn(this.result);
  final SignedIn result;
}

class GoogleNeedsRole extends GoogleAnswer {
  const GoogleNeedsRole({required this.email, required this.name});
  final String email;
  final String name;
}

/// The Worker's `/auth/*` routes (account-login). Throws
/// [AccountApiException] on any failure.
class AccountApi {
  AccountApi({http.Client? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  /// [email] is optional (owner, 2026-11-30); a taken [username] throws
  /// `username_taken` with free [AccountApiException.suggestions].
  Future<SignedIn> register({
    required String username,
    String? email,
    required String password,
    required AccountRole role,
  }) async =>
      _signedIn(await _post('/auth/register', {
        'username': username,
        if (email != null && email.isNotEmpty) 'email': email,
        'password': password,
        'role': role.name,
      }));

  /// [login] is an email or a username.
  Future<SignedIn> login({required String login, required String password}) async =>
      _signedIn(await _post('/auth/login', {'login': login, 'password': password}));

  Future<UsernameCheck> checkUsername(String username) async {
    final body = await _post('/auth/username', {'username': username});
    return (
      available: body['available'] == true,
      suggestions: _strings(body['suggestions']),
    );
  }

  static List<String> _strings(Object? v) =>
      v is List ? [for (final s in v) if (s is String) s] : const [];

  Future<GoogleAnswer> google(String idToken, {AccountRole? role}) async {
    final body = await _post('/auth/google', {'idToken': idToken, if (role != null) 'role': role.name});
    if (body['needsRole'] == true) {
      return GoogleNeedsRole(
          email: body['email'] as String? ?? '', name: body['name'] as String? ?? '');
    }
    return GoogleSignedIn(_signedIn(body));
  }

  Future<Account> linkGoogle(String token, String idToken) async =>
      _account(await _post('/auth/google/link', {'idToken': idToken}, token: token));

  Future<Account> unlinkGoogle(String token) async =>
      _account(await _post('/auth/google/unlink', {}, token: token));

  Future<Account> me(String token) async => _account(await _send(
      () => _client.get(Uri.parse('${VocabApiConfig.baseUrl}/auth/me'),
          headers: _headers(token))));

  Future<Account> setRole(String token, AccountRole role) async =>
      _account(await _post('/auth/role', {'role': role.name}, token: token));

  Future<void> logout(String token) async {
    await _post('/auth/logout', {}, token: token);
  }

  /// Deletes the account and its sign-ins on the server, for good.
  Future<void> deleteAccount(String token) async {
    await _post('/auth/delete', {}, token: token);
  }

  Map<String, String> _headers(String? token) => {
        'content-type': 'application/json; charset=utf-8',
        'x-app-secret': VocabApiConfig.appSecret,
        if (token != null) 'authorization': 'Bearer $token',
      };

  Future<Map<String, Object?>> _post(String path, Map<String, Object?> body,
          {String? token}) =>
      _send(() => _client.post(Uri.parse('${VocabApiConfig.baseUrl}$path'),
          headers: _headers(token), body: jsonEncode(body)));

  Future<Map<String, Object?>> _send(Future<http.Response> Function() call) async {
    http.Response response;
    try {
      response = await call().timeout(timeout);
    } catch (_) {
      throw const AccountApiException('network');
    }
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const AccountApiException('network');
    }
    if (decoded is! Map<String, Object?>) throw const AccountApiException('network');
    if (response.statusCode != 200) {
      throw AccountApiException(decoded['code'] as String? ?? 'network',
          suggestions: _strings(decoded['suggestions']));
    }
    return decoded;
  }

  SignedIn _signedIn(Map<String, Object?> body) {
    final token = body['token'];
    if (token is! String || token.isEmpty) throw const AccountApiException('network');
    return (token: token, account: _account(body));
  }

  Account _account(Map<String, Object?> body) =>
      Account.fromJson(body['user']) ?? (throw const AccountApiException('network'));
}

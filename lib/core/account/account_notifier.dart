import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers.dart';
import 'account.dart';
import 'account_api.dart';

part 'account_notifier.g.dart';

/// The outcome of "Continue with Google".
enum GoogleSignInOutcome { signedIn, needsRole, cancelled }

/// The signed-in account, or null (account-login, owner 2026-11-30). The
/// token and the last known account are kept in the preferences; on launch
/// the stored account shows at once and is then refreshed from the Worker
/// (a refused token signs out; no connection keeps the stored one).
///
/// Every action throws [AccountApiException] for the screen to show.
@Riverpod(keepAlive: true)
class AccountNotifier extends _$AccountNotifier {
  static const tokenKey = 'account_token';
  static const accountKey = 'account_cached';

  String? _token;

  /// A Google ID token waiting for the role (Google said "new person").
  String? _pendingGoogleToken;

  AccountApi get _api => ref.read(accountApiProvider);

  @override
  Future<Account?> build() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(tokenKey);
    if (_token == null) return null;
    Account? cached;
    try {
      cached = Account.fromJson(jsonDecode(prefs.getString(accountKey) ?? ''));
    } catch (_) {}
    unawaited(_refresh());
    return cached;
  }

  Future<void> _refresh() async {
    final token = _token;
    if (token == null) return;
    try {
      final account = await _api.me(token);
      if (_token == token) await _keep(token, account);
    } on AccountApiException catch (e) {
      if (e.code == 'not_signed_in' && _token == token) await _forget();
    }
  }

  /// [login] is an email or a username.
  Future<void> signIn({required String login, required String password}) async {
    final r = await _api.login(login: login.trim(), password: password);
    await _keep(r.token, r.account);
  }

  /// [email] is optional (owner, 2026-11-30).
  Future<void> register({
    required String username,
    String? email,
    required String password,
    required AccountRole role,
  }) async {
    final r = await _api.register(
        username: username.trim(), email: email?.trim(), password: password, role: role);
    await _keep(r.token, r.account);
  }

  /// Google sign-in. With [role] (the Create account page) a new person gets
  /// an account at once; without, [GoogleSignInOutcome.needsRole] asks the
  /// screen for one and [finishGoogle] completes it.
  Future<GoogleSignInOutcome> signInWithGoogle({AccountRole? role}) async {
    final idToken = await ref.read(googleIdTokenSourceProvider).idToken();
    if (idToken == null) return GoogleSignInOutcome.cancelled;
    final answer = await _api.google(idToken, role: role);
    switch (answer) {
      case GoogleSignedIn(:final result):
        await _keep(result.token, result.account);
        return GoogleSignInOutcome.signedIn;
      case GoogleNeedsRole():
        _pendingGoogleToken = idToken;
        return GoogleSignInOutcome.needsRole;
    }
  }

  Future<void> finishGoogle(AccountRole role) async {
    final idToken = _pendingGoogleToken;
    if (idToken == null) throw const AccountApiException('bad_google_token');
    final answer = await _api.google(idToken, role: role);
    _pendingGoogleToken = null;
    if (answer is! GoogleSignedIn) throw const AccountApiException('bad_google_token');
    await _keep(answer.result.token, answer.result.account);
  }

  /// Connects a Google account to the signed-in account. False: cancelled.
  Future<bool> connectGoogle() async {
    final token = _requireToken();
    final idToken = await ref.read(googleIdTokenSourceProvider).idToken();
    if (idToken == null) return false;
    await _keep(token, await _api.linkGoogle(token, idToken));
    return true;
  }

  Future<void> disconnectGoogle() async {
    final token = _requireToken();
    await _keep(token, await _api.unlinkGoogle(token));
    await ref.read(googleIdTokenSourceProvider).signOut();
  }

  Future<void> setRole(AccountRole role) async {
    final token = _requireToken();
    await _keep(token, await _api.setRole(token, role));
  }

  /// Signs out on this phone; the server forgets the token when it can.
  Future<void> signOut() async {
    final token = _token;
    await _forget();
    await ref.read(googleIdTokenSourceProvider).signOut();
    if (token != null) {
      try {
        await _api.logout(token);
      } on AccountApiException catch (e) {
        debugPrint('[account] logout not sent: ${e.code}');
      }
    }
  }

  /// Deletes the account on the server (owner, 2026-11-30). Throws, and
  /// changes nothing, when the server did not confirm. The account still
  /// shows until [finishDeletedAccount], so the page can first ask about
  /// this phone's data.
  Future<void> deleteAccountOnServer() async {
    await _api.deleteAccount(_requireToken());
  }

  /// Signs out here after [deleteAccountOnServer].
  Future<void> finishDeletedAccount() async {
    await _forget();
    await ref.read(googleIdTokenSourceProvider).signOut();
  }

  String _requireToken() => _token ?? (throw const AccountApiException('not_signed_in'));

  Future<void> _keep(String token, Account account) async {
    _token = token;
    state = AsyncData(account);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
    await prefs.setString(accountKey, jsonEncode(account.toJson()));
  }

  Future<void> _forget() async {
    _token = null;
    _pendingGoogleToken = null;
    state = const AsyncData(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
    await prefs.remove(accountKey);
  }
}

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../config/vocab_api_config.dart';
import 'account_api.dart';

/// Accounts exist only in the phone app (account-login, owner 2026-11-30):
/// not on the shared web page, not on desktop builds.
bool get accountsSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Gets a Google ID token for the Worker to check. Tests pass a fake.
abstract class GoogleIdTokenSource {
  /// The ID token, or null when the person closed Google's sheet.
  /// Throws [AccountApiException] (`google_not_set_up`, `bad_google_token`).
  Future<String?> idToken();

  /// Forgets the Google account picked on this phone, so the next sign-in
  /// asks again.
  Future<void> signOut();
}

/// [GoogleIdTokenSource] on the google_sign_in plugin. The Web client id is
/// the audience the Worker checks (`GOOGLE_CLIENT_IDS`); iOS also needs its
/// own client id. Both are constants in `vocab_api_config.dart`.
class PluginGoogleIdTokenSource implements GoogleIdTokenSource {
  Future<void>? _init;

  Future<void> _ready() => _init ??= GoogleSignIn.instance.initialize(
        clientId: defaultTargetPlatform == TargetPlatform.iOS &&
                VocabApiConfig.googleIosClientId.isNotEmpty
            ? VocabApiConfig.googleIosClientId
            : null,
        serverClientId: VocabApiConfig.googleWebClientId,
      );

  @override
  Future<String?> idToken() async {
    if (!accountsSupported || VocabApiConfig.googleWebClientId.isEmpty) {
      throw const AccountApiException('google_not_set_up');
    }
    try {
      await _ready();
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const AccountApiException('bad_google_token');
      return token;
    } on GoogleSignInException catch (e) {
      debugPrint('[account] google sign-in: ${e.code} ${e.description}');
      return switch (e.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted =>
          null,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          throw const AccountApiException('google_not_set_up'),
        _ => throw const AccountApiException('bad_google_token'),
      };
    }
  }

  @override
  Future<void> signOut() async {
    if (_init == null) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('[account] google sign-out: $e');
    }
  }
}

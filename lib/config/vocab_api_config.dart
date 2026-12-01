// Copy this file to vocab_api_config.dart (same folder) and fill in your own
// values. vocab_api_config.dart is gitignored — never commit it.

class VocabApiConfig {
  // The Cloudflare Worker URL from `vocab-photo-api`, e.g.
  // https://vocab-photo-api.yoursubdomain.workers.dev
  static const String baseUrl = 'https://vocab-photo-api.vocabphotoapi.workers.dev';

  // Must match the APP_SHARED_SECRET you set via:
  // npx wrangler secret put APP_SHARED_SECRET
  static const String appSecret = 'secret';

  // Google sign-in (account-login, owner 2026-11-30). Leave empty until the
  // OAuth clients exist; the Google buttons then say it is not set up.
  // The Web client id: the app passes it as serverClientId and the Worker
  // accepts its tokens (`wrangler secret put GOOGLE_CLIENT_IDS`).
  static const String googleWebClientId =
      '305075523525-dn4f30it0gn7fvrhg6fd120mb565j8au.apps.googleusercontent.com';
  // The iOS client id (its reversed form also goes into ios/Runner/Info.plist).
  static const String googleIosClientId =
      '305075523525-kk1m9ctq8hlravtlfen8rbknn78a28kd.apps.googleusercontent.com';
}

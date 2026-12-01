# Account login: what the owner sets up (account-login, 2026-11-30)

Email + password accounts, roles, sign out and delete account work as soon as the
Worker is deployed with migration `0014_accounts.sql`. Google sign-in needs the
steps below; until then the Google buttons say "Google sign-in is not set up in this
build yet."

## 1. Worker

```
cd vocab-photo-api
npx wrangler d1 migrations apply DB --remote      # creates users + auth_sessions
npx wrangler secret put GOOGLE_CLIENT_IDS         # the Web client id from step 2
npm run test:full && npx wrangler deploy
```

Undo the migration with `migrations/down/0014_accounts.sql`.

## 2. Google Cloud Console (APIs & Services → Credentials)

1. OAuth consent screen: app name, support email, scopes `email`, `profile`, `openid`.
2. Create an OAuth client of type **Web application**. Its client id is the
   *server client id*: put it in `GOOGLE_CLIENT_IDS` (Worker) and in
   `VocabApiConfig.googleWebClientId` (`lib/config/vocab_api_config.dart`).
3. Create an OAuth client of type **Android**: package `com.unique.androidvocabularyapp`
   and the SHA-1 of each signing key (debug: `cd android && ./gradlew signingReport`).
   Nothing from it goes into the code; Google matches the app by package + SHA-1.
4. Create an OAuth client of type **iOS** with the iOS bundle id `com.levytskiy.vocabularyapp`. Put its client id in
   `VocabApiConfig.googleIosClientId`, and add its *reversed* client id
   (`com.googleusercontent.apps.…`) as a URL scheme in `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array><string>com.googleusercontent.apps.REPLACE_ME</string></array>
  </dict>
</array>
```

## How it works

- Usernames + optional email (migration `0015_account_username.sql`): `POST /auth/username` checks a name and suggests free ones; register takes `{username, email?, password, role}`; login takes `{login}` = email or username.
- `POST /auth/register | login | google | google/link | google/unlink | role | logout | delete`,
  `GET /auth/me`, all behind the app secret (`vocab-photo-api/src/auth/routes.ts`).
  The app sends `Authorization: Bearer <token>`; the database keeps only the token's SHA-256.
  Passwords: PBKDF2-SHA256, 100 000 iterations.
- Google: the app gets an ID token from `google_sign_in`; the Worker checks it with Google's
  tokeninfo and checks the audience against `GOOGLE_CLIENT_IDS`.
- A Google sign-in with the email of an existing password account is refused
  (`email_in_use`): the person signs in with the password and taps **Connect** on the
  Account page. Accounts are never merged silently.
- Delete account removes the user row and every sign-in on every phone. Shared pages are
  not linked to accounts, so they stay until they expire. Then the app asks whether to also
  delete this phone's data (`NewUserTrial.eraseEverything` + restart).
- The token is in SharedPreferences (no secure-storage package; ask before adding one).

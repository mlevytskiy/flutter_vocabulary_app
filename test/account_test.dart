import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/account/account.dart';
import 'package:flutter_vocabulary_app/core/account/account_api.dart';
import 'package:flutter_vocabulary_app/core/account/account_notifier.dart';
import 'package:flutter_vocabulary_app/core/account/google_id_token.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/features/account/account_form_parts.dart';
import 'package:flutter_vocabulary_app/features/account/profile_view.dart';
import 'package:flutter_vocabulary_app/features/account/register_screen.dart';
import 'package:flutter_vocabulary_app/features/account/role_tiles.dart';
import 'package:flutter_vocabulary_app/features/account/sign_in_view.dart';
import 'package:flutter_vocabulary_app/features/account/username_field.dart';
import 'package:flutter_vocabulary_app/router/routes.dart';

/// A tiny Worker: the /auth/* routes over an in-memory user list.
class FakeAuthServer {
  final users = <Map<String, Object?>>[];
  final tokens = <String, Map<String, Object?>>{};
  final calls = <String>[];

  Map<String, Object?> _public(Map<String, Object?> u) => {
        'id': u['id'],
        'username': u['username'],
        'email': u['email'],
        'name': u['name'],
        'role': u['role'],
        'hasPassword': u['password'] != null,
        'google': {'connected': u['google'] != null, 'email': u['google']},
      };

  http.Response _ok(Object body) => http.Response(jsonEncode(body), 200);
  http.Response _err(int status, String code) =>
      http.Response(jsonEncode({'error': code, 'code': code}), status);

  http.Response _session(Map<String, Object?> u) {
    final token = 'tok${tokens.length}';
    tokens[token] = u;
    return _ok({'token': token, 'user': _public(u)});
  }

  bool _taken(String name) =>
      users.any((u) => (u['username'] as String).toLowerCase() == name.toLowerCase());
  List<String> _suggest(String name) =>
      [for (var n = 1; n < 20; n++) '$name$n'].where((c) => !_taken(c)).take(3).toList();

  late final client = MockClient((req) async {
    final path = req.url.path;
    calls.add(path);
    final body = req.body.isEmpty ? <String, Object?>{} : jsonDecode(req.body) as Map<String, Object?>;
    final auth = req.headers['authorization']?.replaceFirst('Bearer ', '');
    final me = tokens[auth];
    switch (path) {
      case '/auth/username':
        final taken = _taken(body['username'] as String);
        return _ok({'available': !taken, 'suggestions': taken ? _suggest(body['username'] as String) : []});
      case '/auth/register':
        if (body['email'] != null && users.any((u) => u['email'] == body['email'])) {
          return _err(409, 'email_in_use');
        }
        if (_taken(body['username'] as String)) {
          return http.Response(
              jsonEncode({'code': 'username_taken', 'suggestions': _suggest(body['username'] as String)}), 409);
        }
        final u = {...body, 'name': body['username'], 'id': 'u${users.length}', 'google': null};
        users.add(u);
        return _session(u);
      case '/auth/login':
        final login = (body['login'] as String).toLowerCase();
        final u = users
            .where((u) => u['email'] == login || (u['username'] as String).toLowerCase() == login)
            .firstOrNull;
        if (u == null || u['password'] != body['password']) return _err(401, 'bad_credentials');
        return _session(u);
      case '/auth/google':
        final email = (body['idToken'] as String).split(':').last;
        final linked = users.where((u) => u['google'] == email).firstOrNull;
        if (linked != null) return _session(linked);
        if (body['role'] == null) return _ok({'needsRole': true, 'email': email, 'name': 'G User'});
        final u = {'id': 'u${users.length}', 'username': 'guser', 'email': email, 'name': 'G User', 'role': body['role'], 'password': null, 'google': email};
        users.add(u);
        return _session(u);
      case '/auth/me':
        return me == null ? _err(401, 'not_signed_in') : _ok({'user': _public(me)});
      case '/auth/role':
        if (me == null) return _err(401, 'not_signed_in');
        me['role'] = body['role'];
        return _ok({'user': _public(me)});
      case '/auth/google/link':
        if (me == null) return _err(401, 'not_signed_in');
        me['google'] = (body['idToken'] as String).split(':').last;
        return _ok({'user': _public(me)});
      case '/auth/logout':
        tokens.remove(auth);
        return _ok({'ok': true});
      case '/auth/delete':
        if (me == null) return _err(401, 'not_signed_in');
        users.remove(me);
        tokens.removeWhere((_, u) => u == me);
        return _ok({'ok': true});
    }
    return _err(404, 'not_found');
  });
}

class FakeGoogle implements GoogleIdTokenSource {
  String? next = 'id:pick@gmail.com';
  int signOuts = 0;

  @override
  Future<String?> idToken() async => next;

  @override
  Future<void> signOut() async => signOuts++;
}

void main() {
  late FakeAuthServer server;
  late FakeGoogle google;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeAuthServer();
    google = FakeGoogle();
  });

  Future<ProviderContainer> pumpAccount(WidgetTester tester, {Future<void> Function()? erase}) async {
    // A phone-tall window, so the lazy list builds every field.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      accountApiProvider.overrideWithValue(AccountApi(client: server.client)),
      googleIdTokenSourceProvider.overrideWithValue(google),
    ]);
    addTearDown(container.dispose);
    final router = GoRouter(initialLocation: '/account', routes: [
      GoRoute(
        path: '/account',
        builder: (_, __) => Scaffold(
          body: Consumer(builder: (context, ref, _) {
            final a = ref.watch(accountProvider);
            return switch (a) {
              AsyncData(value: final acc?) => ProfileView(account: acc, eraseLocalData: erase),
              AsyncData() => const SignInView(),
              _ => const SizedBox(),
            };
          }),
        ),
        routes: [GoRoute(path: 'register', builder: (_, __) => const RegisterScreen())],
      ),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    return container;
  }

  /// Scrolls [finder] into view, then taps it and lets everything settle.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test('Account JSON round-trips and rejects junk', () {
    final a = Account.fromJson({
      'id': 'u1', 'username': 'ann', 'email': 'a@b.co', 'name': 'Ann', 'role': 'teacher', 'hasPassword': true,
      'google': {'connected': true, 'email': 'ann@gmail.com'},
    })!;
    expect(a.role, AccountRole.teacher);
    expect(a.googleConnected, isTrue);
    expect(Account.fromJson(a.toJson())!.googleEmail, 'ann@gmail.com');
    expect(Account.fromJson({'id': 'x'}), isNull);
    final noEmail = Account.fromJson(
        {'id': 'u2', 'username': 'bo', 'email': null, 'name': 'bo', 'role': 'student', 'hasPassword': true})!;
    expect(noEmail.email, isNull);
    expect(Account.fromJson(noEmail.toJson())!.username, 'bo');
    expect(Account.fromJson({'id': 'x', 'email': 'e', 'name': 'n', 'role': 'boss'}), isNull);
  });

  test('a dropped connection is a network error with a plain message', () async {
    final api = AccountApi(client: MockClient((_) async => throw http.ClientException('off')));
    await expectLater(api.login(login: 'a@b.co', password: 'x'),
        throwsA(isA<AccountApiException>().having((e) => e.code, 'code', 'network')));
    expect(const AccountApiException('network').message, contains('internet'));
  });

  testWidgets('wrong password shows why; the right one opens the account', (tester) async {
    server.users.add({'id': 'u0', 'username': 'ann', 'email': 'ann@b.co', 'name': 'Ann Lee', 'role': 'student', 'password': 'secret123', 'google': null});
    await pumpAccount(tester);
    await tester.enterText(find.byKey(SignInView.emailKey), 'ann@b.co');
    await tester.enterText(find.byKey(SignInView.passwordKey), 'nope');
    await tester.tap(find.byKey(SignInView.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email, username or password.'), findsOneWidget);

    await tester.enterText(find.byKey(SignInView.passwordKey), 'secret123');
    await tester.tap(find.byKey(SignInView.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Ann Lee'), findsOneWidget);
    expect(find.text('AL'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AccountNotifier.tokenKey), isNotNull);
  });

  testWidgets('Create account: role first, username, no email; closes on success', (tester) async {
    await pumpAccount(tester);
    await tapVisible(tester, find.byKey(SignInView.createKey));
    await tester.enterText(find.descendant(of: find.byKey(RegisterScreen.usernameKey), matching: find.byType(TextField)), 'olena');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('This username is free'), findsOneWidget);
    // The email is marked optional before anyone taps it.
    expect(find.descendant(of: find.byKey(RegisterScreen.emailKey), matching: find.byKey(OptionalTag.tagKey)),
        findsOneWidget);
    // Any password for now (owner, 2026-12-01): one character is enough.
    await tester.enterText(find.byKey(RegisterScreen.passwordKey), '1');
    await tapVisible(tester, find.byKey(RegisterScreen.submitKey));
    expect(find.text('Choose whether you learn or teach.'), findsOneWidget);

    await tapVisible(tester, find.byKey(RoleTiles.tileKey(AccountRole.teacher)));
    await tapVisible(tester, find.byKey(RegisterScreen.submitKey));
    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.text('@olena'), findsWidgets);
    expect(server.users.single['role'], 'teacher');
    expect(server.users.single.containsKey('email'), isFalse, reason: 'no email sent when left empty');
  });

  testWidgets('a taken username shows free ones with numbers; a tap fills it in', (tester) async {
    server.users.add({'id': 'u0', 'username': 'olena', 'email': null, 'name': 'olena', 'role': 'student', 'password': 'x', 'google': null});
    await pumpAccount(tester);
    await tapVisible(tester, find.byKey(SignInView.createKey));
    final usernameField =
        find.descendant(of: find.byKey(RegisterScreen.usernameKey), matching: find.byType(TextField));
    await tester.enterText(usernameField, 'OLENA');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Taken. Try one of these:'), findsOneWidget);
    expect(find.byKey(UsernameField.suggestionKey('OLENA1')), findsOneWidget);

    // The check's spinner runs right after the tap, so time moves by hand.
    await tester.ensureVisible(find.byKey(UsernameField.suggestionKey('OLENA2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(UsernameField.suggestionKey('OLENA2')));
    await tester.pump();
    expect(tester.widget<TextField>(usernameField).controller!.text, 'OLENA2');
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('This username is free'), findsOneWidget);

    await tapVisible(tester, find.byKey(RoleTiles.tileKey(AccountRole.student)));
    await tester.enterText(find.byKey(RegisterScreen.passwordKey), 'secret123');
    await tester.enterText(find.byKey(RegisterScreen.emailKey), 'o2@b.co');
    await tapVisible(tester, find.byKey(RegisterScreen.submitKey));
    expect(find.text('@OLENA2'), findsWidgets);
    expect(find.text('o2@b.co'), findsWidgets);
  });

  testWidgets('a name taken between the check and Create shows the suggestions', (tester) async {
    await pumpAccount(tester);
    await tapVisible(tester, find.byKey(SignInView.createKey));
    await tester.enterText(
        find.descendant(of: find.byKey(RegisterScreen.usernameKey), matching: find.byType(TextField)), 'max');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    server.users.add({'id': 'u9', 'username': 'max', 'email': null, 'name': 'max', 'role': 'student', 'password': 'x', 'google': null});
    await tapVisible(tester, find.byKey(RoleTiles.tileKey(AccountRole.student)));
    await tester.enterText(find.byKey(RegisterScreen.passwordKey), 'secret123');
    await tapVisible(tester, find.byKey(RegisterScreen.submitKey));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byKey(UsernameField.suggestionKey('max1')), findsOneWidget);
  });

  testWidgets('sign in with the username instead of the email', (tester) async {
    server.users.add({'id': 'u0', 'username': 'Ann', 'email': null, 'name': 'Ann', 'role': 'student', 'password': 'secret123', 'google': null});
    await pumpAccount(tester);
    await tester.enterText(find.byKey(SignInView.emailKey), 'ann');
    await tester.enterText(find.byKey(SignInView.passwordKey), 'secret123');
    await tester.tap(find.byKey(SignInView.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('@Ann'), findsWidgets);
  });

  testWidgets('Google for a new person asks the role, then signs in', (tester) async {
    await pumpAccount(tester);
    // The Google button spins under the sheet, so time passes by hand.
    Future<void> settle() => tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(GoogleButton.buttonKey));
    await settle();
    await settle();
    expect(find.text('One more step'), findsOneWidget);
    await tester.tap(find.byKey(RoleTiles.tileKey(AccountRole.student)).last);
    await settle();
    await tester.tap(find.text('Create account'));
    await settle();
    await tester.pumpAndSettle();
    expect(find.text('G User'), findsOneWidget);
    expect(find.text('pick@gmail.com'), findsWidgets);
  });

  testWidgets('a closed Google sheet changes nothing', (tester) async {
    google.next = null;
    await pumpAccount(tester);
    await tester.tap(find.byKey(GoogleButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.byType(SignInView), findsOneWidget);
    expect(server.calls, isNot(contains('/auth/google')));
  });

  Future<void> signInAnn(WidgetTester tester) async {
    server.users.add({'id': 'u0', 'username': 'ann', 'email': 'ann@b.co', 'name': 'Ann', 'role': 'student', 'password': 'secret123', 'google': null});
    await tester.enterText(find.byKey(SignInView.emailKey), 'ann@b.co');
    await tester.enterText(find.byKey(SignInView.passwordKey), 'secret123');
    await tester.tap(find.byKey(SignInView.submitKey));
    await tester.pumpAndSettle();
  }

  testWidgets('connect Google, change role, sign out', (tester) async {
    await pumpAccount(tester);
    await signInAnn(tester);
    expect(find.text('Not connected'), findsOneWidget);
    google.next = 'id:ann@gmail.com';
    await tester.tap(find.byKey(ProfileView.googleActionKey));
    await tester.pumpAndSettle();
    expect(find.text('ann@gmail.com'), findsOneWidget);
    expect(find.text('Disconnect'), findsOneWidget);

    await tester.tap(find.byKey(RoleTiles.tileKey(AccountRole.teacher)));
    await tester.pumpAndSettle();
    expect(server.users.single['role'], 'teacher');

    await tapVisible(tester, find.byKey(ProfileView.signOutKey));
    expect(find.byType(SignInView), findsOneWidget);
    expect(server.calls.last, '/auth/logout');
    expect(server.users, hasLength(1), reason: 'signing out keeps the account');
    expect(google.signOuts, 1);
  });

  testWidgets('delete account, keep the phone data', (tester) async {
    var erased = 0;
    await pumpAccount(tester, erase: () async => erased++);
    await signInAnn(tester);
    await tapVisible(tester, find.byKey(ProfileView.deleteKey));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(server.users, hasLength(1));

    await tester.tap(find.byKey(ProfileView.deleteKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfileView.confirmDeleteKey));
    await tester.pumpAndSettle();
    expect(server.users, isEmpty);
    expect(find.text('Account deleted'), findsOneWidget);
    await tester.tap(find.byKey(ProfileView.keepLocalKey));
    await tester.pumpAndSettle();
    expect(erased, 0);
    expect(find.byType(SignInView), findsOneWidget);
    expect(find.text('Account deleted. Your data stays on this phone.'), findsOneWidget);
  });

  testWidgets('delete account and the phone data', (tester) async {
    var erased = 0;
    await pumpAccount(tester, erase: () async => erased++);
    await signInAnn(tester);
    await tapVisible(tester, find.byKey(ProfileView.deleteKey));
    await tester.tap(find.byKey(ProfileView.confirmDeleteKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfileView.eraseLocalKey));
    await tester.pumpAndSettle();
    expect(erased, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AccountNotifier.tokenKey), isNull);
  });

  testWidgets('a failed delete keeps the account and says so', (tester) async {
    await pumpAccount(tester);
    await signInAnn(tester);
    server.tokens.clear();
    await tapVisible(tester, find.byKey(ProfileView.deleteKey));
    await tester.tap(find.byKey(ProfileView.confirmDeleteKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('The account was not deleted.'), findsOneWidget);
    expect(find.text('Ann'), findsOneWidget);
  });

  test('the account route sits at /account with /account/register', () {
    expect(const AccountRoute().location, '/account');
    expect(const AccountRegisterRoute().location, '/account/register');
    expect(accountsSupported, isTrue, reason: 'tests run as Android');
  });
}

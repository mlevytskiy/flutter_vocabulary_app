import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/account/account.dart';
import '../../core/account/account_api.dart';
import '../../core/account/account_notifier.dart';
import '../../core/providers.dart';
import '../../core/theme/app_decor.dart';
import 'account_form_parts.dart';
import 'role_tiles.dart';
import 'username_field.dart';

/// "Create account" (account-login, owner 2026-11-30), pushed from the sign-in
/// page. The role comes first, so "Sign up with Google" can use it too. A
/// username (checked while typing; a taken one offers free ones with numbers),
/// an optional email and a password. On success it closes, and the Account
/// page below shows the new account.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  static const usernameKey = Key('register-username');
  static const emailKey = Key('register-email');
  static const passwordKey = Key('register-password');
  static const submitKey = Key('register-submit');

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  AccountRole? _role;
  bool _hidden = true;
  bool _busy = false;
  bool _googleBusy = false;
  String? _error;

  /// What the Worker said about the typed username; null while unknown.
  UsernameState _check = const UsernameState.unknown();
  Timer? _debounce;
  int _checkSeq = 0;

  @override
  void initState() {
    super.initState();
    _username.addListener(_onUsernameChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _onUsernameChanged() {
    final name = _username.text.trim();
    // A cursor move or a selection fires too; only a new name restarts the check.
    if (name == _check.name) return;
    _debounce?.cancel();
    if (!usernamePattern.hasMatch(name)) {
      setState(() => _check = name.isEmpty
          ? const UsernameState.unknown()
          : UsernameState.invalid(name));
      return;
    }
    setState(() => _check = UsernameState.checking(name));
    _debounce = Timer(const Duration(milliseconds: 500), () => _checkNow(name));
  }

  Future<void> _checkNow(String name) async {
    final seq = ++_checkSeq;
    try {
      final r = await ref.read(accountApiProvider).checkUsername(name);
      if (!mounted || seq != _checkSeq || _username.text.trim() != name) return;
      setState(() => _check = r.available
          ? UsernameState.free(name)
          : UsernameState.taken(name, r.suggestions));
    } on AccountApiException {
      // No answer: the Create button asks again and says what is wrong.
      if (mounted && seq == _checkSeq) setState(() => _check = const UsernameState.unknown());
    }
  }

  void _pick(String suggestion) {
    _username.text = suggestion;
    _username.selection = TextSelection.collapsed(offset: suggestion.length);
    setState(() => _error = null);
  }

  String? _missing({required bool withFields}) {
    if (_role == null) return 'Choose whether you learn or teach.';
    if (!withFields) return null;
    final name = _username.text.trim();
    if (name.isEmpty) return 'Choose a username.';
    if (!usernamePattern.hasMatch(name)) return const AccountApiException('bad_username').message;
    if (_check.kind == UsernameKind.taken && _check.name == name) {
      return const AccountApiException('username_taken').message;
    }
    // Any password for now (owner, 2026-12-01).
    if (_password.text.isEmpty) return 'Enter a password.';
    return null;
  }

  Future<void> _run(bool google, Future<bool> Function() action) async {
    final missing = _missing(withFields: !google);
    if (missing != null) {
      setState(() => _error = missing);
      return;
    }
    setState(() {
      google ? _googleBusy = true : _busy = true;
      _error = null;
    });
    try {
      if (await action() && mounted) context.pop();
    } on AccountApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.code == 'username_taken') {
          _check = UsernameState.taken(_username.text.trim(), e.suggestions);
        }
        _error = e.message;
      });
    } finally {
      if (mounted) setState(() => _busy = _googleBusy = false);
    }
  }

  Future<bool> _register() async {
    final email = _email.text.trim();
    await ref.read(accountProvider.notifier).register(
        username: _username.text,
        email: email.isEmpty ? null : email,
        password: _password.text,
        role: _role!);
    return true;
  }

  Future<bool> _google() async =>
      await ref.read(accountProvider.notifier).signInWithGoogle(role: _role) ==
      GoogleSignInOutcome.signedIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = _busy || _googleBusy;
    InputDecoration field(String label, {String? helper, Widget? suffix}) => InputDecoration(
        labelText: label, helperText: helper, suffixIcon: suffix, border: const OutlineInputBorder());
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: AppBackdrop(
        child: AccountPageBody(children: [
          const AccountHeadline(
            title: 'Who are you here?',
            line: 'Teachers will share folders with their class. You can change this later.',
          ),
          const SizedBox(height: 20),
          RoleTiles(
            selected: _role,
            onChanged: busy ? null : (r) => setState(() {
              _role = r;
              _error = null;
            }),
          ),
          const SizedBox(height: 28),
          Text('Your details', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          UsernameField(
            key: RegisterScreen.usernameKey,
            controller: _username,
            enabled: !busy,
            state: _check,
            onPick: busy ? null : _pick,
          ),
          const SizedBox(height: 14),
          TextField(
            key: RegisterScreen.emailKey,
            controller: _email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: field('Email',
                    helper: 'Not required. Add it to sign in with your email too.')
                .copyWith(
              // Shown even before the field is tapped, so it reads as optional at a glance.
              suffixIcon: const OptionalTag(),
              suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: RegisterScreen.passwordKey,
            controller: _password,
            enabled: !busy,
            obscureText: _hidden,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _run(false, _register),
            decoration: field(
              'Password',
              suffix: IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ),
          ),
          const SizedBox(height: 20),
          AccountError(_error),
          AccountPrimaryButton(
            key: RegisterScreen.submitKey,
            label: 'Create account',
            busy: _busy,
            onPressed: _googleBusy ? null : () => _run(false, _register),
          ),
          const OrDivider(),
          GoogleButton(
            label: 'Sign up with Google',
            busy: _googleBusy,
            onPressed: _busy ? null : () => _run(true, _google),
          ),
        ]),
      ),
    );
  }
}

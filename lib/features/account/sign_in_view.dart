import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/account/account_api.dart';
import '../../core/account/account_notifier.dart';
import '../../router/routes.dart';
import 'account_form_parts.dart';

/// The Account page while nobody is signed in (account-login, owner
/// 2026-11-30): email + password, Google, and the way to Create account.
class SignInView extends ConsumerStatefulWidget {
  const SignInView({super.key});

  static const emailKey = Key('sign-in-email');
  static const passwordKey = Key('sign-in-password');
  static const submitKey = Key('sign-in-submit');
  static const createKey = Key('sign-in-create');

  @override
  ConsumerState<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends ConsumerState<SignInView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  bool _googleBusy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email or username and your password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(accountProvider.notifier)
          .signIn(login: _email.text, password: _password.text);
    } on AccountApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    final notifier = ref.read(accountProvider.notifier);
    try {
      final outcome = await notifier.signInWithGoogle();
      if (outcome == GoogleSignInOutcome.needsRole && mounted) {
        final role = await showRoleSheet(context, email: 'your Google account');
        if (role != null) await notifier.finishGoogle(role);
      }
    } on AccountApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = _busy || _googleBusy;
    return AccountPageBody(children: [
      const AccountHeadline(
        title: 'Sign in',
        line: 'An account keeps your role and, soon, folders you share with a teacher or friends.',
      ),
      const SizedBox(height: 28),
      TextField(
        key: SignInView.emailKey,
        controller: _email,
        enabled: !busy,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: const [AutofillHints.username, AutofillHints.email],
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
            labelText: 'Email or username', border: OutlineInputBorder()),
      ),
      const SizedBox(height: 14),
      TextField(
        key: SignInView.passwordKey,
        controller: _password,
        enabled: !busy,
        obscureText: _hidden,
        autofillHints: const [AutofillHints.password],
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _signIn(),
        decoration: InputDecoration(
          labelText: 'Password',
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            tooltip: _hidden ? 'Show password' : 'Hide password',
            icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      ),
      const SizedBox(height: 20),
      AccountError(_error),
      AccountPrimaryButton(
        key: SignInView.submitKey,
        label: 'Sign in',
        busy: _busy,
        onPressed: _googleBusy ? null : _signIn,
      ),
      const OrDivider(),
      GoogleButton(
        label: 'Continue with Google',
        busy: _googleBusy,
        onPressed: _busy ? null : _google,
      ),
      const SizedBox(height: 28),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('New here?', style: theme.textTheme.bodyLarge),
          TextButton(
            key: SignInView.createKey,
            onPressed: busy ? null : () => const AccountRegisterRoute().push<void>(context),
            child: const Text('Create an account'),
          ),
        ],
      ),
    ]);
  }
}

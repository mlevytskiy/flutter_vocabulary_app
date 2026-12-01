import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/account/account_notifier.dart';
import '../../core/theme/app_decor.dart';
import 'profile_view.dart';
import 'sign_in_view.dart';

/// "Account" (account-login, owner 2026-11-30), pushed from the side menu:
/// the sign-in page while nobody is signed in, the account once someone is.
/// Phone app only; the shared web page has no login.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: AppBackdrop(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: switch (account) {
            AsyncData(value: final a?) => ProfileView(key: ValueKey(a.id), account: a),
            AsyncData() || AsyncError() => const SignInView(key: ValueKey('sign-in')),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

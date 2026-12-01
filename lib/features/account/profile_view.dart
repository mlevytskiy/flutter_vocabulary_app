import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_restarter.dart';
import '../../core/account/account.dart';
import '../../core/account/account_api.dart';
import '../../core/account/account_notifier.dart';
import '../../core/providers.dart';
import 'account_form_parts.dart';
import 'role_tiles.dart';

/// The Account page while signed in (account-login, owner 2026-11-30): who
/// you are, your role, the ways you sign in (connect or disconnect Google),
/// Sign out, and Delete account, which then asks about this phone's data.
class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key, required this.account, this.eraseLocalData});

  final Account account;

  /// Deletes every piece of data on this phone and restarts the app; tests
  /// pass a fake. Defaults to `AppRestarter` + `NewUserTrial.eraseEverything`.
  final Future<void> Function()? eraseLocalData;

  static const googleActionKey = Key('profile-google-action');
  static const signOutKey = Key('profile-sign-out');
  static const deleteKey = Key('profile-delete');
  static const confirmDeleteKey = Key('profile-confirm-delete');
  static const keepLocalKey = Key('profile-keep-local');
  static const eraseLocalKey = Key('profile-erase-local');

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> {
  AccountRole? _savingRole;
  bool _googleBusy = false;
  bool _leaving = false;
  String? _error;

  AccountNotifier get _notifier => ref.read(accountProvider.notifier);

  Future<void> _guard(Future<void> Function() action) async {
    setState(() => _error = null);
    try {
      await action();
    } on AccountApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _setRole(AccountRole role) async {
    if (role == widget.account.role || _savingRole != null) return;
    setState(() => _savingRole = role);
    await _guard(() => _notifier.setRole(role));
    if (mounted) setState(() => _savingRole = null);
  }

  Future<void> _google() async {
    setState(() => _googleBusy = true);
    await _guard(() async {
      if (widget.account.googleConnected) {
        await _notifier.disconnectGoogle();
      } else if (await _notifier.connectGoogle() && mounted) {
        _say('Google connected. You can now sign in with it.');
      }
    });
    if (mounted) setState(() => _googleBusy = false);
  }

  Future<void> _signOut() async {
    setState(() => _leaving = true);
    final messenger = ScaffoldMessenger.of(context);
    await _notifier.signOut();
    messenger.showSnackBar(const SnackBar(content: Text('Signed out')));
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
            'Your account, role and sign-in methods are deleted from the server, '
            'on every phone. This cannot be undone.\n\n'
            'Shared pages you published are not part of the account; their links '
            'keep working until they expire.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            key: ProfileView.confirmDeleteKey,
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _leaving = true;
      _error = null;
    });
    try {
      await _notifier.deleteAccountOnServer();
    } on AccountApiException catch (e) {
      if (mounted) {
        setState(() {
          _leaving = false;
          _error = 'The account was not deleted. ${e.message}';
        });
      }
      return;
    }
    if (!mounted) return;
    // The server confirmed. Ask about this phone's data while this page is
    // still here; signing out below replaces it with the sign-in page.
    final erase = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Account deleted'),
        content: const Text(
            'Also delete the data on this phone? That is every collection, word, '
            'photo, learning progress and setting. Keep it to go on using the app '
            'without an account.'),
        actions: [
          TextButton(
            key: ProfileView.keepLocalKey,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep my data'),
          ),
          TextButton(
            key: ProfileView.eraseLocalKey,
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete from this phone'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final eraseLocal = erase == true ? (widget.eraseLocalData ?? _eraseAndRestart()) : null;
    await _notifier.finishDeletedAccount();
    if (eraseLocal != null) {
      await eraseLocal();
    } else {
      messenger.showSnackBar(
          const SnackBar(content: Text('Account deleted. Your data stays on this phone.')));
    }
  }

  /// Captured before signing out, while this page's context still works.
  Future<void> Function() _eraseAndRestart() {
    final restarter = AppRestarter.of(context);
    final trial = ref.read(newUserTrialProvider);
    return () => restarter.restart(trial.eraseEverything);
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final a = widget.account;
    final initials = a.name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0]).join().toUpperCase();
    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 32, bottom: 12),
          child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        );
    return AccountPageBody(children: [
      Row(children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: scheme.primaryContainer,
          child: Text(initials,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.name,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text('@${a.username}',
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                overflow: TextOverflow.ellipsis),
            if (a.email != null)
              Text(a.email!,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
      section('Role'),
      RoleTiles(
        compact: true,
        selected: a.role,
        busy: _savingRole,
        onChanged: _leaving ? null : _setRole,
      ),
      section('Ways to sign in'),
      Material(
        color: scheme.surface.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          ListTile(
            leading: const Icon(Icons.alternate_email),
            title: const Text('Username and password'),
            subtitle: Text(!a.hasPassword
                ? 'Not set. This account uses Google.'
                : a.email == null
                    ? '@${a.username}'
                    : '@${a.username}, or ${a.email}'),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            leading: CircleAvatar(
              radius: 12,
              backgroundColor: scheme.onSurface,
              child: Text('G',
                  style: TextStyle(color: scheme.surface, fontSize: 13, fontWeight: FontWeight.w800)),
            ),
            title: const Text('Google'),
            subtitle: Text(a.googleEmail ?? 'Not connected'),
            trailing: _googleBusy
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(
                    key: ProfileView.googleActionKey,
                    // Without a password, Google is the only way in.
                    onPressed: _leaving || (a.googleConnected && !a.hasPassword) ? null : _google,
                    child: Text(a.googleConnected ? 'Disconnect' : 'Connect'),
                  ),
          ),
        ]),
      ),
      const SizedBox(height: 24),
      AccountError(_error),
      SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          key: ProfileView.signOutKey,
          onPressed: _leaving ? null : _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out', style: TextStyle(fontSize: 16)),
        ),
      ),
      const SizedBox(height: 8),
      Text('Your data on this phone stays when you sign out.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 28),
      TextButton.icon(
        key: ProfileView.deleteKey,
        style: TextButton.styleFrom(foregroundColor: scheme.error),
        onPressed: _leaving ? null : _delete,
        icon: const Icon(Icons.delete_forever_outlined),
        label: const Text('Delete account'),
      ),
    ]);
  }
}

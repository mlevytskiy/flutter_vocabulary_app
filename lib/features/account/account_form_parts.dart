import 'package:flutter/material.dart';

import '../../core/account/account.dart';
import 'role_tiles.dart';

/// Small pieces the sign-in, Create account and Account pages share
/// (account-login, owner 2026-11-30).

/// The page's headline and the line under it, left-aligned.
class AccountHeadline extends StatelessWidget {
  const AccountHeadline({super.key, required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.1)),
        const SizedBox(height: 8),
        Text(line,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

/// A narrow column in the middle of wide screens, scrollable above the keyboard.
class AccountPageBody extends StatelessWidget {
  const AccountPageBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: children,
            ),
          ),
        ),
      );
}

/// What went wrong and how to fix it, above the button.
class AccountError extends StatelessWidget {
  const AccountError(this.message, {super.key});

  static const errorKey = Key('account-error');

  final String? message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 160),
      alignment: Alignment.topLeft,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                key: errorKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline, size: 20, color: scheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(message!,
                        style: TextStyle(color: scheme.error, height: 1.3)),
                  ),
                ],
              ),
            ),
    );
  }
}

/// The main action: full width, a spinner while [busy].
class AccountPrimaryButton extends StatelessWidget {
  const AccountPrimaryButton(
      {super.key, required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          child: busy
              ? const SizedBox.square(
                  dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
              : Text(label,
                  style: const TextStyle(fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
        ),
      );
}

/// "or" between the email form and Google.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('or', style: TextStyle(color: scheme.onSurfaceVariant)),
        ),
        const Expanded(child: Divider()),
      ]),
    );
  }
}

/// The Google button: outlined, a round "G" mark (not Google's logo).
class GoogleButton extends StatelessWidget {
  const GoogleButton(
      {super.key, required this.label, required this.busy, required this.onPressed});

  static const buttonKey = Key('account-google');

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        key: buttonKey,
        onPressed: busy ? null : onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              const SizedBox.square(
                  dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
            else
              CircleAvatar(
                radius: 11,
                backgroundColor: scheme.onSurface,
                child: Text('G',
                    style: TextStyle(
                        color: scheme.surface,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(label,
                  style: const TextStyle(fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

/// Google said "new person": asks for the role before the account is made.
/// Null when the sheet is closed.
Future<AccountRole?> showRoleSheet(BuildContext context, {required String email}) =>
    showModalBottomSheet<AccountRole>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _RoleSheet(email: email),
    );

class _RoleSheet extends StatefulWidget {
  const _RoleSheet({required this.email});

  final String email;

  @override
  State<_RoleSheet> createState() => _RoleSheetState();
}

class _RoleSheetState extends State<_RoleSheet> {
  AccountRole? _role;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountHeadline(
                title: 'One more step',
                line: 'Making an account for ${widget.email}. Do you learn or teach?',
              ),
              const SizedBox(height: 20),
              RoleTiles(selected: _role, onChanged: (r) => setState(() => _role = r)),
              const SizedBox(height: 20),
              AccountPrimaryButton(
                label: 'Create account',
                busy: false,
                onPressed: _role == null ? null : () => Navigator.of(context).pop(_role),
              ),
            ],
          ),
        ),
      );
}

/// A small "Optional" tag inside a text field's right end (account-login,
/// owner 2026-11-30): the email on Create account.
class OptionalTag extends StatelessWidget {
  const OptionalTag({super.key});

  static const tagKey = Key('optional-tag');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: DecoratedBox(
        key: tagKey,
        decoration: ShapeDecoration(
          color: scheme.secondaryContainer,
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text('Optional',
              style: TextStyle(
                  color: scheme.onSecondaryContainer,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

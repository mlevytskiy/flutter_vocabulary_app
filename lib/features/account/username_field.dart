import 'package:flutter/material.dart';

/// The Worker's username rule: 3-30 letters, digits, dots or underscores,
/// starting with a letter or digit (account-login, owner 2026-11-30).
final usernamePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._]{2,29}$');

enum UsernameKind { unknown, invalid, checking, free, taken }

/// What is known about the typed username.
class UsernameState {
  const UsernameState.unknown()
      : kind = UsernameKind.unknown,
        name = '',
        suggestions = const [];
  const UsernameState.invalid(this.name)
      : kind = UsernameKind.invalid,
        suggestions = const [];
  const UsernameState.checking(this.name)
      : kind = UsernameKind.checking,
        suggestions = const [];
  const UsernameState.free(this.name)
      : kind = UsernameKind.free,
        suggestions = const [];
  const UsernameState.taken(this.name, this.suggestions) : kind = UsernameKind.taken;

  final UsernameKind kind;
  final String name;

  /// Free names close to a taken one: the same name with numbers added.
  final List<String> suggestions;
}

/// The username field with its status line: checking, free, the rule, or
/// "taken" with the free names as chips; a tap on one fills the field.
class UsernameField extends StatelessWidget {
  const UsernameField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.state,
    required this.onPick,
  });

  static Key suggestionKey(String name) => ValueKey('username-suggestion-$name');

  final TextEditingController controller;
  final bool enabled;
  final UsernameState state;
  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    final Widget? suffix = switch (state.kind) {
      UsernameKind.checking => const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      UsernameKind.free => Icon(Icons.check_circle, color: scheme.primary),
      UsernameKind.taken || UsernameKind.invalid => Icon(Icons.error_outline, color: scheme.error),
      UsernameKind.unknown => null,
    };
    final helper = switch (state.kind) {
      UsernameKind.free => 'This username is free',
      UsernameKind.checking => 'Checking…',
      _ => '3 to 30 letters, digits, dots or underscores',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          enabled: enabled,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.newUsername],
          textInputAction: TextInputAction.next,
          maxLength: 30,
          decoration: InputDecoration(
            labelText: 'Username',
            prefixText: '@',
            border: const OutlineInputBorder(),
            counterText: '',
            suffixIcon: suffix,
            helperText: state.kind == UsernameKind.taken ? null : helper,
            errorText: switch (state.kind) {
              UsernameKind.taken => 'Taken. Try one of these:',
              UsernameKind.invalid => 'Use 3 to 30 letters, digits, dots or underscores, '
                  'starting with a letter or digit',
              _ => null,
            },
            errorMaxLines: 2,
          ),
        ),
        if (state.kind == UsernameKind.taken && state.suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in state.suggestions)
                  ActionChip(
                    key: suggestionKey(s),
                    avatar: Icon(Icons.alternate_email, size: 16, color: scheme.primary),
                    label: Text(s),
                    onPressed: onPick == null ? null : () => onPick!(s),
                  ),
              ],
            ),
          )
        else if (state.kind == UsernameKind.taken)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text('Add a few numbers to make it free.', style: small),
          ),
      ],
    );
  }
}

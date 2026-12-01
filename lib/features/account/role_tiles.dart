import 'package:flutter/material.dart';

import '../../core/account/account.dart';

/// The two roles side by side as large tiles (account-login, owner
/// 2026-11-30). The picked one fills with the theme's primary container and
/// shows a check. [compact] is the Account page's shorter version.
class RoleTiles extends StatelessWidget {
  const RoleTiles({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
    this.busy,
  });

  final AccountRole? selected;
  final ValueChanged<AccountRole>? onChanged;
  final bool compact;

  /// The role being saved: its tile shows a small spinner.
  final AccountRole? busy;

  static Key tileKey(AccountRole role) => ValueKey('role-tile-${role.name}');

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final role in AccountRole.values) ...[
            if (role != AccountRole.values.first) const SizedBox(width: 12),
            Expanded(
              child: _RoleTile(
                key: tileKey(role),
                role: role,
                selected: role == selected,
                busy: role == busy,
                compact: compact,
                onTap: onChanged == null ? null : () => onChanged!(role),
              ),
            ),
          ],
        ],
      );
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    super.key,
    required this.role,
    required this.selected,
    required this.busy,
    required this.compact,
    required this.onTap,
  });

  final AccountRole role;
  final bool selected;
  final bool busy;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (icon, title, line) = switch (role) {
      AccountRole.student => (Icons.school_outlined, 'Student', 'I learn words'),
      AccountRole.teacher => (Icons.co_present_outlined, 'Teacher', 'I make lists for a class'),
    };
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surface.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, compact ? 12 : 18, 12, compact ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: compact ? 26 : 36, color: selected ? scheme.primary : fg),
                    const Spacer(),
                    if (busy)
                      const SizedBox.square(
                          dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    else
                      AnimatedScale(
                        scale: selected ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        child: Icon(Icons.check_circle, size: 20, color: scheme.primary),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 8 : 14),
                Text(title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(line,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: fg.withValues(alpha: 0.75))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

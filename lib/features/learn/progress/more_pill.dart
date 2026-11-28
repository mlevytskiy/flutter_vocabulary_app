import 'package:flutter/material.dart';

/// The small tonal "more" pill of Learning progress (moved by cut-and-paste
/// from the activity part's "more"/"less" toggle, owner 2026-11-27): a
/// stadium in secondaryContainer, [label] in onSecondaryContainer labelLarge
/// w600, then [trailing] (a chevron). [inkKey] goes on its InkWell.
class MorePill extends StatelessWidget {
  const MorePill({
    super.key,
    required this.label,
    required this.trailing,
    required this.onTap,
    this.inkKey,
  });

  final String label;
  final Widget trailing;
  final VoidCallback onTap;
  final Key? inkKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: inkKey,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 6, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSecondaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

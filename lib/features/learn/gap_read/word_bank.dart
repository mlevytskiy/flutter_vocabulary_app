import 'package:flutter/material.dart';

import 'gap_read_notifier.dart';

/// The word chips under the gap card (gap-read, owner 2026-11-25): the right
/// words and the ones that fit no gap, shuffled. A word in a gap is dimmed;
/// after Check the chips no longer react.
class WordBank extends StatelessWidget {
  const WordBank({super.key, required this.state, required this.onChip});

  final GapReadState state;
  final ValueChanged<int> onChip;

  static Key chipKey(int index) => ValueKey('gap-read-chip-$index');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bank = state.plan!.bank;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (i, word) in bank.indexed)
          Opacity(
            opacity: state.chipUsed(i) || state.checked ? 0.35 : 1,
            child: Material(
              key: chipKey(i),
              color: scheme.secondaryContainer,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: state.checked ? null : () => onChip(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(
                    word,
                    style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSecondaryContainer),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

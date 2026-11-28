import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../router/routes.dart';
import 'activity.dart';
import 'more_pill.dart';
import 'progress_providers.dart';

/// The activity part at the top of the root of Learning progress
/// (learning-reminders, owner 2026-11-27, variant A of
/// https://claude.ai/artifact/X7y9ZzFjUDZEJusTmxRZp4): "You learned on N days
/// in the last 6 months." with the reminder bell at its end, the streak line,
/// a 26-week grid of learning days (Mon/Wed/Fri and month labels), the tapped
/// day's line, a Less → More legend and the "How many words you try to learn per day" link
/// that opens the key of the colour steps. Box colours step from the theme's
/// `surfaceContainerHighest` to its `primary`.
class ActivitySection extends ConsumerStatefulWidget {
  const ActivitySection({super.key});

  static const sentenceKey = Key('activity-sentence');
  static const bellKey = Key('activity-bell');
  static const toggleKey = Key('activity-toggle');
  static const dayLineKey = Key('activity-day-line');
  static const keyLinkKey = Key('activity-key-link');
  static const keyKey = Key('activity-key');
  static Key dayKey(int index) => Key('activity-day-$index');

  @override
  ConsumerState<ActivitySection> createState() => _ActivitySectionState();
}

class _ActivitySectionState extends ConsumerState<ActivitySection> {
  int? _picked;
  bool _expanded = false;
  bool _keyOpen = false;

  static const _gap = 2.0;
  static const _labelWidth = 24.0;

  @override
  Widget build(BuildContext context) {
    final activity = ref.watch(learningActivityProvider).value;
    final reminderOn = ref.watch(reminderSettingsProvider).value?.on ?? false;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (activity == null) return const SizedBox(height: 8);

    Color levelColor(int level) =>
        Color.lerp(scheme.surfaceContainerHighest, scheme.primary, level / 4)!;
    final big = theme.textTheme.titleLarge
        ?.copyWith(fontWeight: FontWeight.w700, height: 1.35);
    final muted =
        theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final small = theme.textTheme.labelSmall
        ?.copyWith(color: scheme.onSurfaceVariant, fontSize: 9, height: 1);

    final bellColor = Color.lerp(scheme.primaryContainer, scheme.primary, 0.5)!;
    // Whichever of the two "on" colours reads better on it.
    double contrast(Color c) {
      final a = c.computeLuminance(), b = bellColor.computeLuminance();
      return (max(a, b) + 0.05) / (min(a, b) + 0.05);
    }
    final bellIcon = contrast(scheme.onPrimary) >= contrast(scheme.onPrimaryContainer)
        ? scheme.onPrimary
        : scheme.onPrimaryContainer;
    final bell = Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: 'Learning reminder',
        child: Material(
          // Halfway from primaryContainer to primary in both states (owner
          // 2026-11-27); the bell's shape tells on from off.
          color: bellColor,
          shape: const CircleBorder(),
          child: InkWell(
            key: ActivitySection.bellKey,
            customBorder: const CircleBorder(),
            onTap: () => const LearningReminderRoute().push<void>(context),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(
                reminderOn
                    ? Icons.notifications_active
                    : Icons.notifications_none,
                size: 20,
                semanticLabel: reminderOn
                    ? 'Learning reminder: on'
                    : 'Learning reminder: off',
                color: bellIcon,
              ),
            ),
          ),
        ),
      ),
    );

    final picked = _picked == null ? null : activity.days[_picked!];
    final weeks = activity.weeks;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_expanded)
            Text.rich(
              key: ActivitySection.sentenceKey,
              TextSpan(children: [
                const TextSpan(text: 'You learned on '),
                TextSpan(
                    text: daysText(activity.activeDays),
                    style: TextStyle(color: scheme.primary)),
                const TextSpan(text: ' in the last 6 months.'),
                WidgetSpan(alignment: PlaceholderAlignment.middle, child: bell),
              ]),
              style: big,
            ),
          if (_expanded) const SizedBox(height: 4),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Streak now: '),
              TextSpan(
                  text: daysText(activity.streak),
                  style: TextStyle(
                      color: scheme.onSurface, fontWeight: FontWeight.w700)),
              TextSpan(text: '. Best: ${daysText(activity.best)}.'),
              const TextSpan(text: ' '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: _MoreToggle(
                  expanded: _expanded,
                  onTap: () => setState(() => _expanded = !_expanded),
                ),
              ),
            ]),
            style: muted,
          ),
          if (_expanded) ...[
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, box) {
              final cell =
                  ((box.maxWidth - _labelWidth - _gap * (weeks - 1)) / weeks)
                      .clamp(4.0, 16.0);
              Widget weekColumn(int w) => Column(
                    children: [
                      for (var d = 0; d < 7; d++)
                        Padding(
                          padding: EdgeInsets.only(top: d == 0 ? 0 : _gap),
                          child: _box(activity, w * 7 + d, cell, levelColor),
                        ),
                    ],
                  );
              String monthOf(int w) {
                final first = activity.days[w * 7];
                final prev = w == 0 ? null : activity.days[(w - 1) * 7];
                if (first == null) return '';
                return prev == null || prev.date.month != first.date.month
                    ? activityMonths[first.date.month - 1]
                    : '';
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 12,
                    child: Row(children: [
                      const SizedBox(width: _labelWidth),
                      for (var w = 0; w < weeks; w++)
                        SizedBox(
                          width: cell + (w == weeks - 1 ? 0 : _gap),
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            maxWidth: 40,
                            child: Text(monthOf(w), style: small, maxLines: 1),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: _labelWidth,
                        child: Column(children: [
                          for (var d = 0; d < 7; d++)
                            Container(
                              height: cell + (d == 0 ? 0 : _gap),
                              alignment: Alignment.bottomLeft,
                              child: SizedBox(
                                height: cell,
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                      const [
                                        'Mon',
                                        '',
                                        'Wed',
                                        '',
                                        'Fri',
                                        '',
                                        ''
                                      ][d],
                                      style: small),
                                ),
                              ),
                            ),
                        ]),
                      ),
                      for (var w = 0; w < weeks; w++)
                        Padding(
                          padding: EdgeInsets.only(left: w == 0 ? 0 : _gap),
                          child: weekColumn(w),
                        ),
                    ],
                  ),
                ],
              );
            }),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    picked == null
                        ? 'Tap a day to see it.'
                        : activityDayText(picked),
                    key: ActivitySection.dayLineKey,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Text('Less ',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)),
                for (var l = 0; l <= 4; l++)
                  Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                          color: levelColor(l),
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                Text(' More',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
            // "How many words / you try to learn per day" (owner 2026-11-28): a quiet link in
            // primary with a dotted underline and an info icon; it opens the
            // key of the colour steps in place.
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                key: ActivitySection.keyLinkKey,
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => _keyOpen = !_keyOpen),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('How many words\nyou try to learn per day',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          decoration: TextDecoration.underline,
                          decorationStyle: TextDecorationStyle.dotted,
                          decorationColor:
                              scheme.primary.withValues(alpha: 0.6),
                        )),
                    const SizedBox(width: 4),
                    Icon(
                        _keyOpen
                            ? Icons.expand_less_rounded
                            : Icons.info_outline_rounded,
                        size: 14,
                        color: scheme.primary),
                  ]),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topRight,
              child: !_keyOpen
                  ? const SizedBox(width: double.infinity)
                  : Align(
                      key: ActivitySection.keyKey,
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        alignment: WrapAlignment.end,
                        children: [
                          for (var l = 0; l <= 4; l++)
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                    color: levelColor(l),
                                    borderRadius: BorderRadius.circular(2)),
                              ),
                              const SizedBox(width: 4),
                              Text(activityLevelRanges[l],
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant)),
                            ]),
                        ],
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _box(
      Activity activity, int i, double size, Color Function(int) levelColor) {
    final day = activity.days[i];
    if (day == null) return SizedBox(width: size, height: size);
    final selected = _picked == i;
    return Semantics(
      button: true,
      selected: selected,
      label: activityDayText(day),
      child: GestureDetector(
        key: ActivitySection.dayKey(i),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _picked = i),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: levelColor(day.level),
            borderRadius: BorderRadius.circular(2),
            border: selected
                ? Border.all(
                    color: Theme.of(context).colorScheme.onSurface, width: 1.5)
                : null,
          ),
        ),
      ),
    );
  }
}

/// "show more" / "show less" at the end of the streak line (activity
/// collapse, owner 2026-11-27): a small tonal pill in the bell's off colour,
/// with a chevron that turns over when the part opens, so it reads as a
/// button, not as text.
class _MoreToggle extends StatelessWidget {
  const _MoreToggle({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final calm = MediaQuery.disableAnimationsOf(context);
    final label = expanded ? 'less' : 'more';
    return Semantics(
      button: true,
      expanded: expanded,
      child: MorePill(
        inkKey: ActivitySection.toggleKey,
        label: label,
        onTap: onTap,
        trailing: AnimatedRotation(
          turns: expanded ? 0.5 : 0,
          duration: calm ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: Icon(Icons.expand_more, size: 18, color: scheme.onSecondaryContainer),
        ),
      ),
    );
  }
}

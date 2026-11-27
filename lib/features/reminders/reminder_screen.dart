import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers.dart';
import 'calendar_link.dart';
import 'reminder_schedule.dart';
import 'reminder_settings.dart';

/// Opens [url] outside the app; tests swap it.
final reminderUrlOpenerProvider = Provider<Future<bool> Function(Uri)>(
    (ref) => (url) => launchUrl(url, mode: LaunchMode.externalApplication));

/// The clock the reminder page's calendar link starts from; tests pin it.
final reminderClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);

/// "Learning reminder" (learning-reminders, owner 2026-11-27, R1 of
/// https://claude.ai/artifact/X7y9ZzFjUDZEJusTmxRZp4), opened from the bell
/// on the root of Learning progress: the daily minutes, "Remind me to learn"
/// with its time and days, "Remind me again if I ignore it", a preview of the
/// notification, "Add to Google Calendar" and Save. The page edits a copy;
/// Save stores it and sets the reminders again.
class ReminderScreen extends ConsumerStatefulWidget {
  const ReminderScreen({super.key});

  static const title = 'Learning reminder';
  static const onKey = Key('reminder-on');
  static const repeatKey = Key('reminder-repeat');
  static const timeKey = Key('reminder-time');
  static const saveKey = Key('reminder-save');
  static const calendarKey = Key('reminder-calendar');
  static const calendarOpenKey = Key('reminder-calendar-open');
  static const nextOnesKey = Key('reminder-next-ones');
  static Key goalKey(int m) => Key('reminder-goal-$m');
  static Key dayKey(int i) => Key('reminder-day-$i');
  static Key everyKey(int m) => Key('reminder-every-$m');
  static Key timesKey(int n) => Key('reminder-times-$n');

  @override
  ConsumerState<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends ConsumerState<ReminderScreen> {
  ReminderSettings? _draft;

  ReminderSettings? get _current =>
      _draft ?? ref.read(reminderSettingsProvider).value;

  /// Changes the page's copy; taps that come before a rebuild build on each
  /// other.
  void _edit(ReminderSettings Function(ReminderSettings) change) {
    final s = _current;
    if (s != null) setState(() => _draft = change(s));
  }

  Future<void> _turn(bool on) async {
    _edit((s) => s.copyWith(on: on));
    if (!on) return;
    final granted =
        await ref.read(reminderNotificationsProvider).requestPermission();
    if (!mounted || granted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Notifications are off for this app. Turn them on in the phone’s settings.')));
  }

  Future<void> _pickTime() async {
    final s = _current;
    if (s == null) return;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: s.hour, minute: s.minute));
    if (t != null && mounted) {
      _edit((s) => s.copyWith(minuteOfDay: t.hour * 60 + t.minute));
    }
  }

  Future<void> _save(ReminderSettings s) async {
    await ref.read(reminderSettingsProvider.notifier).save(s);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _calendar(ReminderSettings s) async {
    final url = googleCalendarUrl(s, ref.read(reminderClockProvider)());
    if (url == null) return;
    final open = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => _CalendarSheet(settings: s),
    );
    if (open == true) await ref.read(reminderUrlOpenerProvider)(url);
  }

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(reminderSettingsProvider).value;
    final s = _draft ?? stored;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final heading =
        theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final label = theme.textTheme.labelLarge
        ?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700);
    final muted =
        theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    Widget chips<T>(List<T> values, T selected, String Function(T) text,
            Key Function(T) key, void Function(T) pick) =>
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in values)
            ChoiceChip(
              key: key(v),
              label: Text(text(v)),
              selected: v == selected,
              showCheckmark: false,
              onSelected: (_) => pick(v),
            ),
        ]);

    return Scaffold(
      appBar: AppBar(title: const Text(ReminderScreen.title)),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      children: [
                        Text('How long do you want to learn a day?',
                            style: heading),
                        const SizedBox(height: 10),
                        chips<int>(
                            ReminderSettings.goalChoices,
                            s.goalMinutes,
                            (m) => '$m min',
                            ReminderScreen.goalKey,
                            (m) => _edit((s) => s.copyWith(goalMinutes: m))),
                        const SizedBox(height: 24),
                        Row(children: [
                          Expanded(
                              child:
                                  Text('Remind me to learn', style: heading)),
                          Switch(
                              key: ReminderScreen.onKey,
                              value: s.on,
                              onChanged: _turn),
                        ]),
                        if (s.on) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton(
                              key: ReminderScreen.timeKey,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                              ),
                              onPressed: _pickTime,
                              child: Text(hhmm(s.minuteOfDay),
                                  style: theme.textTheme.displaySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ])),
                            ),
                          ),
                          const SizedBox(height: 10),
                          chips<(String, int)>(
                            const [
                              ('Morning', 8 * 60),
                              ('Lunch', 13 * 60),
                              ('Evening', 19 * 60 + 30)
                            ],
                            const [
                                  ('Morning', 8 * 60),
                                  ('Lunch', 13 * 60),
                                  ('Evening', 19 * 60 + 30)
                                ]
                                    .where((t) => t.$2 == s.minuteOfDay)
                                    .firstOrNull ??
                                ('', -1),
                            (t) => '${t.$1} ${hhmm(t.$2)}',
                            (t) => Key('reminder-preset-${t.$2}'),
                            (t) => _edit((s) => s.copyWith(minuteOfDay: t.$2)),
                          ),
                          const SizedBox(height: 18),
                          Text('On these days', style: label),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var i = 0; i < 7; i++)
                                _DayCircle(
                                  key: ReminderScreen.dayKey(i),
                                  letter: 'MTWTFSS'[i],
                                  name: const [
                                    'Monday',
                                    'Tuesday',
                                    'Wednesday',
                                    'Thursday',
                                    'Friday',
                                    'Saturday',
                                    'Sunday'
                                  ][i],
                                  on: s.days[i],
                                  onTap: () => _edit((s) => s.copyWith(days: [
                                        for (var j = 0; j < 7; j++)
                                          j == i ? !s.days[j] : s.days[j]
                                      ])),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Remind me again if I ignore it',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w700)),
                                  Text('Stops as soon as you learn.',
                                      style: muted),
                                ],
                              ),
                            ),
                            Switch(
                                key: ReminderScreen.repeatKey,
                                value: s.repeat,
                                onChanged: (v) =>
                                    _edit((s) => s.copyWith(repeat: v))),
                          ]),
                          if (s.repeat) ...[
                            const SizedBox(height: 10),
                            Text('Again after', style: label),
                            const SizedBox(height: 8),
                            chips<int>(
                                ReminderSettings.everyChoices,
                                s.repeatEvery,
                                (m) => '$m min',
                                ReminderScreen.everyKey,
                                (m) =>
                                    _edit((s) => s.copyWith(repeatEvery: m))),
                            const SizedBox(height: 12),
                            Text('At most', style: label),
                            const SizedBox(height: 8),
                            chips<int>(
                                ReminderSettings.timesChoices,
                                s.repeatTimes,
                                (n) => n == 1 ? '1 more time' : '$n more times',
                                ReminderScreen.timesKey,
                                (n) =>
                                    _edit((s) => s.copyWith(repeatTimes: n))),
                            const SizedBox(height: 8),
                            Text('Next ones: ${repeatTimesText(s)}.',
                                key: ReminderScreen.nextOnesKey, style: muted),
                          ],
                          const SizedBox(height: 22),
                          Text('You will see', style: label),
                          const SizedBox(height: 8),
                          _NotificationPreview(settings: s),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            key: ReminderScreen.calendarKey,
                            onPressed: s.days.contains(true)
                                ? () => _calendar(s)
                                : null,
                            icon: const Icon(Icons.edit_calendar_outlined),
                            label: const Text('Add to Google Calendar'),
                          ),
                          const SizedBox(height: 6),
                          Text(
                              'Adds a repeating ${s.goalMinutes}-minute event at ${hhmm(s.minuteOfDay)} on your chosen days. You confirm it in Google Calendar.',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        key: ReminderScreen.saveKey,
                        onPressed: () => _save(s),
                        child: const Text('Save'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle(
      {super.key,
      required this.letter,
      required this.name,
      required this.on,
      required this.onTap});

  final String letter;
  final String name;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      toggled: on,
      label: name,
      excludeSemantics: true,
      child: Material(
        color: on ? scheme.primary : Colors.transparent,
        shape: CircleBorder(
            side: on ? BorderSide.none : BorderSide(color: scheme.outline)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Text(letter,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: on ? scheme.onPrimary : scheme.onSurfaceVariant)),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  const _NotificationPreview({required this.settings});

  final ReminderSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(9)),
              child: Icon(Icons.school_outlined,
                  size: 20, color: scheme.onPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reminderTitle(settings),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(reminderBody,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            Text(hhmm(settings.minuteOfDay),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// "Google Calendar opens with this event": the event's summary and the
/// line on what a calendar reminder cannot do; Cancel / Open Google Calendar.
class _CalendarSheet extends StatelessWidget {
  const _CalendarSheet({required this.settings});

  final ReminderSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Google Calendar opens with this event',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text('$calendarEventTitle · ${settings.goalMinutes} min',
                style: theme.textTheme.bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text(calendarSummary(settings),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Text(
                'Calendar reminders ring even on days you already learned, and change only in Google Calendar.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                    key: ReminderScreen.calendarOpenKey,
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Open Google Calendar')),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

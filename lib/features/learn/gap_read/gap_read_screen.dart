import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/learning_session_screen.dart' show confirmLeaveSession;
import 'gap_card.dart';
import 'gap_read_notifier.dart';
import 'read_card.dart';
import 'recall_view.dart';
import 'word_bank.dart';

/// The gap-read exercises of the Learn flow (gap-read, owner 2026-11-25),
/// opened by `GapReadRoute` in place of Talk with AI: one gap card with up to
/// three sentences and a word bank, judged only after every gap is filled
/// and Check is pressed; then one read card per sentence, part of it under
/// the helper's sheet. Done, it hands the result to the flow and pops.
class GapReadScreen extends ConsumerStatefulWidget {
  const GapReadScreen({super.key, required this.collectionId});

  final String collectionId;

  static const gapsTitle = 'Fill the gaps';
  static const tapHint = 'Tap a gap, then a word';
  static const loadingText = 'Getting your sentences ready…';
  static const failedText = "Couldn't make sentences for your words";
  static const buttonKey = Key('gap-read-button');
  static const forgotLabel = "I don't remember";
  static const forgotKey = Key('gap-read-forgot');
  static const recallTitle = 'Recall';

  @override
  ConsumerState<GapReadScreen> createState() => _GapReadScreenState();
}

class _GapReadScreenState extends ConsumerState<GapReadScreen> {
  /// The space between the app bar and the buttons: the squirrel and its
  /// sheet stay inside it.
  final _readArea = GlobalKey();

  Future<void> _confirmLeave() async {
    final leave = await confirmLeaveSession(context);
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = gapReadProvider(widget.collectionId);
    final s = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    ref.listen(provider.select((s) => s.phase), (_, phase) {
      if (phase == GapReadPhase.done && mounted) Navigator.of(context).pop();
    });
    final recall = s.phase == GapReadPhase.recall;
    final inProgress = s.phase == GapReadPhase.gaps || s.phase == GapReadPhase.reading || recall;
    final reads = s.plan?.reads.length ?? 0;
    final counter = recall ? '${s.recallDone + 1} of ${s.recallTotal}' : '${s.page} of ${s.pages}';
    final theme = Theme.of(context);

    final Widget body = switch (s.phase) {
      GapReadPhase.loading || GapReadPhase.done => const _Message(text: GapReadScreen.loadingText, busy: true),
      GapReadPhase.failed => _Message(
          text: GapReadScreen.failedText,
          actions: [
            OutlinedButton(onPressed: notifier.skip, child: const Text('Skip')),
            FilledButton(onPressed: notifier.retry, child: const Text('Retry')),
          ],
        ),
      GapReadPhase.gaps => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GapCard(state: s, onGap: notifier.tapGap),
                    if (!s.checked) ...[
                      const SizedBox(height: 12),
                      Text(
                        GapReadScreen.tapHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: WordBank(state: s, onChip: notifier.tapChip),
            ),
            _BottomButton(
              label: s.checked ? 'Next' : 'Check',
              onPressed: s.checked ? notifier.next : (s.allFilled ? notifier.check : null),
            ),
          ],
        ),
      GapReadPhase.reading => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Center(
                key: _readArea,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: ReadCardView(
                    key: ValueKey('read-${s.readIndex}'),
                    card: s.plan!.reads[s.readIndex],
                    forgotten: s.forgotten.contains(s.readIndex),
                    areaKey: _readArea,
                  ),
                ),
              ),
            ),
            // The squirrel hides with its sheet (owner 2026-11-25).
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  key: GapReadScreen.forgotKey,
                  onPressed: s.forgotten.contains(s.readIndex) ? null : notifier.forget,
                  child: const Text(GapReadScreen.forgotLabel),
                ),
              ),
            ),
            _BottomButton(
              label: s.readIndex + 1 < reads || s.round + 1 < s.rounds.length ? 'Next' : 'Finish',
              onPressed: notifier.next,
            ),
          ],
        ),
      GapReadPhase.recall => RecallView(collectionId: widget.collectionId, state: s, onRated: notifier.rate),
    };

    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (s.phase) {
            GapReadPhase.reading => ReadCardView.message,
            GapReadPhase.recall => GapReadScreen.recallTitle,
            _ => GapReadScreen.gapsTitle,
          }),
          actions: [
            if (inProgress)
              Padding(
                padding: EdgeInsets.only(right: recall ? 12 : 16),
                child: Center(child: Text(counter, style: theme.textTheme.labelLarge)),
              ),
            // The direction of every later recall card (learn-session).
            if (recall)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Center(child: DirectionPill()),
              ),
          ],
        ),
        body: SafeArea(top: false, child: body),
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: SizedBox(
          height: 52,
          child: FilledButton(key: GapReadScreen.buttonKey, onPressed: onPressed, child: Text(label)),
        ),
      );
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.busy = false, this.actions = const []});

  final String text;
  final bool busy;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy) ...[const CircularProgressIndicator(), const SizedBox(height: 16)],
              Text(text, textAlign: TextAlign.center),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 12, children: actions),
              ],
            ],
          ),
        ),
      );
}

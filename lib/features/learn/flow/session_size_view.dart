import 'package:flutter/material.dart';

import 'learn_flow_notifier.dart';
import 'session_size.dart';

/// The size card before the exercises (learn-session, owner 2026-11-26),
/// shown for every collection but a small one: how many of the collection's
/// words this session takes, a slider for the share (10–100% in steps of 5)
/// and Start.
class SessionSizeView extends StatelessWidget {
  const SessionSizeView({super.key, required this.state, required this.flow});

  final LearnFlowState state;
  final LearnFlow flow;

  static const title = 'Learn';
  static const sliderKey = Key('session-size-slider');
  static const startKey = Key('session-size-start');
  static const countKey = Key('session-size-count');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final words = state.sessionWords;
    final size = collectionSize(state.poolSize);
    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: DecoratedBox(
                        decoration: ShapeDecoration(color: scheme.tertiaryContainer, shape: const StadiumBorder()),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: Text(
                            size.label,
                            style: text.labelLarge?.copyWith(
                              color: scheme.onTertiaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      margin: EdgeInsets.zero,
                      elevation: 0,
                      color: scheme.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Today you learn',
                                style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
                            const SizedBox(height: 8),
                            Text.rich(
                              key: countKey,
                              TextSpan(children: [
                                TextSpan(text: '$words', style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
                                TextSpan(
                                  text: ' of ${state.poolSize} words',
                                  style: text.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
                                ),
                              ]),
                            ),
                            const SizedBox(height: 20),
                            Text('Share of the collection: ${state.share}%',
                                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            Slider(
                              key: sliderKey,
                              value: state.share.toDouble(),
                              min: minShare.toDouble(),
                              max: maxShare.toDouble(),
                              divisions: (maxShare - minShare) ~/ shareStep,
                              label: '${state.share}%',
                              onChanged: (v) => flow.setShare(v.round()),
                            ),
                            Text(
                              '${sentenceCards(words)} sentence cards, then $words recall cards',
                              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                height: 52,
                child: FilledButton(key: startKey, onPressed: flow.startSession, child: const Text('Start')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

/// "After the cards" in Learn settings (gap-read, owner 2026-11-25): the
/// Learn flow runs the gap and read exercises, or Talk with AI.
class LearnPracticeSection extends ConsumerWidget {
  const LearnPracticeSection({super.key});

  static Key optionKey(LearnPractice p) => ValueKey('learn-practice-${p.name}');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final practice = ref.watch(learnPracticeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('After the cards', style: Theme.of(context).textTheme.titleMedium),
        ),
        RadioGroup<LearnPractice>(
          groupValue: practice,
          onChanged: (p) {
            if (p != null) ref.read(learnPracticeProvider.notifier).set(p);
          },
          child: Column(children: [
            RadioListTile<LearnPractice>(
              key: optionKey(LearnPractice.exercises),
              value: LearnPractice.exercises,
              title: const Text('Exercises'),
              subtitle: const Text('Fill the gaps, then read the sentences'),
            ),
            RadioListTile<LearnPractice>(
              key: optionKey(LearnPractice.talk),
              value: LearnPractice.talk,
              title: const Text('Talk with AI'),
              subtitle: const Text('A short talk that uses your words'),
            ),
          ]),
        ),
      ],
    );
  }
}

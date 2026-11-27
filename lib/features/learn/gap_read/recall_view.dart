import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/word_origin.dart';
import '../../../core/providers.dart';
import '../flow/learn_flow_notifier.dart';
import '../session/self_check.dart';
import '../session/self_check_card.dart';
import 'gap_read_notifier.dart';

/// A recall card of the exercises, part 2 (learn-session, owner 2026-11-26):
/// the flow's self-check card for the current word, its front on the side
/// [recallSideProvider] names. A repeat card shows no box captions.
class RecallView extends ConsumerWidget {
  const RecallView({super.key, required this.collectionId, required this.state, required this.onRated});

  final String collectionId;
  final GapReadState state;
  final ValueChanged<SelfRating> onRated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = state.recallWord!;
    final side = ref.watch(recallSideProvider);
    final box = ref.watch(learnFlowProvider(collectionId).select((s) => s.boxes[row.rowId]));
    // A review word from another collection says where it is from
    // (learning-progress, owner 2026-11-26).
    final from = ref.watch(learnFlowProvider(collectionId).select((s) => s.reviewFrom[row.rowId]?.name));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SelfCheckCard(
        // Each card (a repeat too) starts on its front.
        key: ValueKey('recall-${state.recallDone}'),
        row: row,
        box: box,
        side: side,
        now: ref.read(learnFlowClockProvider)(),
        wordContext: row.context,
        contextByAi: row.contextKind == ContextKind.ai,
        showBoxes: state.recallFirst,
        fromCollection: from,
        onRated: onRated,
      ),
    );
  }
}

/// The direction button of the recall cards (learn-session, owner
/// 2026-11-26, variant A): a pill "UA → EN" (the side asked, then the side
/// answered). A tap swaps the codes and spins the arrow once round, so it
/// still points from the asked side; every later card, and the next session,
/// keeps the new direction.
class DirectionPill extends ConsumerStatefulWidget {
  const DirectionPill({super.key});

  static const pillKey = Key('recall-direction');

  @override
  ConsumerState<DirectionPill> createState() => _DirectionPillState();
}

class _DirectionPillState extends ConsumerState<DirectionPill> {
  double _turns = 0;

  @override
  Widget build(BuildContext context) {
    final side = ref.watch(recallSideProvider);
    final uk = side == 'uk';
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: scheme.onSecondaryContainer,
        );
    return Material(
      key: DirectionPill.pillKey,
      color: scheme.secondaryContainer,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          setState(() => _turns += 1);
          ref.read(recallSideProvider.notifier).swap();
        },
        child: Semantics(
          button: true,
          label: uk ? 'Ukrainian to English, tap to swap' : 'English to Ukrainian, tap to swap',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(uk ? 'UA' : 'EN', style: style),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: _turns,
                  duration: const Duration(milliseconds: 350),
                  child: Icon(Icons.arrow_forward, size: 16, color: scheme.onSecondaryContainer),
                ),
                const SizedBox(width: 4),
                Text(uk ? 'EN' : 'UA', style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

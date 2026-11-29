import 'package:flutter/material.dart';

import '../../core/models/word_collection.dart';

/// What the learner chose on the "Already in your collections" sheet.
enum AlreadyHaveItChoice { openIt, addAnother }

/// "Already in your collections" / "This is your own collection"
/// (clone-shared-collection SCR-07, AC-24): [match] is the most recently
/// changed copy; [own] is true when it is the learner's own published
/// collection. Null when dismissed.
Future<AlreadyHaveItChoice?> showAlreadyHaveItSheet(
  BuildContext context, {
  required WordCollection match,
  required bool own,
}) {
  final words = match.words.where((w) => !w.isEmpty).length;
  return showModalBottomSheet<AlreadyHaveItChoice>(
    context: context,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  own ? 'This is your own collection' : 'Already in your collections',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text('${match.name ?? 'Vocabulary'} · $words ${words == 1 ? 'word' : 'words'}'),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: const Text('Open it'),
            onTap: () => Navigator.pop(context, AlreadyHaveItChoice.openIt),
          ),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('Add another copy'),
            onTap: () => Navigator.pop(context, AlreadyHaveItChoice.addAnother),
          ),
        ],
      ),
    ),
  );
}

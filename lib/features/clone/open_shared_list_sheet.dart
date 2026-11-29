import 'package:flutter/material.dart';

import '../../core/clone/page_snapshot.dart';
import '../../core/clone/shared_page_client.dart';
import '../../core/services/collection_store.dart';
import '../words/widgets/link_opening_dialog.dart';
import 'already_have_it_sheet.dart';

/// Hands a page that was read, and has no copy yet, on to "Add to my
/// collections" (SCR-08).
typedef AddCopy = void Function(
    BuildContext context, String pageId, PageSnapshot page);

/// Reads the shared page [pageId] behind "Opening shared list…" (SCR-06) and
/// then opens SCR-07 when the learner already has it, or hands on to
/// [onAddCopy]. Gone and offline end in their own dialog. [context] is read
/// again after each await, so the dialogs sit on the live navigator.
Future<void> openSharedList({
  required BuildContext Function() context,
  required SharedPageClient client,
  required Future<CollectionStore> Function() store,
  required String pageId,
  required AddCopy onAddCopy,
  required VoidCallback onOpened,
}) async {
  while (true) {
    final outcome = await showLinkOpeningDialog<PageResult<PageSnapshot>>(
      context(),
      title: 'Opening shared list…',
      work: client.readPage(pageId),
      onCancel: () {},
    );
    final PageResult<PageSnapshot> result;
    switch (outcome) {
      case LinkOpened(:final value):
        result = value;
      case LinkOpenFailed():
        result = const Failed(FailKind.offline);
      case LinkOpenCancelled():
        return;
    }
    switch (result) {
      case Gone():
        await _notice(context(), 'This word list is gone', retry: false);
        return;
      case Failed():
        final again = await _notice(
            context(), "Can't reach the shared page — check the internet",
            retry: true);
        if (again) continue;
        return;
      case Read(:final value):
        final matches = await (await store()).collectionsForPage(pageId);
        if (matches.isEmpty) {
          onAddCopy(context(), pageId, value);
          return;
        }
        final match = matches.first;
        final choice = await showAlreadyHaveItSheet(context(),
            match: match, own: match.originalPageId != pageId);
        switch (choice) {
          case AlreadyHaveItChoice.openIt:
            await (await store()).setCurrentCollectionId(match.collectionId);
            onOpened();
          case AlreadyHaveItChoice.addAnother:
            onAddCopy(context(), pageId, value);
          case null:
            break;
        }
        return;
    }
  }
}

/// The error dialog; true when Try again was tapped.
Future<bool> _notice(BuildContext context, String text,
    {required bool retry}) async {
  final again = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (context) => AlertDialog(
      title: Text(text),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Close')),
        if (retry)
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Try again')),
      ],
    ),
  );
  return again ?? false;
}

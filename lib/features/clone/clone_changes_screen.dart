import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clone/clone_merge.dart';
import '../../router/routes.dart';
import 'clone_changes_notifier.dart';

/// "Changes from the shared page" (clone-shared-collection SCR-12, AC-19,
/// AC-20): the Update list. One check box per change line, conflict lines
/// start unchecked with their reason. Take changes stores the checked lines
/// and declines the rest; back keeps the changes waiting.
class CloneChangesScreen extends ConsumerStatefulWidget {
  const CloneChangesScreen({super.key, required this.collectionId});

  final String collectionId;

  @override
  ConsumerState<CloneChangesScreen> createState() => _CloneChangesScreenState();
}

class _CloneChangesScreenState extends ConsumerState<CloneChangesScreen> {
  bool _leaving = false;

  Future<void> _take() async {
    final result = await ref
        .read(cloneChangesProvider(widget.collectionId).notifier)
        .take();
    if (!mounted || _leaving) return;
    _leaving = true;
    switch (result) {
      case TakeResult.taken:
        const WordsRoute().go(context);
      case TakeResult.erased:
        const CollectionsRoute().go(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(cloneChangesProvider(widget.collectionId));
    final state = async.value;
    if (async.hasValue && state == null && !_leaving) {
      // Erased while the page was open: back to Collections.
      _leaving = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) const CollectionsRoute().go(context);
      });
    }
    final lines = state?.lines ?? const <ChangeLine>[];
    final empty = state != null && lines.isEmpty;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Changes from the shared page')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: state == null
                  ? const Center(child: CircularProgressIndicator())
                  : empty
                      ? const Center(child: Text('No changes waiting'))
                      : ListView(children: _sections(context, lines, state.words)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: FilledButton(
                  key: const Key('take-changes'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  onPressed:
                      state == null || empty || state.applying ? null : _take,
                  child: const Text('Take changes'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(
      BuildContext context, List<ChangeLine> lines, Map<String, String> words) {
    final out = <Widget>[];
    for (final (kind, title) in [
      (ChangeKind.added, 'ADDED'),
      (ChangeKind.changed, 'CHANGED'),
      (ChangeKind.deleted, 'DELETED'),
      (ChangeKind.collection, 'COLLECTION DETAILS'),
    ]) {
      final group = [
        for (var i = 0; i < lines.length; i++)
          if (lines[i].kind == kind) i
      ];
      if (group.isEmpty) continue;
      out.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(title, style: Theme.of(context).textTheme.labelLarge),
      ));
      for (final i in group) {
        out.add(_tile(context, i, lines[i], words));
      }
    }
    return out;
  }

  Widget _tile(BuildContext context, int index, ChangeLine l,
      Map<String, String> words) {
    final reason = _reason(l);
    final sub = [
      if (_detail(l) case final d when d.isNotEmpty) d,
      if (reason != null) reason,
    ].join('\n');
    final busy = ref.read(cloneChangesProvider(widget.collectionId)).value?.applying ?? false;
    return CheckboxListTile(
      key: Key('change-${l.kind.name}-${l.rowId}-${l.field}'),
      controlAffinity: ListTileControlAffinity.leading,
      value: l.checked,
      onChanged: busy
          ? null
          : (v) => ref
              .read(cloneChangesProvider(widget.collectionId).notifier)
              .setChecked(index, v ?? false),
      title: Text(
        _title(l, words),
        style: l.kind == ChangeKind.deleted
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: sub.isEmpty ? null : Text(sub),
    );
  }

  String _title(ChangeLine l, Map<String, String> words) {
    switch (l.kind) {
      case ChangeKind.added:
        final f = l.newValue.split('\u0001');
        return '${f[0]} — ${f.length > 1 ? f[1] : ''}';
      case ChangeKind.deleted:
        return l.oldValue.split('\u0001').first;
      case ChangeKind.changed:
        return '${words[l.rowId] ?? l.rowId} · ${_fieldName(l.field)}';
      case ChangeKind.collection:
        return '${_collectionName(l.field)} changed';
    }
  }

  String _detail(ChangeLine l) => switch (l.kind) {
        ChangeKind.changed => '${l.oldValue} → ${l.newValue}',
        ChangeKind.collection => '${l.oldValue} → ${l.newValue}',
        _ => '',
      };

  String? _reason(ChangeLine l) => switch (l.conflict) {
        null => null,
        ConflictReason.edited => switch (l.kind) {
            ChangeKind.deleted => 'You edited it, the page deleted it',
            _ => 'You edited it — yours: ${l.localValue} · page: ${l.newValue}',
          },
        ConflictReason.deleted => 'You deleted it — bring it back?',
        ConflictReason.studied => 'You studied it, the page deleted it',
        ConflictReason.noBase =>
          'Cannot tell what changed — yours: ${l.localValue} · page: ${l.newValue}',
      };

  String _fieldName(String f) => switch (f) {
        'contextForm' => 'form in the sentence',
        'contextTranslation' => 'sentence translation',
        _ => f,
      };

  String _collectionName(String f) => switch (f) {
        'title' => 'Name',
        'description' => 'Description',
        _ => 'Tags',
      };
}

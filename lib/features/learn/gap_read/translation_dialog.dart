import 'package:flutter/material.dart';

/// "Edit translation" on a read card (squirrel edit translation, owner
/// 2026-11-27): the sentence over a field holding its translation, Cancel /
/// Save, in the shared name dialog's style. Resolves with the typed text
/// (trimmed), or null on Cancel, Back or a tap outside. Save stays off while
/// the field is blank.
Future<String?> showTranslationDialog(BuildContext context, {required String sentence, String initial = ''}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _TranslationDialog(sentence: sentence, initial: initial),
  );
}

class _TranslationDialog extends StatefulWidget {
  const _TranslationDialog({required this.sentence, required this.initial});

  final String sentence;
  final String initial;

  static const title = 'Edit translation';
  static const fieldKey = Key('translation-dialog-field');
  static const saveKey = Key('translation-dialog-save');

  @override
  State<_TranslationDialog> createState() => _TranslationDialogState();
}

class _TranslationDialogState extends State<_TranslationDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _blank => _controller.text.trim().isEmpty;

  void _save() {
    if (_blank) return;
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text(_TranslationDialog.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.sentence,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            key: _TranslationDialog.fieldKey,
            controller: _controller,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(key: _TranslationDialog.saveKey, onPressed: _blank ? null : _save, child: const Text('Save')),
      ],
    );
  }
}

/// The dialog's keys, for tests.
abstract final class TranslationDialogKeys {
  static const field = _TranslationDialog.fieldKey;
  static const save = _TranslationDialog.saveKey;
}

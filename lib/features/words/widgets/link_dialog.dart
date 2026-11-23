import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/link/link_import_messages.dart';
import '../../../core/link/link_rules.dart';
import '../../../core/widgets/synced_text_field_row.dart';

/// What the learner reads in the link dialog (words-from-link AC-05).
abstract final class LinkDialogMessages {
  static const pasteWebLink = 'Paste a web link (https://…)';
  static const cannotOpen = LinkImportMessages.notWebLink;
}

/// The "Words from web link" dialog (words-from-link SCR-02): the Quizlet link
/// dialog's layout without its animation. A paste field, filled with
/// [clipboardText] only when that starts with http:// or https:// (AC-01), a
/// Paste button, Close and Next. Next is off while the field is empty. Text
/// that does not start with http(s) is told so under the field; Next on text
/// that is not a public web address says it can't be opened (AC-05). Resolves
/// with the address on Next, or null when closed.
Future<Uri?> showLinkDialog(BuildContext context, {String? clipboardText}) {
  return showDialog<Uri>(
    context: context,
    builder: (context) => _LinkDialog(clipboardText: clipboardText),
  );
}

bool _startsWithHttp(String text) {
  final t = text.trim().toLowerCase();
  return t.startsWith('http://') || t.startsWith('https://');
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog({this.clipboardText});

  final String? clipboardText;

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  late final TextEditingController _controller;
  bool _refused = false;

  @override
  void initState() {
    super.initState();
    final clip = widget.clipboardText?.trim() ?? '';
    _controller =
        TextEditingController(text: _startsWithHttp(clip) ? clip : '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (!mounted || text == null || text.isEmpty) return;
    setState(() {
      _controller.text = text;
      _refused = false;
    });
  }

  void _next() {
    final text = _controller.text.trim();
    if (!isPublicWebAddress(text)) {
      setState(() => _refused = true);
      return;
    }
    Navigator.pop(context, Uri.parse(text));
  }

  @override
  Widget build(BuildContext context) {
    final style =
        Theme.of(context).textTheme.bodyLarge ?? const TextStyle(fontSize: 16);
    final text = _controller.text.trim();
    final String? error = _refused
        ? LinkDialogMessages.cannotOpen
        : (text.isNotEmpty && !_startsWithHttp(text)
            ? LinkDialogMessages.pasteWebLink
            : null);
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      title: const Text('Words from web link'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          reverse: true,
          child: TextField(
            key: const Key('web-link'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            minLines: 1,
            maxLines: 4,
            style: style,
            strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
            decoration: InputDecoration(
              labelText: 'Web link',
              labelStyle: emptyFieldLabelStyle(context),
              floatingLabelStyle: const TextStyle(),
              border:
                  const OutlineInputBorder(borderSide: BorderSide(width: 1)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              isDense: false,
              errorText: error,
              errorMaxLines: 2,
            ),
            onChanged: (_) => setState(() => _refused = false),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _paste, child: const Text('Paste')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close')),
        TextButton(
            onPressed: text.isEmpty ? null : _next, child: const Text('Next')),
      ],
    );
  }
}

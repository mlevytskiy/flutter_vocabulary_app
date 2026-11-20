import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/subtitle_import_options.dart';
import '../../../core/pdf/pdf_default_rules.dart';
import '../../../core/pdf/pdf_text_rules.dart';
import '../../../core/providers.dart' show PdfImportPrefs;

/// What Next in the PDF settings dialog hands to the import flow.
class PdfImportSettings {
  const PdfImportSettings({
    required this.maximum,
    required this.level,
    required this.pageFrom,
    required this.pageTo,
    required this.rules,
  });

  final int maximum;
  final EnglishLevel level;

  /// The chosen pages, 1-based, both included.
  final int pageFrom;
  final int pageTo;
  final String rules;
}

/// Longest Rules accepted (spec AC-11).
const pdfMaxRulesChars = 800;

/// The settings dialog (words-from-pdf SCR-03): maximum, level, pages and
/// Rules for the PDF [fileName] of [pageCount] pages, opened with [initial]
/// — or with [previous] when the learner came Back from the highlight view.
/// Resolves with the settings on Next, or null on Close.
Future<PdfImportSettings?> showPdfSettingsDialog(
  BuildContext context, {
  required String fileName,
  required int pageCount,
  required PdfImportPrefs initial,
  PdfImportSettings? previous,
}) {
  return showDialog<PdfImportSettings>(
    context: context,
    builder: (context) => _PdfSettingsDialog(
      fileName: fileName,
      pageCount: pageCount,
      initial: previous ??
          () {
            final (from, to) = defaultPageRange(pageCount);
            return PdfImportSettings(
              maximum: initial.maximum,
              level: initial.level,
              pageFrom: from,
              pageTo: to,
              rules: initial.rules,
            );
          }(),
    ),
  );
}

class _PdfSettingsDialog extends StatefulWidget {
  const _PdfSettingsDialog({required this.fileName, required this.pageCount, required this.initial});

  final String fileName;
  final int pageCount;
  final PdfImportSettings initial;

  @override
  State<_PdfSettingsDialog> createState() => _PdfSettingsDialogState();
}

class _PdfSettingsDialogState extends State<_PdfSettingsDialog> {
  late EnglishLevel _level = widget.initial.level;
  late final _maximumController = TextEditingController(text: '${widget.initial.maximum}');
  late final _pagesController =
      TextEditingController(text: _pagesText(widget.initial.pageFrom, widget.initial.pageTo));
  late final _rulesController = TextEditingController(text: widget.initial.rules);

  @override
  void dispose() {
    _maximumController.dispose();
    _pagesController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  String _pagesText(int from, int to) =>
      from == 1 && to == widget.pageCount ? 'all (1–${widget.pageCount})' : '$from–$to';

  int? get _maximum {
    final m = int.tryParse(_maximumController.text);
    return m != null && PdfImportPrefs.isValidMaximum(m) ? m : null;
  }

  /// "all", "all (1–N)", "a–b", "a-b" or "a"; null when not a valid range.
  (int, int)? get _pages {
    final text = _pagesController.text.trim();
    if (text == _pagesText(1, widget.pageCount) || text.toLowerCase() == 'all') {
      return isValidPageRange(1, widget.pageCount, widget.pageCount) ? (1, widget.pageCount) : null;
    }
    final m = RegExp(r'^(\d+)\s*(?:[–—-]\s*(\d+))?$').firstMatch(text);
    if (m == null) return null;
    final from = int.parse(m[1]!);
    final to = m[2] == null ? from : int.parse(m[2]!);
    return isValidPageRange(from, to, widget.pageCount) ? (from, to) : null;
  }

  bool get _rulesValid => PdfImportPrefs.isValidRules(_rulesController.text);

  void _next() {
    final (from, to) = _pages!;
    Navigator.pop(
      context,
      PdfImportSettings(
        maximum: _maximum!,
        level: _level,
        pageFrom: from,
        pageTo: to,
        rules: _rulesController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maximumValid = _maximum != null;
    final pagesValid = _pages != null;
    final rulesValid = _rulesValid;
    final canNext = maximumValid && pagesValid && rulesValid;
    final name = widget.fileName.toLowerCase().endsWith('.pdf')
        ? widget.fileName.substring(0, widget.fileName.length - 4)
        : widget.fileName;
    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Words from PDF'),
          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('My English level'),
                trailing: DropdownButton<EnglishLevel>(
                  value: _level,
                  onChanged: (level) {
                    if (level != null) setState(() => _level = level);
                  },
                  items: [
                    for (final level in EnglishLevel.values)
                      DropdownMenuItem(value: level, child: Text(level.label)),
                  ],
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Maximum'),
                trailing: SizedBox(
                  width: 120,
                  child: TextField(
                    key: const Key('pdf-maximum'),
                    controller: _maximumController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.end,
                    decoration: InputDecoration(
                      errorText: maximumValid ? null : 'The maximum must be from 1 to 100',
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pages'),
                trailing: SizedBox(
                  width: 120,
                  child: TextField(
                    key: const Key('pdf-pages'),
                    controller: _pagesController,
                    textAlign: TextAlign.end,
                    decoration: InputDecoration(
                      errorText: pagesValid ? null : 'Pages 1 to ${widget.pageCount}, at most $pdfMaxPages pages',
                      errorMaxLines: 3,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              if (widget.pageCount > pdfMaxPages)
                Text('At most $pdfMaxPages pages are read at a time', style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              TextField(
                key: const Key('pdf-rules'),
                controller: _rulesController,
                minLines: 3,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  labelText: 'Rules',
                  counterText: '${_rulesController.text.length} / $pdfMaxRulesChars',
                  errorText: rulesValid
                      ? null
                      : 'Rules must not be empty and hold up to $pdfMaxRulesChars characters — or Reset to default',
                  errorMaxLines: 3,
                ),
                onChanged: (_) => setState(() {}),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => setState(() => _rulesController.text = pdfDefaultRules),
                  child: const Text('Reset to default'),
                ),
              ),
              Text('The text of the chosen pages is sent to the AI to pick words.', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        TextButton(
          onPressed: canNext ? _next : null,
          child: const Text('Next'),
        ),
      ],
    );
  }
}

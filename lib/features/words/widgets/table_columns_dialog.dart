import 'package:flutter/material.dart';

import '../../../core/table/table_columns.dart';
import '../../../core/table/table_csv.dart';

/// What Import in the "Words from table" dialog hands to the import flow:
/// the four choices and whether the first row is a header.
typedef TableMapping = ({TableColumns columns, bool header});

/// Rows shown in the preview.
const tablePreviewRows = 5;

/// The "Words from table" dialog (words-from-table SCR-02, AC-02, AC-05),
/// styled like the PDF settings dialog: the sheet [name] under the title, a
/// preview of the first 5 data rows, the "First row is a header" switch set
/// by [guessHeader], and the Word / Translation / Definition / Context
/// choices set by [guessColumns]. Resolves with the mapping on Import, or
/// null on Close.
Future<TableMapping?> showTableColumnsDialog(
  BuildContext context, {
  required String name,
  required TableData data,
}) =>
    showDialog<TableMapping>(
      context: context,
      builder: (context) => _TableColumnsDialog(name: name, data: data),
    );

/// 0 → "A", 25 → "Z", 26 → "AA".
String tableColumnLetter(int index) {
  var n = index + 1;
  var s = '';
  while (n > 0) {
    final r = (n - 1) % 26;
    s = String.fromCharCode(65 + r) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

enum _Choice { word, translation, definition, context }

class _TableColumnsDialog extends StatefulWidget {
  const _TableColumnsDialog({required this.name, required this.data});

  final String name;
  final TableData data;

  @override
  State<_TableColumnsDialog> createState() => _TableColumnsDialogState();
}

class _TableColumnsDialogState extends State<_TableColumnsDialog> {
  late bool _header = guessHeader(widget.data);
  late final Map<_Choice, int?> _chosen = () {
    final g = guessColumns(widget.data, _header);
    return {
      _Choice.word: g.word,
      _Choice.translation: g.translation,
      _Choice.definition: g.definition,
      _Choice.context: g.context,
    };
  }();

  int get _width =>
      widget.data.rows.isEmpty ? 0 : widget.data.rows.first.length;

  List<List<String>> get _body => _header && widget.data.rows.isNotEmpty
      ? widget.data.rows.sublist(1)
      : widget.data.rows;

  /// The rows with a word in the Word column, at most 1 000.
  int get _count {
    final w = _chosen[_Choice.word];
    if (w == null) return 0;
    return _body
        .take(maxTableRows - 1)
        .where((r) => w < r.length && cellText(r[w]).isNotEmpty)
        .length;
  }

  String _label(int c) {
    final letter = tableColumnLetter(c);
    if (!_header || widget.data.rows.isEmpty) return letter;
    final head = cellText(widget.data.rows.first[c]);
    return head.isEmpty ? letter : '$letter · $head';
  }

  void _import() => Navigator.pop<TableMapping>(context, (
        columns: TableColumns(
          word: _chosen[_Choice.word],
          translation: _chosen[_Choice.translation],
          definition: _chosen[_Choice.definition],
          context: _chosen[_Choice.context],
        ),
        header: _header,
      ));

  Widget _choice(_Choice choice, String title) {
    final usedElsewhere = {
      for (final e in _chosen.entries)
        if (e.key != choice && e.value != null) e.value!
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: DropdownButton<int?>(
        key: Key('table-${choice.name}'),
        value: _chosen[choice],
        onChanged: (c) => setState(() => _chosen[choice] = c),
        items: [
          const DropdownMenuItem<int?>(value: null, child: Text('None')),
          for (var c = 0; c < _width; c++)
            DropdownMenuItem<int?>(
              value: c,
              enabled: !usedElsewhere.contains(c),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(_label(c),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
        ],
      ),
    );
  }

  Widget _preview(ThemeData theme) {
    Widget cell(String text, {TextStyle? style}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(text,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
        );
    final bold =
        theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold);
    final heads =
        _header && widget.data.rows.isNotEmpty ? widget.data.rows.first : null;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        key: const Key('table-preview'),
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder(
            horizontalInside: BorderSide(color: theme.dividerColor)),
        children: [
          TableRow(children: [
            for (var c = 0; c < _width; c++)
              cell(tableColumnLetter(c), style: bold)
          ]),
          if (heads != null)
            TableRow(children: [
              for (var c = 0; c < _width; c++)
                cell(cellText(heads[c]), style: bold)
            ]),
          for (final r in _body.take(tablePreviewRows))
            TableRow(children: [
              for (var c = 0; c < _width; c++)
                cell(cellText(r[c]), style: theme.textTheme.bodySmall),
            ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = _count;
    final canImport = _chosen[_Choice.word] != null;
    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Words from table'),
          Text(widget.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _preview(theme),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('First row is a header'),
                value: _header,
                onChanged: (v) => setState(() => _header = v),
              ),
              _choice(_Choice.word, 'Word'),
              _choice(_Choice.translation, 'Translation'),
              _choice(_Choice.definition, 'Definition'),
              _choice(_Choice.context, 'Context'),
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
          onPressed: canImport ? _import : null,
          child: Text('Import $n ${n == 1 ? 'word' : 'words'}'),
        ),
      ],
    );
  }
}

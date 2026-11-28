import 'package:flutter/material.dart';

import '../../../core/models/word_pair.dart';
import '../../../core/theme/app_theme.dart';

/// The words table of the Words table screen (moved here by cut-and-paste
/// from its `_table`), also drawn under a collection's progress page
/// (learning-progress more + status table, owner 2026-11-27). Scrolls both
/// ways. [statusFor], when given, adds a muted "How good I know it" column after
/// the Word column; the Words table screen leaves it out.
class WordsDataTable extends StatelessWidget {
  const WordsDataTable({
    super.key,
    required this.wordPairs,
    required this.showTranslation,
    required this.showDefinition,
    this.highlightFor,
    this.scrollController,
    this.firstCellKey,
    this.statusFor,
    this.showContext = false,
  });

  static const statusTitle = 'How good I know it';

  final List<WordPair> wordPairs;
  final bool showTranslation;
  final bool showDefinition;

  /// words-photo-panel: the selected source's rows.
  final Color? Function(int index)? highlightFor;

  /// The table's vertical scrolling.
  final ScrollController? scrollController;

  /// Sits in the first row's "#" cell, to find the table.
  final Key? firstCellKey;

  /// The label of row [index]'s learning status.
  final String Function(int index)? statusFor;

  /// Adds a "Context" column (the word's sentence) at the end; the progress
  /// page shows it when a word has one (owner 2026-11-27).
  final bool showContext;

  @override
  Widget build(BuildContext context) {
    final statusFor = this.statusFor;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        controller: scrollController,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: DataTable(
            // Wrapped definitions need taller rows; translation mode
            // keeps the table's default fixed row height.
            dataRowMaxHeight: showDefinition || showContext ? double.infinity : null,
            headingRowColor: WidgetStateProperty.all(
              Theme.of(context).colorScheme.primaryContainer,
            ),
            border: TableBorder.all(
              color: AppDecor.of(context).placeholder,
              width: 1,
            ),
            columns: [
              const DataColumn(
                label: Text(
                  '#',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const DataColumn(
                label: Text(
                  'Word',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (statusFor != null)
                const DataColumn(
                  label: Text(
                    statusTitle,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              if (showTranslation)
                const DataColumn(
                  label: Text(
                    'Translation',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              if (showDefinition)
                const DataColumn(
                  label: Text(
                    'Definition',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              if (showContext)
                const DataColumn(
                  label: Text(
                    'Context',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
            ],
            rows: List<DataRow>.generate(
              wordPairs.length,
              (index) => DataRow(
                // words-photo-panel: the selected source's rows.
                color: switch (highlightFor?.call(index)) {
                  final color? => WidgetStatePropertyAll(color),
                  null => null,
                },
                cells: [
                  DataCell(Text('${index + 1}',
                      key: index == 0 ? firstCellKey : null)),
                  DataCell(Text(wordPairs[index].word)),
                  if (statusFor != null)
                    DataCell(Text(
                      statusFor(index),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                    )),
                  if (showTranslation)
                    DataCell(Text(wordPairs[index].translation)),
                  if (showDefinition)
                    // Definitions run long: wrap within a column
                    // instead of stretching the table sideways.
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(wordPairs[index].definition),
                    )),
                  if (showContext)
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(wordPairs[index].context),
                    )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

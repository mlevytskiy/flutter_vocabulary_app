import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/subtitle_import_options.dart';

/// What Generate in the "Generate words with AI" dialog hands to the flow.
typedef AiWordsRequest = ({String topic, int count, EnglishLevel level});

/// The topic's longest length (the Worker's bound).
const aiWordsMaxTopicChars = 200;

/// The count's range and default (words-from-ai AC-02).
const aiWordsMinCount = 1;
const aiWordsMaxCount = 50;
const aiWordsDefaultCount = 10;

/// The "Generate words with AI" dialog (words-from-ai AC-02), styled like the
/// PDF settings dialog: Topic, How many words (1–50), My English level
/// ([initialLevel] first), the privacy note, Close and Generate. Generate is
/// enabled only with a topic and a count in range. Resolves with the request,
/// or null on Close.
Future<AiWordsRequest?> showAiWordsDialog(BuildContext context,
        {required EnglishLevel initialLevel}) =>
    showDialog<AiWordsRequest>(
      context: context,
      builder: (_) => _AiWordsDialog(initialLevel: initialLevel),
    );

class _AiWordsDialog extends StatefulWidget {
  const _AiWordsDialog({required this.initialLevel});
  final EnglishLevel initialLevel;

  @override
  State<_AiWordsDialog> createState() => _AiWordsDialogState();
}

class _AiWordsDialogState extends State<_AiWordsDialog> {
  late EnglishLevel _level = widget.initialLevel;
  final _topicController = TextEditingController();
  final _countController = TextEditingController(text: '$aiWordsDefaultCount');

  @override
  void dispose() {
    _topicController.dispose();
    _countController.dispose();
    super.dispose();
  }

  int? get _count {
    final n = int.tryParse(_countController.text);
    return n != null && n >= aiWordsMinCount && n <= aiWordsMaxCount ? n : null;
  }

  String get _topic => _topicController.text.trim();

  void _generate() => Navigator.pop<AiWordsRequest>(
      context, (topic: _topic, count: _count!, level: _level));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final countValid = _count != null;
    final canGenerate = countValid && _topic.isNotEmpty;
    return AlertDialog(
      title: const Text('Generate words with AI'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('ai-words-topic'),
                controller: _topicController,
                autofocus: true,
                maxLength: aiWordsMaxTopicChars,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                    labelText: 'Topic', hintText: 'e.g. At the airport'),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (canGenerate) _generate();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('How many words'),
                trailing: SizedBox(
                  width: 120,
                  child: TextField(
                    key: const Key('ai-words-count'),
                    controller: _countController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.end,
                    decoration: InputDecoration(
                      errorText: countValid
                          ? null
                          : 'From $aiWordsMinCount to $aiWordsMaxCount',
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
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
              Text('The topic is sent to the AI to generate words.',
                  style: theme.textTheme.bodySmall),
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
          onPressed: canGenerate ? _generate : null,
          child: const Text('Generate'),
        ),
      ],
    );
  }
}

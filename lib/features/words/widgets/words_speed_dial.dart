import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';

import '../../../core/theme/app_theme.dart';

import 'quizlet_logo_icon.dart';

/// The word-input screen's floating speed-dial FAB: take a photo (green),
/// import words from subtitles (words-from-subtitles, purple in Classic), from a PDF
/// (words-from-pdf, red in Classic), from a web link (words-from-link, teal in
/// Classic) or from a
/// Quizlet set (import-from-quizlet, blue, in Screenshot's old place).
/// Nearest the + button (the first children): "Add new word" and
/// "Generate words with AI" (words-from-ai, owner 2026-11-23).
/// Settings is not here -- it has its own bottom-left button on the screen
/// (task-13), so this dial carries the capture actions only.
class WordsSpeedDial extends StatelessWidget {
  final VoidCallback onAddWord;
  final VoidCallback onGenerateWords;
  final VoidCallback onTakePhoto;
  final VoidCallback onFromSubtitles;
  final VoidCallback onFromPdf;
  final VoidCallback onFromLink;
  final VoidCallback onImportFromQuizlet;

  const WordsSpeedDial({
    super.key,
    required this.onAddWord,
    required this.onGenerateWords,
    required this.onTakePhoto,
    required this.onFromSubtitles,
    required this.onFromPdf,
    required this.onFromLink,
    required this.onImportFromQuizlet,
  });

  @override
  Widget build(BuildContext context) {
    final decor = AppDecor.of(context);
    return SpeedDial(
      icon: Icons.add,
      activeIcon: Icons.close,
      backgroundColor: decor.fab,
      foregroundColor: decor.onFab,
      activeBackgroundColor: decor.fabActive,
      activeForegroundColor: decor.onFab,
      visible: true,
      closeManually: false,
      curve: Curves.bounceIn,
      overlayColor: Colors.black,
      overlayOpacity: 0.5,
      elevation: 8.0,
      shape: const CircleBorder(),
      children: [
        SpeedDialChild(
          child: const Icon(Icons.edit),
          label: 'Add new word',
          backgroundColor: decor.dialAddWord,
          foregroundColor: decor.onDial,
          onTap: onAddWord,
        ),
        SpeedDialChild(
          child: const Icon(Icons.auto_awesome),
          label: 'Generate words with AI',
          backgroundColor: decor.dialAiWords,
          foregroundColor: decor.onDial,
          onTap: onGenerateWords,
        ),
        SpeedDialChild(
          child: const Icon(Icons.camera_alt),
          label: 'Get words from photo',
          backgroundColor: decor.dialPhoto,
          foregroundColor: decor.onDial,
          onTap: onTakePhoto,
        ),
        SpeedDialChild(
          child: const Icon(Icons.closed_caption),
          label: 'From subtitles',
          backgroundColor: decor.dialSubtitles,
          foregroundColor: decor.onDial,
          onTap: onFromSubtitles,
        ),
        SpeedDialChild(
          child: const Icon(Icons.picture_as_pdf),
          label: 'From PDF',
          backgroundColor: decor.dialPdf,
          foregroundColor: decor.onDial,
          onTap: onFromPdf,
        ),
        SpeedDialChild(
          child: const Icon(Icons.link),
          label: 'From web link',
          backgroundColor: decor.dialLink,
          foregroundColor: decor.onDial,
          onTap: onFromLink,
        ),
        SpeedDialChild(
          child: const QuizletLogoIcon(),
          label: 'Import from Quizlet',
          backgroundColor: decor.dialQuizlet,
          foregroundColor: decor.onDial,
          onTap: onImportFromQuizlet,
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/services/pdf_words_service.dart';

/// How the PDF progress dialog ended.
sealed class PdfProgressOutcome {
  const PdfProgressOutcome();
}

/// The word list arrived.
final class PdfProgressDone extends PdfProgressOutcome {
  const PdfProgressDone(this.result);
  final PdfWordsResult result;
}

/// Picking failed with [error].
final class PdfProgressFailed extends PdfProgressOutcome {
  const PdfProgressFailed(this.error);
  final Object error;
}

/// Cancel or Back: the request is abandoned (AC-24).
final class PdfProgressCancelled extends PdfProgressOutcome {
  const PdfProgressCancelled();
}

/// The progress dialog's title for a PDF.
const pdfProgressTitle = 'Picking words from the PDF…';

/// The progress dialog's title for a web page (words-from-link AC-04).
const pdfProgressPageTitle = 'Picking words from the page…';

/// The PDF import's progress dialog (words-from-pdf SCR-04): "Picking words
/// from the PDF…" over an indeterminate bar, and Cancel. It closes when
/// [words] completes or fails. Cancel or the back gesture close it as a
/// cancel; a reply arriving after that is ignored (AC-24). The barrier does
/// not dismiss it. [title] is the PDF's (words-from-pdf AC-16); a web page
/// passes [pdfProgressPageTitle] (words-from-link AC-04).
Future<PdfProgressOutcome> showPdfProgressDialog(
  BuildContext context, {
  required Future<PdfWordsResult> words,
  String title = pdfProgressTitle,
}) async {
  // It may fail before the dialog has listened; the dialog still sees it.
  words.ignore();
  final outcome = await showDialog<PdfProgressOutcome>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (context) => _PdfProgressDialog(words: words, title: title),
  );
  return outcome ?? const PdfProgressCancelled();
}

class _PdfProgressDialog extends StatefulWidget {
  const _PdfProgressDialog({required this.words, required this.title});
  final Future<PdfWordsResult> words;
  final String title;

  @override
  State<_PdfProgressDialog> createState() => _PdfProgressDialogState();
}

class _PdfProgressDialogState extends State<_PdfProgressDialog> {
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    widget.words.then(
      (r) => _close(PdfProgressDone(r)),
      onError: (Object e) => _close(PdfProgressFailed(e)),
    );
  }

  void _close(PdfProgressOutcome outcome) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<PdfProgressOutcome>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(const PdfProgressCancelled());
      },
      child: AlertDialog(
        title: Text(widget.title),
        content: const LinearProgressIndicator(),
        actions: [
          TextButton(
            onPressed: () => _close(const PdfProgressCancelled()),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

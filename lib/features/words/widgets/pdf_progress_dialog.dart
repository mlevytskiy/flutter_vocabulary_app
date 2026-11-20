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

/// The PDF import's progress dialog (words-from-pdf SCR-04): "Picking words
/// from the PDF…" over an indeterminate bar, and Cancel. It closes when
/// [words] completes or fails. Cancel or the back gesture close it as a
/// cancel; a reply arriving after that is ignored (AC-24). The barrier does
/// not dismiss it.
Future<PdfProgressOutcome> showPdfProgressDialog(
  BuildContext context, {
  required Future<PdfWordsResult> words,
}) async {
  // It may fail before the dialog has listened; the dialog still sees it.
  words.ignore();
  final outcome = await showDialog<PdfProgressOutcome>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (context) => _PdfProgressDialog(words: words),
  );
  return outcome ?? const PdfProgressCancelled();
}

class _PdfProgressDialog extends StatefulWidget {
  const _PdfProgressDialog({required this.words});
  final Future<PdfWordsResult> words;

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
        title: const Text('Picking words from the PDF…'),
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

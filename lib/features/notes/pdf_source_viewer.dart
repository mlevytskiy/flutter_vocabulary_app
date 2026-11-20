import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

/// What [PdfSourceOpener] found at a PDF source's link.
sealed class PdfSourceFile {
  const PdfSourceFile();
}

/// The file opened: the viewer shows [document] and disposes it on close.
final class PdfSourceOpened extends PdfSourceFile {
  const PdfSourceOpened(this.document);
  final PdfDocument document;
}

/// No file at the link (the OS cleared it, or there is no link).
final class PdfSourceGone extends PdfSourceFile {
  const PdfSourceGone();
}

/// The file is there but cannot be opened (a password, or damaged).
final class PdfSourceUnreadable extends PdfSourceFile {
  const PdfSourceUnreadable();
}

/// Opens the PDF at [path]. [openPdfSourceFile] in tests (after
/// `pdfrxInitialize()`); the app's default also initialises pdfrx first.
typedef PdfSourceOpener = Future<PdfSourceFile> Function(String path);

/// Opens a PDF source's picture on the Notes page; injectable for tests.
typedef PdfSourceViewerOpen = Future<void> Function(BuildContext context,
    {required String name, String? fileUrl});

/// Opens the file at [path] with pdfrx, which must be initialised already.
/// Never throws.
Future<PdfSourceFile> openPdfSourceFile(String path) async {
  try {
    if (!await File(path).exists()) return const PdfSourceGone();
    return PdfSourceOpened(await PdfDocument.openFile(path));
  } on PdfPasswordException {
    return const PdfSourceUnreadable();
  } catch (e) {
    debugPrint('VOCAB: PDF source open failed ($e)');
    return const PdfSourceUnreadable();
  }
}

Future<PdfSourceFile> _openInApp(String path) async {
  // Lazily, as the PDF import does: only when a PDF is opened.
  await pdfrxFlutterInitialize();
  return openPdfSourceFile(path);
}

/// The PDF a PDF source links to (words-from-pdf AC-27, owner 2026-11-20),
/// opened from its picture on the Notes page: a plain full-screen viewer,
/// read-only, with Close and the source's [name] in the top bar, no
/// highlights. [fileUrl] is the source's `url` (`file://…`); when it is
/// missing or no file is there, or the file cannot be opened, a message
/// says so instead.
Future<void> showPdfSourceViewer(BuildContext context,
    {required String name, String? fileUrl, PdfSourceOpener? open}) async {
  void say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
  final uri = fileUrl == null ? null : Uri.tryParse(fileUrl);
  if (uri == null || !uri.isScheme('file')) {
    return say(PdfSourceViewer.goneMessage);
  }
  final file = await (open ?? _openInApp)(uri.toFilePath());
  if (!context.mounted) {
    if (file is PdfSourceOpened) file.document.dispose();
    return;
  }
  switch (file) {
    case PdfSourceGone():
      return say(PdfSourceViewer.goneMessage);
    case PdfSourceUnreadable():
      return say(PdfSourceViewer.cannotOpenMessage);
    case PdfSourceOpened(:final document):
      try {
        await showDialog<void>(
          context: context,
          useSafeArea: false,
          builder: (context) => Dialog.fullscreen(
            child: PdfSourceViewer(name: name, document: document),
          ),
        );
      } finally {
        document.dispose();
      }
  }
}

/// The viewer's page: the source's name, Close, and pdfrx's own viewer.
class PdfSourceViewer extends StatefulWidget {
  const PdfSourceViewer({super.key, required this.name, required this.document});

  static const viewerKey = Key('pdf-source-viewer');
  static const goneMessage =
      'This PDF is no longer on the phone. Import it again to open it.';
  static const cannotOpenMessage = "Can't open this PDF.";

  final String name;

  /// Owned by the caller.
  final PdfDocument document;

  @override
  State<PdfSourceViewer> createState() => _PdfSourceViewerState();
}

class _PdfSourceViewerState extends State<PdfSourceViewer> {
  late final _documentRef =
      PdfDocumentRefDirect(widget.document, autoDispose: false);

  @override
  Widget build(BuildContext context) => Scaffold(
        key: PdfSourceViewer.viewerKey,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        body: PdfViewer(_documentRef),
      );
}

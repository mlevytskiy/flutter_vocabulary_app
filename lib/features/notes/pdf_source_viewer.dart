import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/link/link_fetcher.dart';
import '../../core/link/link_import_messages.dart';
import '../../core/providers.dart';
import '../words/widgets/link_opening_dialog.dart';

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

/// Opens a downloaded PDF's [bytes] in memory ([PdfDocument.openData]); like
/// [PdfSourceOpener], [openPdfSourceData] in tests. Never written to a file.
typedef PdfSourceDataOpener = Future<PdfSourceFile> Function(Uint8List bytes, String name);

/// Opens [bytes] with pdfrx, which must be initialised already. Never throws.
Future<PdfSourceFile> openPdfSourceData(Uint8List bytes, String name) async {
  try {
    return PdfSourceOpened(await PdfDocument.openData(bytes, sourceName: name));
  } on PdfPasswordException {
    return const PdfSourceUnreadable();
  } catch (e) {
    debugPrint('VOCAB: link PDF open failed ($e)');
    return const PdfSourceUnreadable();
  }
}

Future<PdfSourceFile> _openDataInApp(Uint8List bytes, String name) async {
  await pdfrxFlutterInitialize();
  return openPdfSourceData(bytes, name);
}

/// The PDF a PDF source links to (words-from-pdf AC-27, owner 2026-11-20),
/// opened from its picture on the Notes page: a plain full-screen viewer,
/// read-only, with Close and the source's [name] in the top bar, no
/// highlights. [fileUrl] is the source's `url` (`file://…`); when it is
/// missing or no file is there, or the file cannot be opened, a message
/// says so instead. A PDF found by link keeps its web address
/// (words-from-link AC-14, ADR-0006): it is downloaded again with
/// [linkFetcherProvider] (the checked probe, at most 50 MB within 60 s),
/// kept only in memory and opened with [openData];
/// when that fails, [PdfSourceViewer.linkGoneMessage] says so.
Future<void> showPdfSourceViewer(BuildContext context,
    {required String name,
    String? fileUrl,
    PdfSourceOpener? open,
    PdfSourceDataOpener? openData}) async {
  void say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
  final uri = fileUrl == null ? null : Uri.tryParse(fileUrl.trim());
  final fromLink = uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  if (uri == null || !(fromLink || uri.isScheme('file'))) {
    return say(PdfSourceViewer.goneMessage);
  }
  final PdfSourceFile file;
  if (fromLink) {
    final fetcher = ProviderScope.containerOf(context, listen: false).read(linkFetcherProvider);
    final cancel = CancelToken();
    // "Opening link…" with Cancel while it downloads (AC-11, AC-14).
    final outcome = await showLinkOpeningDialog<LinkProbe>(
      context,
      work: fetcher.probe(uri, cancel: cancel),
      onCancel: cancel.cancel,
    );
    if (!context.mounted) return;
    final probe = switch (outcome) {
      LinkOpened(:final value) => value,
      LinkOpenFailed() => const LinkFailure(LinkFailureKind.cannotOpen),
      LinkOpenCancelled() => null,
    };
    if (probe == null) return; // cancelled: nothing said
    file = probe is LinkPdf
        ? await (openData ?? _openDataInApp)(probe.bytes, probe.name)
        : const PdfSourceGone();
  } else {
    file = await (open ?? _openInApp)(uri.toFilePath());
  }
  if (!context.mounted) {
    if (file is PdfSourceOpened) file.document.dispose();
    return;
  }
  switch (file) {
    case PdfSourceGone():
    case PdfSourceUnreadable() when fromLink:
      return say(fromLink ? PdfSourceViewer.linkGoneMessage : PdfSourceViewer.goneMessage);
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
  static const linkGoneMessage = LinkImportMessages.linkGone;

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

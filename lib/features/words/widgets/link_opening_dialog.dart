import 'package:flutter/material.dart';

/// How the Opening link… dialog ended.
sealed class LinkOpening<T> {
  const LinkOpening();
}

/// The work finished with [value].
final class LinkOpened<T> extends LinkOpening<T> {
  const LinkOpened(this.value);
  final T value;
}

/// The work failed with [error].
final class LinkOpenFailed<T> extends LinkOpening<T> {
  const LinkOpenFailed(this.error);
  final Object error;
}

/// Cancel or Back (words-from-link AC-11): [onCancel] was called and a later
/// result is ignored.
final class LinkOpenCancelled<T> extends LinkOpening<T> {
  const LinkOpenCancelled();
}

/// "Opening link…" (words-from-link SCR-03): the PDF progress dialog's look,
/// an indeterminate bar and Cancel. It closes when [work] completes or
/// fails. Cancel or the back gesture call [onCancel] (which stops the work)
/// and close it as cancelled. The barrier does not dismiss it. [hidden] (the
/// page reader's host, 1×1 and unseen) is kept in the dialog while it shows.
Future<LinkOpening<T>> showLinkOpeningDialog<T>(
  BuildContext context, {
  required Future<T> work,
  required VoidCallback onCancel,
  Widget? hidden,
  String title = 'Opening link…',
}) async {
  work.ignore();
  final outcome = await showDialog<LinkOpening<T>>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (context) =>
        _LinkOpeningDialog<T>(
            work: work, onCancel: onCancel, hidden: hidden, title: title),
  );
  return outcome ?? LinkOpenCancelled<T>();
}

class _LinkOpeningDialog<T> extends StatefulWidget {
  const _LinkOpeningDialog(
      {required this.work,
      required this.onCancel,
      this.hidden,
      this.title = 'Opening link…'});
  final String title;
  final Future<T> work;
  final VoidCallback onCancel;
  final Widget? hidden;

  @override
  State<_LinkOpeningDialog<T>> createState() => _LinkOpeningDialogState<T>();
}

class _LinkOpeningDialogState<T> extends State<_LinkOpeningDialog<T>> {
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    widget.work.then(
      (r) => _close(LinkOpened<T>(r)),
      onError: (Object e) => _close(LinkOpenFailed<T>(e)),
    );
  }

  void _close(LinkOpening<T> outcome) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(outcome);
  }

  void _cancel() {
    if (_closed) return;
    widget.onCancel();
    _close(LinkOpenCancelled<T>());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<LinkOpening<T>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: AlertDialog(
        title: Text(widget.title),
        content: widget.hidden == null
            ? const LinearProgressIndicator()
            : Stack(clipBehavior: Clip.none, children: [
                const LinearProgressIndicator(),
                Positioned(left: 0, top: 0, child: widget.hidden!),
              ]),
        actions: [
          TextButton(onPressed: _cancel, child: const Text('Cancel')),
        ],
      ),
    );
  }
}

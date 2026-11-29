import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/clone/pending_scan.dart';
import '../../core/clone/shared_page_link.dart';
import '../../core/services/app_settings.dart';

/// Builds the camera view. [onCode] gets each code's text, [onDenied] is
/// called when the camera is refused. Tests pass a fake one.
typedef QrCameraBuilder = Widget Function(
    BuildContext context, ValueChanged<String> onCode, VoidCallback onDenied);

/// "Scan QR code" (clone-shared-collection SCR-05, AC-06..AC-08): the camera
/// view and a hint. A shared page's link stores its id as the pending scan
/// and closes the page; anything else shows a banner and the page stays.
class ScanQrScreen extends ConsumerStatefulWidget {
  const ScanQrScreen({super.key, this.cameraBuilder, this.openSettings});

  final QrCameraBuilder? cameraBuilder;

  /// Opens the phone's settings page of this app; defaults to the
  /// `vocab/app_settings` channel (and iOS Settings).
  final Future<bool> Function()? openSettings;

  @override
  ConsumerState<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends ConsumerState<ScanQrScreen>
    with WidgetsBindingObserver {
  bool _denied = false;
  bool _foreign = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the phone's settings: try the camera again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _denied) {
      setState(() => _denied = false);
    }
  }

  void _onCode(String raw) {
    if (_done || !mounted) return;
    final id = sharedPageIdFromLink(raw);
    if (id == null) {
      setState(() => _foreign = true);
      return;
    }
    _done = true;
    ref.read(pendingScanProvider.notifier).set(id);
    if (context.canPop()) context.pop();
  }

  void _onDenied() {
    if (mounted && !_denied) setState(() => _denied = true);
  }

  Widget _camera(BuildContext context) =>
      (widget.cameraBuilder ?? _mobileScanner)(context, _onCode, _onDenied);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR code')),
      body: _denied
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.no_photography_outlined,
                        size: 64, color: scheme.outline),
                    const SizedBox(height: 16),
                    const Text(
                      "Scanning needs the camera. Allow it in the phone's settings.",
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => (widget.openSettings ?? openAppSettings)(),
                      child: const Text('Open settings'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                if (_foreign)
                  const MaterialBanner(
                    content: Text('This QR code is not a shared word list'),
                    actions: [SizedBox.shrink()],
                  ),
                Expanded(child: _camera(context)),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text("Point the camera at a shared page's QR code"),
                ),
              ],
            ),
    );
  }
}

Widget _mobileScanner(
    BuildContext context, ValueChanged<String> onCode, VoidCallback onDenied) {
  return MobileScanner(
    onDetect: (capture) {
      for (final code in capture.barcodes) {
        final value = code.rawValue;
        if (value != null) onCode(value);
      }
    },
    errorBuilder: (context, error) {
      if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onDenied());
      }
      return const SizedBox.shrink();
    },
  );
}

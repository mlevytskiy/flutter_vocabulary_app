import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/clone/pending_scan.dart';
import '../../core/clone/shared_page_link.dart';
import '../../core/services/app_settings.dart';
import '../../core/theme/app_decor.dart';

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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  bool _denied = false;
  bool _foreign = false;
  bool _done = false;

  /// Plays once a shared list's code is read: the brackets turn green, the
  /// square fills lightly, the hint says so; then the page closes.
  late final AnimationController _found = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _found.dispose();
    super.dispose();
  }

  /// Back from the phone's settings: try the camera again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _denied) {
      setState(() => _denied = false);
    }
  }

  Future<void> _onCode(String raw) async {
    if (_done || !mounted) return;
    final id = sharedPageIdFromLink(raw);
    if (id == null) {
      if (!_foreign) HapticFeedback.lightImpact();
      setState(() => _foreign = true);
      return;
    }
    _done = true;
    HapticFeedback.mediumImpact();
    setState(() => _foreign = false);
    await _found.forward();
    if (!mounted) return;
    // Close this page first: setting the pending scan makes the app open
    // its "Opening shared list…" dialog at once, and a pop after that would
    // close the dialog instead of this page.
    final pending = ref.read(pendingScanProvider.notifier);
    if (context.canPop()) context.pop();
    pending.set(id);
  }

  void _onDenied() {
    if (mounted && !_denied) setState(() => _denied = true);
  }

  Widget _camera(BuildContext context, Rect window) {
    final builder = widget.cameraBuilder;
    if (builder != null) return builder(context, _onCode, _onDenied);
    return _mobileScanner(context, _onCode, _onDenied);
  }

  /// The camera filling the page, dimmed outside a centred square with
  /// corner brackets, and the hint under the square. The square is a guide:
  /// the whole picture is scanned.
  Widget _scanView(BuildContext context) {
    final decor = AppDecor.of(context);
    return LayoutBuilder(builder: (context, box) {
      final side = (box.maxWidth * 0.7).clamp(160.0, 280.0).toDouble();
      final window = Rect.fromLTWH(
        (box.maxWidth - side) / 2,
        ((box.maxHeight - side) / 2 - 32).clamp(16.0, double.infinity),
        side,
        side,
      );
      return Stack(
        children: [
          Positioned.fill(child: _camera(context, window)),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _found,
                builder: (context, _) => CustomPaint(
                  key: const Key('scan-overlay'),
                  painter: _ScanOverlayPainter(
                    window: window,
                    scrim: decor.scanScrim,
                    frame: Color.lerp(
                        decor.scanFrame, decor.scanFound, _found.value)!,
                    fill:
                        decor.scanFound.withValues(alpha: 0.22 * _found.value),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: window.bottom + 24,
            child: Text(
              _done
                  ? 'QR code found. Opening…'
                  : "Point the camera at a shared page's QR code",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: _done ? decor.scanFound : decor.scanFrame,
                  fontWeight: _done ? FontWeight.w600 : null),
            ),
          ),
        ],
      );
    });
  }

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
                      onPressed: () =>
                          (widget.openSettings ?? openAppSettings)(),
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
                Expanded(child: _scanView(context)),
              ],
            ),
    );
  }
}

Widget _mobileScanner(BuildContext context, ValueChanged<String> onCode,
        VoidCallback onDenied) =>
    _LiveCamera(onCode: onCode, onDenied: onDenied);

/// The real camera, set up to focus on a QR code held close: the back lens
/// that focuses closest (on phones with several, e.g. newer iPhones whose
/// main lens cannot focus at a few centimetres), QR codes only, auto-zoom on a far code (Android) and tap to focus.
class _LiveCamera extends StatefulWidget {
  const _LiveCamera({
    required this.onCode,
    required this.onDenied,
  });

  final ValueChanged<String> onCode;
  final VoidCallback onDenied;

  @override
  State<_LiveCamera> createState() => _LiveCameraState();
}

class _LiveCameraState extends State<_LiveCamera> {
  MobileScannerController? _controller;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    var lens = CameraLensType.any;
    final probe = MobileScannerController(autoStart: false);
    try {
      final best = await probe.getBestCloseRangeScanningLens();
      final supported =
          await probe.getSupportedLenses(facing: CameraFacing.back);
      debugPrint('[scan] closest-focus lens $best, supported $supported');
      if (best != null && supported.contains(best)) lens = best;
    } catch (e) {
      debugPrint('[scan] lens query failed: $e');
      // No lens info on this platform: the default camera.
    } finally {
      await probe.dispose();
    }
    if (!mounted) return;
    debugPrint('[scan] starting camera with lens $lens');
    setState(() => _controller = MobileScannerController(
          lensType: lens,
          formats: const [BarcodeFormat.qrCode],
          autoZoom: true,
        ));
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.expand();
    return MobileScanner(
      controller: controller,
      tapToFocus: true,
      onDetect: (capture) {
        debugPrint('[scan] ${capture.barcodes.length} code(s)');
        for (final code in capture.barcodes) {
          final value = code.rawValue;
          debugPrint('[scan] ${code.format} raw=$value');
          if (value != null) widget.onCode(value);
        }
      },
      errorBuilder: (context, error) {
        debugPrint('[scan] camera error ${error.errorCode}: '
            '${error.errorDetails?.message}');
        if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => widget.onDenied());
        }
        return const SizedBox.shrink();
      },
    );
  }
}

/// Dims everything but [window] and draws white corner brackets on it.
class _ScanOverlayPainter extends CustomPainter {
  _ScanOverlayPainter({
    required this.window,
    required this.scrim,
    required this.frame,
    required this.fill,
  });

  final Rect window;
  final Color scrim;
  final Color frame;
  final Color fill;

  static const _radius = 20.0;
  static const _arm = 32.0;
  static const _stroke = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final hole =
        RRect.fromRectAndRadius(window, const Radius.circular(_radius));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(hole),
      ),
      Paint()..color = scrim,
    );
    if (fill.a > 0) canvas.drawRRect(hole, Paint()..color = fill);

    final paint = Paint()
      ..color = frame
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    final r = window;
    const d = _radius * 2;
    // Each corner: a straight arm, the rounded corner, the other arm.
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top + _arm)
        ..lineTo(r.left, r.top + _radius)
        ..arcTo(Rect.fromLTWH(r.left, r.top, d, d), math.pi, math.pi / 2, false)
        ..lineTo(r.left + _arm, r.top)
        ..moveTo(r.right - _arm, r.top)
        ..lineTo(r.right - _radius, r.top)
        ..arcTo(Rect.fromLTWH(r.right - d, r.top, d, d), -math.pi / 2,
            math.pi / 2, false)
        ..lineTo(r.right, r.top + _arm)
        ..moveTo(r.right, r.bottom - _arm)
        ..lineTo(r.right, r.bottom - _radius)
        ..arcTo(Rect.fromLTWH(r.right - d, r.bottom - d, d, d), 0, math.pi / 2,
            false)
        ..lineTo(r.right - _arm, r.bottom)
        ..moveTo(r.left + _arm, r.bottom)
        ..lineTo(r.left + _radius, r.bottom)
        ..arcTo(Rect.fromLTWH(r.left, r.bottom - d, d, d), math.pi / 2,
            math.pi / 2, false)
        ..lineTo(r.left, r.bottom - _arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ScanOverlayPainter old) =>
      old.window != window ||
      old.scrim != scrim ||
      old.frame != frame ||
      old.fill != fill;
}

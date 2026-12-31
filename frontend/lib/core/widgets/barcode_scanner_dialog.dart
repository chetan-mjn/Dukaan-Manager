import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../design/app_colors.dart';
import '../design/app_spacing.dart';
import '../network/api_exception.dart';

typedef BarcodeHandler = Future<BarcodeScanFeedback> Function(String barcode);

class BarcodeScanGate {
  BarcodeScanGate({this.cooldown = const Duration(milliseconds: 1200)});

  final Duration cooldown;
  final Map<String, DateTime> _lastScannedAt = {};

  bool shouldAccept(String barcode, {DateTime? now}) {
    final value = barcode.trim();
    if (value.isEmpty) return false;

    final scannedAt = now ?? DateTime.now();
    _lastScannedAt.removeWhere(
      (_, previous) => scannedAt.difference(previous) >= cooldown,
    );
    final previous = _lastScannedAt[value];
    if (previous != null && scannedAt.difference(previous) < cooldown) {
      return false;
    }
    _lastScannedAt[value] = scannedAt;
    return true;
  }
}

class BarcodeScanFeedback {
  const BarcodeScanFeedback(this.message, {this.isUnknown = false});

  final String message;
  final bool isUnknown;
}

Future<String?> showBarcodeScanner(
  BuildContext context, {
  BarcodeHandler? onBarcodeDetected,
  BarcodeHandler? onUnknownBarcode,
}) {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.fuchsia)) {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera scanning unavailable'),
        content: const Text(
          'Barcode scanning requires a supported camera device. You can still '
          'enter or search for a barcode manually.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  return showDialog<String>(
    context: context,
    useSafeArea: false,
    builder: (context) => _BarcodeScannerDialog(
      onBarcodeDetected: onBarcodeDetected,
      onUnknownBarcode: onUnknownBarcode,
    ),
  );
}

class _BarcodeScannerDialog extends StatefulWidget {
  const _BarcodeScannerDialog({
    required this.onBarcodeDetected,
    required this.onUnknownBarcode,
  });

  final BarcodeHandler? onBarcodeDetected;
  final BarcodeHandler? onUnknownBarcode;

  @override
  State<_BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<_BarcodeScannerDialog> {
  final _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
    ],
  );
  final _scanGate = BarcodeScanGate();
  bool _isProcessing = false;
  bool _isRegistering = false;
  String? _feedback;
  String? _unknownBarcode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    String? barcode;
    for (final detected in capture.barcodes) {
      final value = detected.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        barcode = value;
        break;
      }
    }
    if (barcode == null) return;
    if (!_scanGate.shouldAccept(barcode)) return;

    HapticFeedback.selectionClick();
    final handler = widget.onBarcodeDetected;
    if (handler == null) {
      if (mounted) Navigator.pop(context, barcode);
      return;
    }

    setState(() {
      _isProcessing = true;
      _feedback = 'Looking up barcode…';
      _unknownBarcode = null;
    });
    try {
      final result = await handler(barcode);
      if (!mounted) return;
      setState(() {
        _feedback = result.message;
        _unknownBarcode = result.isUnknown ? barcode : null;
      });
      if (!result.isUnknown) HapticFeedback.lightImpact();
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _feedback = error is ApiException
              ? error.message
              : 'Could not process this barcode. Please try again.';
          _unknownBarcode = null;
        });
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _registerUnknownBarcode() async {
    final barcode = _unknownBarcode;
    final handler = widget.onUnknownBarcode;
    if (barcode == null || handler == null || _isRegistering) return;

    setState(() {
      _isRegistering = true;
      _isProcessing = true;
      _unknownBarcode = null;
      _feedback = 'Opening product registration…';
    });
    try {
      final result = await handler(barcode);
      if (mounted) {
        setState(() => _feedback = result.message);
        if (!result.isUnknown) HapticFeedback.lightImpact();
      }
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _feedback = error is ApiException
              ? error.message
              : 'Could not register this product. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRegistering = false;
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.onBarcodeDetected == null ? 'Scan barcode' : 'Scan products',
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) => IconButton(
              tooltip: state.torchState == TorchState.on
                  ? 'Turn flashlight off'
                  : 'Turn flashlight on',
              onPressed: state.torchState == TorchState.unavailable
                  ? null
                  : _controller.toggleTorch,
              icon: Icon(
                state.torchState == TorchState.on
                    ? Icons.flash_on_outlined
                    : Icons.flash_off_outlined,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Close scanner',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) => _ScannerError(
                    message:
                        error.errorCode ==
                            MobileScannerErrorCode.permissionDenied
                        ? 'Camera access is required to scan barcodes. Enable it '
                              'in Settings > Apps > Dukaan Manager > Permissions.'
                        : error.errorCode == MobileScannerErrorCode.unsupported
                        ? 'No supported camera is available on this device.'
                        : error.errorCode.message,
                  ),
                  overlayBuilder: (context, constraints) => Center(
                    child: Container(
                      width: constraints.maxWidth * 0.78,
                      height: constraints.maxHeight * 0.24,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.sage, width: 3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: AppColors.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _feedback ??
                          (widget.onBarcodeDetected == null
                              ? 'Align a product barcode inside the frame.'
                              : 'Scan a barcode to add a product. Keep scanning '
                                    'to add more items.'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (_isProcessing || _isRegistering) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const LinearProgressIndicator(color: AppColors.primary),
                    ],
                    if (_unknownBarcode != null &&
                        widget.onUnknownBarcode != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      FilledButton.icon(
                        onPressed: _isRegistering
                            ? null
                            : _registerUnknownBarcode,
                        icon: const Icon(Icons.add_box_outlined),
                        label: const Text('Register product'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Colors.white),
        ),
      ),
    ),
  );
}

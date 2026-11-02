import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'widgets/myhealth_ui.dart';

/// Camera QR scanner for facility passes, patient identity codes, share tokens
/// and vault backups.
///
/// Every scan path has a manual fallback: camera permission can be refused and
/// the web build downloads its decoder library on first use, so the screen
/// always lets the user type or paste the code instead.
class MyHealthQrScannerScreen extends StatefulWidget {
  static const String defaultInstructions =
      'Point the camera at a HealthOS EMR facility or myHealth QR code.';

  final String title;
  final String instructions;

  const MyHealthQrScannerScreen({
    super.key,
    this.title = 'Scan Code',
    this.instructions = defaultInstructions,
  });

  /// Opens the scanner and resolves to the raw decoded text (or null).
  static Future<String?> scan(
    BuildContext context, {
    String title = 'Scan Code',
    String instructions = defaultInstructions,
  }) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => MyHealthQrScannerScreen(
          title: title,
          instructions: instructions,
        ),
      ),
    );
  }

  @override
  State<MyHealthQrScannerScreen> createState() =>
      _MyHealthQrScannerScreenState();
}

class _MyHealthQrScannerScreenState extends State<MyHealthQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
    torchEnabled: false,
  );
  final TextEditingController _manualController = TextEditingController();
  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _manualController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _complete(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty || _handled) return;
    _handled = true;
    Navigator.of(context).pop(value);
  }

  static String _cameraMessage(MobileScannerErrorCode code) {
    return switch (code) {
      MobileScannerErrorCode.permissionDenied =>
        'Camera permission was denied. Allow camera access in system settings, or type the code text below.',
      MobileScannerErrorCode.unsupported =>
        'This device does not support camera scanning. Type the code text below instead.',
      _ =>
        'The camera could not start on this device. Type the code text below instead.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Text(
          widget.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _torchOn ? 'Turn torch off' : 'Turn torch on',
            onPressed: () async {
              await _controller.toggleTorch();
              if (mounted) setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: GSSpacing.phonePagePadding,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _controller,
                        fit: BoxFit.cover,
                        onDetect: (capture) {
                          if (capture.barcodes.isEmpty) return;
                          _complete(capture.barcodes.first.rawValue);
                        },
                        errorBuilder: (context, error) => ColoredBox(
                          color: brand.primary,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(GSSpacing.lg),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.no_photography_outlined,
                                    size: 48,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(height: GSSpacing.md),
                                  Text(
                                    _cameraMessage(error.errorCode),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        placeholderBuilder: (context) => ColoredBox(
                          color: brand.primary,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const ScannerFrameOverlay(),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                GSSpacing.base,
                GSSpacing.phonePagePadding,
                GSSpacing.base,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.instructions,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 14,
                      height: 1.4,
                      color: brand.muted,
                    ),
                  ),
                  const SizedBox(height: GSSpacing.md),
                  TextField(
                    controller: _manualController,
                    minLines: 2,
                    maxLines: 4,
                    style: const TextStyle(fontSize: 15),
                    decoration: const InputDecoration(
                      labelText: 'Or type / paste the code text',
                      hintText: 'e.g. MYHEALTH:RIDGE-2026-PASS-9988',
                    ),
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                      ),
                    ),
                    onPressed: () => _complete(_manualController.text),
                    icon: const Icon(Icons.check_rounded, size: 22),
                    label: const Text(
                      'Use This Code',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  const MyHealthInfoBanner(
                    message:
                        'Camera scanning needs permission on this device. If it is unavailable, the code text entry above always works.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Corner markers drawn over the camera preview, matching the prototype's
/// scanning frame.
class ScannerFrameOverlay extends StatelessWidget {
  const ScannerFrameOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    const marker = 26.0;
    const thickness = 4.0;
    final colour = Colors.white.withValues(alpha: 0.9);

    Widget corner(
      Alignment alignment, {
      required bool top,
      required bool left,
    }) {
      return Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.all(GSSpacing.lg),
          child: SizedBox(
            width: marker,
            height: marker,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: top
                      ? BorderSide(color: colour, width: thickness)
                      : BorderSide.none,
                  bottom: !top
                      ? BorderSide(color: colour, width: thickness)
                      : BorderSide.none,
                  left: left
                      ? BorderSide(color: colour, width: thickness)
                      : BorderSide.none,
                  right: !left
                      ? BorderSide(color: colour, width: thickness)
                      : BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        corner(Alignment.topLeft, top: true, left: true),
        corner(Alignment.topRight, top: true, left: false),
        corner(Alignment.bottomLeft, top: false, left: true),
        corner(Alignment.bottomRight, top: false, left: false),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Align QR code in frame',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

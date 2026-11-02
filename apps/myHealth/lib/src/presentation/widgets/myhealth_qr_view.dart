import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/myhealth_qr.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

/// Renders a real, scannable QR symbol for [payload].
///
/// Error correction level M is used so a slightly smudged print or a low-cost
/// camera still resolves the code. When the payload exceeds what one QR symbol
/// can hold, the widget renders explicit guidance instead of an unscannable
/// code.
class MyHealthQrView extends StatelessWidget {
  final String payload;
  final double size;
  final String? caption;
  final bool showSizeHint;

  const MyHealthQrView({
    super.key,
    required this.payload,
    this.size = 220,
    this.caption,
    this.showSizeHint = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final fit = QrCapacity.evaluate(payload);

    if (!fit.fits) {
      return Container(
        padding: const EdgeInsets.all(GSSpacing.base),
        decoration: BoxDecoration(
          color: brand.highlight.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: brand.highlight.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: brand.highlight),
                const SizedBox(width: GSSpacing.sm),
                Expanded(
                  child: Text(
                    'Cannot fit in one QR code',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: brand.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: GSSpacing.sm),
            Text(
              fit.guidance,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 14,
                height: 1.4,
                color: brand.text,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(GSSpacing.sm),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border, width: 1.2),
          ),
          child: QrImageView(
            data: payload,
            version: QrVersions.auto,
            size: size,
            gapless: true,
            padding: const EdgeInsets.all(GSSpacing.sm),
            backgroundColor: Colors.white,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            semanticsLabel: caption ?? 'myHealth QR code',
            eyeStyle: QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: brand.primary,
            ),
            dataModuleStyle: QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: brand.primary,
            ),
            errorStateBuilder: (context, error) => SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Text(
                  'This code cannot be rendered. Reduce the amount of data selected.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: brand.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: GSSpacing.sm),
          Text(
            caption!,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: brand.text,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (showSizeHint) ...[
          const SizedBox(height: 4),
          Text(
            fit.guidance,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: fit.comfortable ? brand.muted : brand.highlight,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

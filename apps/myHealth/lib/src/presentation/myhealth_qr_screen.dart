import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'widgets/myhealth_qr_view.dart';
import 'widgets/myhealth_ui.dart';

/// A labelled value shown under a QR code.
class MyHealthQrDetail {
  final String label;
  final String value;

  const MyHealthQrDetail({required this.label, required this.value});
}

/// Full-screen presentation of a real QR code with its payload details.
///
/// Used for the patient ID card, the emergency card, dependant passes, facility
/// pairing fixtures and time-locked offline share tokens.
class MyHealthQrScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String payload;
  final List<MyHealthQrDetail> details;
  final String? contractLabel;
  final String? notice;
  final Widget? footer;

  const MyHealthQrScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.payload,
    this.details = const [],
    this.contractLabel,
    this.notice,
    this.footer,
  });

  @override
  State<MyHealthQrScreen> createState() => _MyHealthQrScreenState();
}

class _MyHealthQrScreenState extends State<MyHealthQrScreen> {
  bool _copied = false;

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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: GSSpacing.phonePagePadding,
            vertical: GSSpacing.base,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  height: 1.45,
                  color: brand.muted,
                ),
              ),
              const SizedBox(height: GSSpacing.lg),
              Center(
                child: MyHealthQrView(
                  payload: widget.payload,
                  caption: widget.contractLabel,
                ),
              ),
              if (widget.notice != null) ...[
                const SizedBox(height: GSSpacing.base),
                MyHealthInfoBanner(message: widget.notice!),
              ],
              if (widget.details.isNotEmpty) ...[
                const SizedBox(height: GSSpacing.lg),
                MyHealthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var index = 0;
                          index < widget.details.length;
                          index++) ...[
                        if (index > 0) const Divider(height: GSSpacing.lg),
                        Text(
                          widget.details[index].label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: brand.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        SelectableText(
                          widget.details[index].value,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: brand.text,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.lg),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(brand.buttonRadius),
                  ),
                ),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.payload));
                  if (mounted) setState(() => _copied = true);
                },
                icon: Icon(
                  _copied ? Icons.check : Icons.copy_rounded,
                  size: 22,
                ),
                label: Text(
                  _copied ? 'Code Copied' : 'Copy Code Payload',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (widget.footer != null) ...[
                const SizedBox(height: GSSpacing.base),
                widget.footer!,
              ],
              const SizedBox(height: GSSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

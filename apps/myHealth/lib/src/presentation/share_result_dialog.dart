import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shows the produced `myhealth-share/v1` payload after the patient created a
/// share bundle, with a copy-to-clipboard action for handing it to the
/// ClinicOS clerk or importing via a file/QR.
class ShareResultDialog extends StatefulWidget {
  final String payload;

  const ShareResultDialog({super.key, required this.payload});

  @override
  State<ShareResultDialog> createState() => _ShareResultDialogState();
}

class _ShareResultDialogState extends State<ShareResultDialog> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text(
        'Share Bundle Ready',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This versioned payload (${'myhealth-share/v1'}) is saved to your share history. Hand it to your healthcare facility clerk — they import it to create or update your record.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Text(
                    _copied ? 'Payload copied to clipboard' : widget.payload,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 14,
                    overflow: TextOverflow.fade,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(80, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done', style: TextStyle(fontSize: 16)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(120, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: widget.payload));
            setState(() => _copied = true);
          },
          child: Text(
            _copied ? 'Copied ✓' : 'Copy Payload',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
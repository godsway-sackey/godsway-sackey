import 'package:flutter/material.dart';

/// First-time staff device enrolment route, separate from returning login.
///
/// Import is intentionally not allowed to alter facility or worker state until
/// issuer authentication can be checked independently of the file contents.
/// The previous self-contained HMAC token carries its own signing key and
/// cannot be an authoritative credential for clinical permissions.
class OfflineStaffImportPage extends StatelessWidget {
  const OfflineStaffImportPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        title: const Text('Import staff access'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to device setup',
          onPressed: onBack,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.file_download_outlined,
                    size: 56, color: scheme.primary),
                  const SizedBox(height: 16),
                  Text('Use your facility access file',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your administrator provides a separate encrypted '
                    'access file for your account and this device. '
                    'Once enrolled, you will sign in using your local PIN.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.07),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.28)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Secure offline enrolment is being completed. '
                            'This version cannot import staff access files '
                            'until administrator-issued signatures can be '
                            'verified independently. No credentials or '
                            'patient records have been changed.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    key: const Key('healthos_import_file_disabled'),
                    onPressed: null,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('Import encrypted access file'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onBack,
                    child: const Text('Back'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

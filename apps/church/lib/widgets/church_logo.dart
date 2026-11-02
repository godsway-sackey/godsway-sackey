import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/church_demo_store.dart';

/// Displays a church logo from device upload (base64 data), URL, or fallback church emblem.
class ChurchLogoDisplay extends StatelessWidget {
  const ChurchLogoDisplay({
    super.key,
    this.logoValue,
    this.size = 48,
    this.borderRadius,
  });

  final String? logoValue;
  final double size;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(size * 0.22);
    final val = logoValue?.trim();

    Widget content;
    if (val != null && val.isNotEmpty) {
      if (val.startsWith('http://') || val.startsWith('https://')) {
        content = Image.network(
          val,
          fit: BoxFit.cover,
          width: size,
          height: size,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.church_outlined, size: size * 0.58, color: GsColors.purple),
        );
      } else if (val.startsWith('data:image') || val.length > 50) {
        try {
          final comma = val.indexOf(',');
          final bytes = base64Decode(comma != -1 ? val.substring(comma + 1) : val);
          content = Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: size,
            height: size,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.church_outlined, size: size * 0.58, color: GsColors.purple),
          );
        } catch (_) {
          content = Icon(Icons.church_outlined, size: size * 0.58, color: GsColors.purple);
        }
      } else {
        content = Icon(Icons.church_outlined, size: size * 0.58, color: GsColors.purple);
      }
    } else {
      content = Icon(Icons.church_outlined, size: size * 0.58, color: GsColors.purple);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: GsColors.softPurple,
        borderRadius: radius,
        border: Border.all(color: GsColors.purple.withValues(alpha: 0.25), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: content,
    );
  }
}

/// Allows direct upload of church logo from device gallery or camera.
class ChurchLogoUploadPage extends StatefulWidget {
  const ChurchLogoUploadPage({super.key, required this.store, this.imagePicker});
  final ChurchDemoStore store;
  final ImagePicker? imagePicker;

  @override
  State<ChurchLogoUploadPage> createState() => _ChurchLogoUploadPageState();
}

class _ChurchLogoUploadPageState extends State<ChurchLogoUploadPage> {
  late String? _currentLogo = widget.store.churchLogo;
  String? _pickedFileName;
  bool _isLoading = false;

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _isLoading = true);
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (file == null) {
        setState(() => _isLoading = false);
        return;
      }

      final bytes = await file.readAsBytes();
      final base64String = 'data:image/png;base64,${base64Encode(bytes)}';

      setState(() {
        _currentLogo = base64String;
        _pickedFileName = file.name;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not access image: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Church Logo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Live preview card
          GsPanel(
            child: Column(
              children: [
                const Text(
                  'Logo Preview',
                  style: TextStyle(fontSize: 13, color: GsColors.muted, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChurchLogoDisplay(logoValue: _currentLogo, size: 84),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.store.churchName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: GsColors.ink),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _currentLogo != null
                                ? (_pickedFileName != null ? 'Selected: $_pickedFileName' : 'Custom logo active')
                                : 'Default church emblem',
                            style: TextStyle(
                              fontSize: 13,
                              color: _currentLogo != null ? GsColors.purple : GsColors.muted,
                              fontWeight: _currentLogo != null ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const GsSectionTitle('Upload Directly from Device'),
          const Text(
            'Select your church logo image file directly from your device photos, gallery, or storage.',
            style: TextStyle(fontSize: 14, color: GsColors.muted),
          ),
          const SizedBox(height: 14),

          // Upload action panel
          GsPanel(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: GsColors.softPurple.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: GsColors.purple.withValues(alpha: 0.35), width: 1.5),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.add_photo_alternate_outlined, size: 52, color: GsColors.purple),
                      const SizedBox(height: 12),
                      const Text(
                        'Upload Device Photo or Image',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.ink),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Supports PNG, JPEG, and WEBP formats directly from your device.',
                        style: TextStyle(fontSize: 13, color: GsColors.muted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(),
                        )
                      else ...[
                        GsLargeAction(
                          label: 'Choose from Gallery / Photos',
                          icon: Icons.photo_library_outlined,
                          onPressed: () => _pickImage(ImageSource.gallery),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(color: GsColors.line),
                          ),
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 20),
                          label: const Text('Take Photo with Camera'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          GsLargeAction(
            label: 'Save Church Logo',
            icon: Icons.check_circle_outline,
            onPressed: () {
              widget.store.updateChurchLogo(_currentLogo);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Church logo updated successfully.')),
              );
              Navigator.pop(context);
            },
          ),
          if (widget.store.churchLogo != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: GsColors.navActiveRed,
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: GsColors.line),
              ),
              onPressed: () {
                widget.store.updateChurchLogo(null);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Custom logo removed. Default emblem restored.')),
                );
                Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline, size: 20),
              label: const Text('Remove Logo & Use Default'),
            ),
          ],
        ],
      ),
    );
  }
}

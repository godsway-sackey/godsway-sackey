import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../services/xlsform_service.dart';

/// Export preview: XLSForm survey and choices CSV are separate sheets.
/// This screen does not claim to produce a fully functional XLSX workbook.
class XlsFormCsvPreviewPage extends StatelessWidget {
  const XlsFormCsvPreviewPage({super.key, required this.register});
  final RegisterDef register;

  @override
  Widget build(BuildContext context) {
    final survey = XlsFormService.exportToCsv(register);
    final choices = XlsFormService.exportChoicesToCsv(register);
    return Scaffold(
      appBar: AppBar(title: const Text('Register CSV Preview')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(register.name,
                  style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                const Text(
                  'These are preview CSV tables for the XLSForm survey and choices sheets, '
                  'not a validated XLSX workbook. Advanced question types require a full '
                  'XLSForm engine for data entry and verification.',
                ),
                const SizedBox(height: 18),
                _sheet(context, 'Survey sheet', survey, 'survey'),
                const SizedBox(height: 20),
                _sheet(context, 'Choices sheet', choices, 'choices'),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _sheet(BuildContext context, String title, String data, String key) =>
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
                TextButton.icon(
                  key: Key('emr_export_$key'),
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copy CSV'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: data));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$title copied')),
                      );
                    }
                  },
                ),
              ]),
              const Divider(),
              SelectableText(data,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ],
          ),
        ),
      );
}

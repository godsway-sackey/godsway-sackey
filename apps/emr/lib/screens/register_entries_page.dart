import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../services/export_service.dart';
import 'register_entry_form_page.dart';

class RegisterEntriesPage extends StatefulWidget {
  final EmrStore store;
  final RegisterDef register;

  const RegisterEntriesPage({
    super.key,
    required this.store,
    required this.register,
  });

  @override
  State<RegisterEntriesPage> createState() => _RegisterEntriesPageState();
}

class _RegisterEntriesPageState extends State<RegisterEntriesPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final entries = widget.store.getEntriesForRegister(widget.register.id);
        final canEdit = !widget.store.isReadOnly &&
            (widget.register.allowedRoles.isEmpty ||
                widget.register.allowedRoles.contains(widget.store.activeRole.name));
        final patientMap = {for (final p in widget.store.allPatients) p.id: p};

        final q = _searchQuery.trim().toLowerCase();
        final filtered = q.isEmpty
            ? entries
            : entries.where((e) {
                final p = e.patientId != null ? patientMap[e.patientId] : null;
                final pName = p?.fullName.toLowerCase() ?? '';
                final pCode = p?.patientCode.toLowerCase() ?? '';
                final valStr = e.values.values.join(' ').toLowerCase();
                return pName.contains(q) || pCode.contains(q) || valStr.contains(q);
              }).toList();

        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.register.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  '${widget.register.programTag} • ${entries.length} Entries',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.download_rounded),
                tooltip: 'Download Line List CSV',
                onPressed: () {
                  final csv = ExportService.exportRegisterLineList(
                    widget.register,
                    entries,
                    patientMap,
                  );
                  _showCsvPreviewDialog(context, csv);
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Search Filter
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search entries by patient or keyword...',
                    prefixIcon: const Icon(Icons.search_rounded, color: GsColors.crimson),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),

              // Entries List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_rounded, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isEmpty ? 'No entries recorded in this register' : 'No matching entries found',
                              style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final en = filtered[idx];
                          final patient = en.patientId != null ? patientMap[en.patientId] : null;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: ExpansionTile(
                              shape: const RoundedRectangleBorder(side: BorderSide.none),
                              tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              leading: CircleAvatar(
                                backgroundColor: GsColors.crimson.withOpacity(0.12),
                                child: Text(
                                  '#${idx + 1}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: GsColors.crimson, fontSize: 13),
                                ),
                              ),
                              title: Text(
                                patient != null ? patient.fullName : 'Non-Patient Record',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              subtitle: Text(
                                '${patient?.patientCode ?? ""} • ${en.timestamp.toLocal().toString().substring(0, 16)}',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Divider(),
                                      for (final field in widget.register.fields) ...[
                                        Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 2),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              SizedBox(
                                                width: 140,
                                                child: Text(
                                                  field.label,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  en.values[field.fieldKey]?.toString() ?? 'N/A',
                                                  style: const TextStyle(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton.icon(
                                          icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                          label: const Text('Delete Entry', style: TextStyle(color: Colors.red, fontSize: 12)),
                                          onPressed: !canEdit ? null : () {
                                            widget.store.deleteEntry(en.id);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Entry removed.')),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: GsColors.crimson,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('New Entry', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: !canEdit ? null : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RegisterEntryFormPage(
                    store: widget.store,
                    register: widget.register,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCsvPreviewDialog(BuildContext context, String csv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exported Line List (CSV)'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}


import 'package:flutter/material.dart';
import '../../domain/hts_models.dart';
import '../../data/hts_repository.dart';

class PatientSelectionView extends StatefulWidget {
  final HtsRepository repository;
  final ValueChanged<HtsPatientIdentity> onPatientSelected;

  const PatientSelectionView({
    super.key,
    required this.repository,
    required this.onPatientSelected,
  });

  @override
  State<PatientSelectionView> createState() => _PatientSelectionViewState();
}

class _PatientSelectionViewState extends State<PatientSelectionView> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<HtsPatientIdentity> _patients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    setState(() => _loading = true);
    final pts = await widget.repository.getPatients();
    if (mounted) {
      setState(() {
        _patients = pts;
        _loading = false;
      });
    }
  }

  List<HtsPatientIdentity> get _filteredPatients {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return _patients;
    return _patients.where((p) {
      final nameMatch = p.fullName.toLowerCase().contains(query);
      final folderMatch = p.folderNumber.toLowerCase().contains(query);
      final phoneMatch = p.phone?.toLowerCase().contains(query) ?? false;
      final cardMatch = p.ghanaCard?.toLowerCase().contains(query) ?? false;
      final nhisMatch = p.nhisNumber?.toLowerCase().contains(query) ?? false;
      return nameMatch || folderMatch || phoneMatch || cardMatch || nhisMatch;
    }).toList();
  }

  void _showAddClientModal() {
    final nameCtrl = TextEditingController();
    final folderCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final nhisCtrl = TextEditingController();
    final ghanaCardCtrl = TextEditingController();
    String sex = 'Female';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Register Client for HTS Encounter',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Client identity links to facility Master Patient Index',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Client Full Name *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: folderCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Registration / Folder / OPD Number *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.folder_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: sex,
                            decoration: const InputDecoration(
                              labelText: 'Sex *',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Female', child: Text('Female')),
                              DropdownMenuItem(value: 'Male', child: Text('Male')),
                            ],
                            onChanged: (v) {
                              if (v != null) setModalState(() => sex = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Age (Years) *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Traceable Address / Compound',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.home_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nhisCtrl,
                      decoration: const InputDecoration(
                        labelText: 'NHIS Number',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.card_membership_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ghanaCardCtrl,
                      decoration: const InputDecoration(
                        labelText: 'ECOWAS Ghana Card Number',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      icon: const Icon(Icons.check),
                      label: const Text('Save & Select Client'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () async {
                        final name = nameCtrl.text.trim();
                        final folder = folderCtrl.text.trim();
                        final age = int.tryParse(ageCtrl.text.trim()) ?? 25;
                        if (name.isEmpty || folder.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill in required fields (Name, Folder No)'),
                            ),
                          );
                          return;
                        }

                        final newPt = HtsPatientIdentity(
                          id: 'pt-hts-${DateTime.now().millisecondsSinceEpoch}',
                          fullName: name,
                          folderNumber: folder,
                          ageYears: age,
                          sex: sex,
                          phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                          address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
                          nhisNumber: nhisCtrl.text.trim().isEmpty ? null : nhisCtrl.text.trim(),
                          ghanaCard: ghanaCardCtrl.text.trim().isEmpty ? null : ghanaCardCtrl.text.trim(),
                        );

                        await widget.repository.savePatient(newPt);
                        Navigator.of(ctx).pop();
                        await _loadPatients();
                        widget.onPatientSelected(newPt);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Client Selection',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Search existing client or register to start HTS encounter',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            FilledButton.tonalIcon(
              onPressed: _showAddClientModal,
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Add Client'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search by name, folder #, Ghana card, phone...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 14),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_filteredPatients.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.person_search, size: 48, color: theme.colorScheme.outline),
                  const SizedBox(height: 12),
                  const Text('No matching clients found'),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _showAddClientModal,
                    icon: const Icon(Icons.person_add),
                    label: const Text('Register New Client'),
                  ),
                ],
              ),
            ),
          )
        else
          ..._filteredPatients.map((p) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => widget.onPatientSelected(p),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : '?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.fullName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Folder: ${p.folderNumber}  •  ${p.sex}, ${p.computedAgeYears} yrs',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () => widget.onPatientSelected(p),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(80, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: const Text('Select'),
                          ),
                        ],
                      ),
                      if (p.phone != null || p.address != null || p.ghanaCard != null) ...[
                        const Divider(height: 16),
                        if (p.phone != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(
                              children: [
                                const Icon(Icons.phone, size: 14, color: Colors.grey),
                                const SizedBox(width: 6),
                                Expanded(child: Text(p.phone!, style: theme.textTheme.bodySmall)),
                              ],
                            ),
                          ),
                        if (p.address != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                                const SizedBox(width: 6),
                                Expanded(child: Text(p.address!, style: theme.textTheme.bodySmall)),
                              ],
                            ),
                          ),
                        if (p.ghanaCard != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(
                              children: [
                                const Icon(Icons.badge_outlined, size: 14, color: Colors.grey),
                                const SizedBox(width: 6),
                                Expanded(child: Text(p.ghanaCard!, style: theme.textTheme.bodySmall)),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

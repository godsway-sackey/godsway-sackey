import 'package:flutter/material.dart';
import '../models/health_promotion_models.dart';
import '../services/source_catalog.dart';
import '../services/health_promotion_store.dart';

/// Mobile-friendly vertically-stacked form to capture an actual Health Promotion Session
class HealthPromotionSessionFormScreen extends StatefulWidget {
  final HealthPromotionStore store;
  final String facilityId;
  final String workerId;
  final String? initialHomeVisitId;
  final String? initialPlanId;
  final String? initialCommunity;
  final DateTime? initialDate;

  const HealthPromotionSessionFormScreen({
    super.key,
    required this.store,
    required this.facilityId,
    required this.workerId,
    this.initialHomeVisitId,
    this.initialPlanId,
    this.initialCommunity,
    this.initialDate,
  });

  @override
  State<HealthPromotionSessionFormScreen> createState() =>
      _HealthPromotionSessionFormScreenState();
}

class _HealthPromotionSessionFormScreenState
    extends State<HealthPromotionSessionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _sessionDate;
  late TextEditingController _communityController;
  late TextEditingController _notesController;
  late TextEditingController _partnerController;

  String _sessionType = 'health_education';
  String _channel = 'group_meetings';
  final Set<String> _selectedMaterials = {'print'};
  final List<String> _selectedTopicCodes = [];
  final List<String> _partners = [];

  String _venueLevel = 'community';
  String _venueType = 'community_centre';
  final TextEditingController _venueOtherController = TextEditingController();

  // Age/Sex Tally
  int _c59M = 0;
  int _c59F = 0;
  int _a1019M = 0;
  int _a1019F = 0;
  int _a2059M = 0;
  int _a2059F = 0;
  int _a60M = 0;
  int _a60F = 0;
  int _c04M = 0;
  int _c04F = 0;

  // Target categories
  int _pregnantCount = 0;
  int _nursingCount = 0;
  int _pwdM = 0;
  int _pwdF = 0;
  int _leadersM = 0;
  int _leadersF = 0;
  int _othersM = 0;
  int _othersF = 0;

  bool _isSaving = false;
  String _searchTopicQuery = '';
  bool _filterTopicsToAudience = false;

  @override
  void initState() {
    super.initState();
    _sessionDate = widget.initialDate ?? DateTime.now();
    _communityController =
        TextEditingController(text: widget.initialCommunity ?? '');
    _notesController = TextEditingController();
    _partnerController = TextEditingController();

    // Default to CD01 Malaria if nothing selected
    _selectedTopicCodes.add('CD01');

    if (widget.initialHomeVisitId != null) {
      _channel = 'one_on_one';
      _venueLevel = 'community';
      _venueType = 'home';
    }
  }

  @override
  void dispose() {
    _communityController.dispose();
    _notesController.dispose();
    _partnerController.dispose();
    _venueOtherController.dispose();
    super.dispose();
  }

  int get _totalCalculatedMale => _c59M + _a1019M + _a2059M + _a60M + _c04M;
  int get _totalCalculatedFemale => _c59F + _a1019F + _a2059F + _a60F + _c04F;
  int get _totalCalculatedAttendees =>
      _totalCalculatedMale + _totalCalculatedFemale;

  Set<String> get _recordedAudienceAgeGroups => {
        if (_c04M + _c04F + _c59M + _c59F > 0) 'child',
        if (_a1019M + _a1019F > 0) 'adolescent',
        if (_a2059M + _a2059F > 0) 'adult',
        if (_a60M + _a60F > 0) 'older_adult',
      };

  Set<String> get _recordedAudienceSexes => {
        if (_totalCalculatedMale > 0) 'male',
        if (_totalCalculatedFemale > 0 ||
            _pregnantCount > 0 ||
            _nursingCount > 0)
          'female',
      };

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _sessionDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _sessionDate = picked);
    }
  }

  Future<void> _saveSession() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTopicCodes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one health topic.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final dateStr =
          '${_sessionDate.year.toString().padLeft(4, '0')}-${_sessionDate.month.toString().padLeft(2, '0')}-${_sessionDate.day.toString().padLeft(2, '0')}';
      final nowIso = DateTime.now().toIso8601String();
      final sessionId = 'hps_${DateTime.now().millisecondsSinceEpoch}';

      final attendance = AttendanceTally(
        children5To9: GenderTally(male: _c59M, female: _c59F),
        adolescents10To19: GenderTally(male: _a1019M, female: _a1019F),
        adults20To59: GenderTally(male: _a2059M, female: _a2059F),
        aged60Plus: GenderTally(male: _a60M, female: _a60F),
        children0To4: GenderTally(male: _c04M, female: _c04F),
        pregnantWomen: _pregnantCount,
        nursingMothers: _nursingCount,
        personsWithDisability: GenderTally(male: _pwdM, female: _pwdF),
        opinionLeaders: GenderTally(male: _leadersM, female: _leadersF),
        others: GenderTally(male: _othersM, female: _othersF),
        reportedMaleTotal: _totalCalculatedMale,
        reportedFemaleTotal: _totalCalculatedFemale,
        countMethod: 'verified_tally',
      );

      final venue = VenueSpecification(
        level: _venueLevel,
        venue: _venueType,
        otherSpecify: _venueOtherController.text.trim().isNotEmpty
            ? _venueOtherController.text.trim()
            : null,
      );

      final session = HealthPromotionSession(
        id: sessionId,
        facilityId: widget.facilityId,
        recordedAt: nowIso,
        createdByWorkerId: widget.workerId,
        planId: widget.initialPlanId,
        sourceHomeVisitId: widget.initialHomeVisitId,
        actualDate: dateStr,
        communityDisplay: _communityController.text.trim(),
        topicCodes: _selectedTopicCodes,
        sessionType: _sessionType,
        channel: _channel,
        materials: _selectedMaterials.toList(),
        partnerNames: _partners,
        venue: venue,
        attendance: attendance,
        outcome: 'conducted',
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
        reportingEligibility: 'approved',
        eventKey: 'hp_evt_${widget.facilityId}_${dateStr}_${sessionId}',
      );

      await widget.store.recordSession(session);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Health Promotion session recorded successfully.'),
            backgroundColor: Color(0xFF15803D),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save session: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isHomeVisitLinked = widget.initialHomeVisitId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isHomeVisitLinked
            ? 'Home Visit Health Education'
            : 'Record Health Promotion Session'),
        backgroundColor: const Color(0xFF111827),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (isHomeVisitLinked)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link, color: Color(0xFFD97706)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Linked to Home Visit (${widget.initialHomeVisitId}). Educational content will be recorded as a valid promotion event without duplicating household visit records.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Date & Community
            _buildSectionHeader('1. Date & Community'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Session Date',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        '${_sessionDate.year}-${_sessionDate.month.toString().padLeft(2, '0')}-${_sessionDate.day.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _communityController,
              decoration: const InputDecoration(
                labelText: 'Community / Zone Name *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Community is required'
                  : null,
            ),

            const SizedBox(height: 24),
            // Session Type
            _buildSectionHeader('2. Session Type'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildSelectCard(
                    title: 'Health Education',
                    subtitle: 'Awareness, talks, group education',
                    isSelected: _sessionType == 'health_education',
                    onTap: () =>
                        setState(() => _sessionType = 'health_education'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSelectCard(
                    title: 'Advocacy',
                    subtitle: 'Policy, leaders, community action',
                    isSelected: _sessionType == 'advocacy',
                    onTap: () => setState(() => _sessionType = 'advocacy'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            // Health Topics Selection
            _buildSectionHeader('3. Health Topics (Select All Covered)'),
            const SizedBox(height: 8),
            _buildTopicSelector(),

            const SizedBox(height: 24),
            // Channel Selection
            _buildSectionHeader('4. Primary Communication Channel (Select 1)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HealthPromotionSession.validChannels.map((ch) {
                final isSelected = _channel == ch;
                return ChoiceChip(
                  label: Text(HealthPromotionSession.channelLabel(ch)),
                  selected: isSelected,
                  selectedColor: const Color(0xFFF4511E),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _channel = ch);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 24),
            // SBC Materials
            _buildSectionHeader('5. SBC Materials Used (Multi-Select)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HealthPromotionSession.validMaterials.map((mat) {
                final isSelected = _selectedMaterials.contains(mat);
                return FilterChip(
                  label: Text(HealthPromotionSession.materialLabel(mat)),
                  selected: isSelected,
                  selectedColor: const Color(0xFF1E293B),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedMaterials.add(mat);
                      } else {
                        _selectedMaterials.remove(mat);
                      }
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 24),
            // Venue
            _buildSectionHeader('6. Venue & Setting'),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'community',
                  label: Text('Community Setting'),
                  icon: Icon(Icons.people),
                ),
                ButtonSegment(
                  value: 'health_facility',
                  label: Text('Health Facility'),
                  icon: Icon(Icons.local_hospital),
                ),
              ],
              selected: {_venueLevel},
              onSelectionChanged: (val) {
                setState(() {
                  _venueLevel = val.first;
                  _venueType = _venueLevel == 'community'
                      ? VenueSpecification.communityVenues.first
                      : VenueSpecification.facilityVenues.first;
                });
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (_venueLevel == 'community'
                      ? VenueSpecification.communityVenues
                      : VenueSpecification.facilityVenues)
                  .map((ven) {
                final isSelected = _venueType == ven;
                return ChoiceChip(
                  label: Text(HealthPromotionSession.venueLabel(ven)),
                  selected: isSelected,
                  selectedColor: const Color(0xFF2563EB),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _venueType = ven);
                  },
                );
              }).toList(),
            ),
            if (_venueType == 'other') ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: _venueOtherController,
                decoration: const InputDecoration(
                  labelText: 'Specify Other Venue',
                  border: OutlineInputBorder(),
                ),
              ),
            ],

            const SizedBox(height: 24),
            // Attendance Strata
            _buildSectionHeader('7. Attendance by Age & Sex'),
            const SizedBox(height: 4),
            Text(
              'Paper report bands begin at 5-9. Under-5 counts are tracked separately.',
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            _buildAgeSexRow(
                'Children (5–9 yrs)',
                _c59M,
                (v) => setState(() => _c59M = v),
                _c59F,
                (v) => setState(() => _c59F = v)),
            _buildAgeSexRow(
                'Adolescents (10–19 yrs)',
                _a1019M,
                (v) => setState(() => _a1019M = v),
                _a1019F,
                (v) => setState(() => _a1019F = v)),
            _buildAgeSexRow(
                'Adults (20–59 yrs)',
                _a2059M,
                (v) => setState(() => _a2059M = v),
                _a2059F,
                (v) => setState(() => _a2059F = v)),
            _buildAgeSexRow(
                'Aged (60+ yrs)',
                _a60M,
                (v) => setState(() => _a60M = v),
                _a60F,
                (v) => setState(() => _a60F = v)),
            _buildAgeSexRow(
                'Children Under-5 (0–4 yrs) [Preserved]',
                _c04M,
                (v) => setState(() => _c04M = v),
                _c04F,
                (v) => setState(() => _c04F = v)),

            // Total Calculated Badge
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Age/Sex Attendees:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    '$_totalCalculatedAttendees ($_totalCalculatedMale M / $_totalCalculatedFemale F)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // Special Target Categories
            _buildSectionHeader(
                '8. Target Categories (Overlapping Sub-groups)'),
            const SizedBox(height: 4),
            Text(
              'These count specific beneficiaries who may also be included in age strata above.',
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            _buildSingleCounterRow('Pregnant Women', _pregnantCount,
                (v) => setState(() => _pregnantCount = v)),
            _buildSingleCounterRow('Nursing Mothers', _nursingCount,
                (v) => setState(() => _nursingCount = v)),
            _buildAgeSexRow(
                'Persons with Disability',
                _pwdM,
                (v) => setState(() => _pwdM = v),
                _pwdF,
                (v) => setState(() => _pwdF = v)),
            _buildAgeSexRow(
                'Opinion Leaders',
                _leadersM,
                (v) => setState(() => _leadersM = v),
                _leadersF,
                (v) => setState(() => _leadersF = v)),
            _buildAgeSexRow(
                'Other Audience',
                _othersM,
                (v) => setState(() => _othersM = v),
                _othersF,
                (v) => setState(() => _othersF = v)),

            const SizedBox(height: 24),
            // Partners & Collaboration
            _buildSectionHeader('9. Collaboration & Partners'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _partnerController,
                    decoration: const InputDecoration(
                      labelText: 'Add Partner / NGO / Community Group',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    final text = _partnerController.text.trim();
                    if (text.isNotEmpty && !_partners.contains(text)) {
                      setState(() {
                        _partners.add(text);
                        _partnerController.clear();
                      });
                    }
                  },
                ),
              ],
            ),
            if (_partners.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _partners.map((p) {
                  return Chip(
                    label: Text(p),
                    onDeleted: () => setState(() => _partners.remove(p)),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 24),
            // Notes
            _buildSectionHeader('10. Notes & Observations'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText:
                    'Enter session highlights, participant questions, or follow-up needs...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 32),
            // Save Button
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle),
                label: Text(
                  _isSaving
                      ? 'Saving Session...'
                      : 'Save Health Promotion Session',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF4511E), // Godsway accent
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _isSaving ? null : _saveSession,
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Color(0xFF0F172A),
      ),
    );
  }

  Widget _buildSelectCard({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
          border: Border.all(
            color:
                isSelected ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected ? const Color(0xFF2563EB) : Colors.grey,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color:
                          isSelected ? const Color(0xFF1D4ED8) : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicSelector() {
    final allTopics = HealthPromotionSourceCatalog.topics;
    final audienceTopics = !_filterTopicsToAudience
        ? allTopics
        : allTopics
            .where(
              (topic) => HealthPromotionSourceCatalog.isRelevantToAudience(
                topic,
                ageGroups: _recordedAudienceAgeGroups,
                sexes: _recordedAudienceSexes,
              ),
            )
            .toList();
    final filteredTopics = _searchTopicQuery.isEmpty
        ? audienceTopics
        : audienceTopics.where((t) {
            final q = _searchTopicQuery.toLowerCase();
            return t.registerCode.toLowerCase().contains(q) ||
                t.registerLabel.toLowerCase().contains(q) ||
                t.category.toLowerCase().contains(q);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Search topic by code or name (e.g., Malaria, CD01)...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchTopicQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() => _searchTopicQuery = ''),
                  )
                : null,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _searchTopicQuery = v),
        ),
        const SizedBox(height: 8),

        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show topics relevant to recorded age and sex'),
          subtitle: Text(
            _recordedAudienceAgeGroups.isEmpty || _recordedAudienceSexes.isEmpty
                ? 'Add the audience tally below to activate targeted recommendations. General topics remain available.'
                : 'Audience: ${_recordedAudienceAgeGroups.join(', ')} · ${_recordedAudienceSexes.join(', ')}. General topics remain available.',
            style: const TextStyle(fontSize: 12),
          ),
          value: _filterTopicsToAudience,
          onChanged: (_recordedAudienceAgeGroups.isEmpty ||
                  _recordedAudienceSexes.isEmpty)
              ? null
              : (value) => setState(() => _filterTopicsToAudience = value),
        ),
        const SizedBox(height: 8),

        // Selected topic tags
        if (_selectedTopicCodes.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _selectedTopicCodes.map((code) {
              final topic = HealthPromotionSourceCatalog.findByCode(code);
              final label =
                  topic != null ? '$code - ${topic.registerLabel}' : code;
              final isDiscrepant =
                  HealthPromotionSourceCatalog.isBlockedForReporting(code);

              return Chip(
                avatar: isDiscrepant
                    ? const Icon(Icons.warning, color: Colors.orange, size: 16)
                    : const Icon(Icons.check, color: Colors.green, size: 16),
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDiscrepant
                        ? const Color(0xFF9A3412)
                        : const Color(0xFF0F172A),
                  ),
                ),
                backgroundColor: isDiscrepant
                    ? const Color(0xFFFFEDD5)
                    : const Color(0xFFE2E8F0),
                onDeleted: () {
                  setState(() => _selectedTopicCodes.remove(code));
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],

        // Topic chips picker
        Container(
          constraints: const BoxConstraints(maxHeight: 220),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: filteredTopics.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, idx) {
              final topic = filteredTopics[idx];
              final isSelected =
                  _selectedTopicCodes.contains(topic.registerCode);
              final isBlocked =
                  HealthPromotionSourceCatalog.isBlockedForReporting(
                      topic.registerCode);

              return ListTile(
                dense: true,
                selected: isSelected,
                leading: Checkbox(
                  value: isSelected,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedTopicCodes.add(topic.registerCode);
                      } else {
                        _selectedTopicCodes.remove(topic.registerCode);
                      }
                    });
                  },
                ),
                title: Row(
                  children: [
                    Text(
                      topic.registerCode,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        topic.registerLabel,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                subtitle: isBlocked
                    ? Text(
                        'Flagged: ${HealthPromotionSourceCatalog.getDiscrepancyExplanation(topic.registerCode)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFFC2410C),
                        ),
                      )
                    : Text(
                        topic.category,
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedTopicCodes.remove(topic.registerCode);
                    } else {
                      _selectedTopicCodes.add(topic.registerCode);
                    }
                  });
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAgeSexRow(
    String label,
    int maleVal,
    ValueChanged<int> onMaleChanged,
    int femaleVal,
    ValueChanged<int> onFemaleChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _buildNumberCounter(
                  label: 'Male',
                  value: maleVal,
                  onChanged: onMaleChanged,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberCounter(
                  label: 'Female',
                  value: femaleVal,
                  onChanged: onFemaleChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleCounterRow(
    String label,
    int val,
    ValueChanged<int> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          _buildNumberCounter(
            label: 'Total',
            value: val,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildNumberCounter({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          ),
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove, size: 18),
                onPressed: value > 0 ? () => onChanged(value - 1) : null,
              ),
              SizedBox(
                width: 32,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add, size: 18),
                onPressed: () => onChanged(value + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

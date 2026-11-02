import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

import '../../models/service_capability_config.dart';
import '../widgets/onboarding_ui_widgets.dart';

class Step2FacilityServicesStep extends StatefulWidget {
  final FacilityTier tier;
  final Set<ServiceCapability> initialServices;
  final ValueChanged<Set<ServiceCapability>> onSave;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const Step2FacilityServicesStep({
    super.key,
    required this.tier,
    required this.initialServices,
    required this.onSave,
    required this.onBack,
    required this.onNext,
  });

  @override
  State<Step2FacilityServicesStep> createState() =>
      _Step2FacilityServicesStepState();
}

class _Step2FacilityServicesStepState extends State<Step2FacilityServicesStep> {
  late Set<ServiceCapability> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<ServiceCapability>.from(
      widget.initialServices.isNotEmpty
          ? widget.initialServices
          : ServiceCapabilityCatalog.defaultCapabilitiesFor(widget.tier),
    );
  }

  void _submit() {
    widget.onSave(_selected);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isChps = widget.tier == FacilityTier.chpsCompound;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingHeader(
            step: 2,
            title: 'Facility Service Capabilities',
            subtitle:
                'Select only the clinical services authorised for this ${isChps ? "CHPS compound" : "health centre"}.',
          ),
          OnboardingCard(
            backgroundColor: Colors.amber.withValues(alpha: 0.08),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined,
                    color: Colors.amber, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Clinical Safety Notice: Capability configuration gates frontline modules. Services such as facility delivery require independent HeFRA accreditation and qualified personnel.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...ServiceCapabilityCatalog.items.map((item) {
            final isEnabled = _selected.contains(item.capability);

            return OnboardingCard(
              padding: const EdgeInsets.all(12),
              child: SwitchListTile(
                value: isEnabled,
                onChanged: (bool value) {
                  setState(() {
                    if (value) {
                      _selected.add(item.capability);
                    } else {
                      _selected.remove(item.capability);
                    }
                  });
                },
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.label,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (item.isRestricted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'RESTRICTED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.red,
                          ),
                        ),
                      ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.description),
                    ],
                  ),
                ),
              ),
            );
          }),
          OnboardingNavButtons(
            onBack: widget.onBack,
            onNext: _submit,
            nextLabel: 'Continue to Administrator',
          ),
        ],
      ),
    );
  }
}

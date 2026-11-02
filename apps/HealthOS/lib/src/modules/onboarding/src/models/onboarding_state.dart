import 'package:health_centre_app/gs_healthos_core.dart';
import 'onboarding_facility.dart';
import 'staff_member.dart';
import 'nhis_and_licence_config.dart';

class OnboardingState {
  final int currentStep;
  final OnboardingFacility facility;
  final Set<ServiceCapability> enabledServices;
  final StaffMember? initialAdmin;
  final List<StaffMember> staffMembers;
  final FacilityNhisConfig nhisConfig;
  final FacilityHefraConfig hefraConfig;
  final SoftwareLicenceConfig softwareLicence;
  final bool isCompleted;

  const OnboardingState({
    this.currentStep = 0,
    required this.facility,
    this.enabledServices = const {},
    this.initialAdmin,
    this.staffMembers = const [],
    this.nhisConfig = const FacilityNhisConfig(),
    this.hefraConfig = const FacilityHefraConfig(),
    this.softwareLicence = const SoftwareLicenceConfig(),
    this.isCompleted = false,
  });

  OnboardingState copyWith({
    int? currentStep,
    OnboardingFacility? facility,
    Set<ServiceCapability>? enabledServices,
    StaffMember? initialAdmin,
    List<StaffMember>? staffMembers,
    FacilityNhisConfig? nhisConfig,
    FacilityHefraConfig? hefraConfig,
    SoftwareLicenceConfig? softwareLicence,
    bool? isCompleted,
  }) {
    return OnboardingState(
      currentStep: currentStep ?? this.currentStep,
      facility: facility ?? this.facility,
      enabledServices: enabledServices ?? this.enabledServices,
      initialAdmin: initialAdmin ?? this.initialAdmin,
      staffMembers: staffMembers ?? this.staffMembers,
      nhisConfig: nhisConfig ?? this.nhisConfig,
      hefraConfig: hefraConfig ?? this.hefraConfig,
      softwareLicence: softwareLicence ?? this.softwareLicence,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}


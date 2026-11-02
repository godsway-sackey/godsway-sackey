/// Versioned module registry mirrored from
/// `myhealth_specification_v1_2026-10-20/contracts/monitoring_catalogue.v1.json`.
///
/// A module describes a possible monitoring area. It is not a diagnosis, a
/// recommendation to monitor, or an approved clinical decision rule. The raw
/// capture controls are intentionally kept separate from this registry so a
/// future reviewed rule can be added without rewriting historical readings.
class MonitoringModuleV1 {
  final String id;
  final String area;
  final String title;
  final String observations;
  final List<String> rawCaptureIds;

  const MonitoringModuleV1({
    required this.id,
    required this.area,
    required this.title,
    required this.observations,
    this.rawCaptureIds = const [],
  });

  bool get hasRawCapture => rawCaptureIds.isNotEmpty;
}

const monitoringCatalogueVersion = '1.0';

const monitoringModulesV1 = <MonitoringModuleV1>[
  MonitoringModuleV1(id: 'M01', area: 'Body, metabolism', title: 'Weight, growth and body composition', observations: 'Weight, height and optional waist measurements.', rawCaptureIds: ['height', 'weight', 'waist_circumference']),
  MonitoringModuleV1(id: 'M02', area: 'Cardiovascular', title: 'Home blood pressure', observations: 'Blood pressure, optional pulse and measurement context.', rawCaptureIds: ['blood_pressure']),
  MonitoringModuleV1(id: 'M03', area: 'Cardiovascular', title: 'Pulse, rhythm symptoms and circulation', observations: 'Pulse and symptoms such as dizziness or palpitations.', rawCaptureIds: ['pulse']),
  MonitoringModuleV1(id: 'M04', area: 'Metabolic', title: 'Glucose and diabetes self-care', observations: 'Glucose reading and its meal-time context.', rawCaptureIds: ['glucose']),
  MonitoringModuleV1(id: 'M05', area: 'Breathing and acute', title: 'Breathing and oxygen observations', observations: 'Oxygen saturation, breathing rate and respiratory symptoms.', rawCaptureIds: ['oxygen_saturation', 'respiratory_rate']),
  MonitoringModuleV1(id: 'M06', area: 'Breathing and acute', title: 'Asthma and COPD action-plan tracking', observations: 'Peak flow, reliever use and clinician-approved action-plan observations.'),
  MonitoringModuleV1(id: 'M07', area: 'Breathing and acute', title: 'Temperature and common illness', observations: 'Temperature, measurement site and symptoms.', rawCaptureIds: ['temperature']),
  MonitoringModuleV1(id: 'M08', area: 'Daily habits', title: 'Sleep and rest', observations: 'Sleep timing, duration and restfulness.', rawCaptureIds: ['sleep', 'sleep_quality']),
  MonitoringModuleV1(id: 'M09', area: 'Daily habits', title: 'Physical activity and sedentary time', observations: 'Activity duration, type, exertion and sedentary time.', rawCaptureIds: ['activity']),
  MonitoringModuleV1(id: 'M10', area: 'Daily habits', title: 'Food practices and nutrition', observations: 'Meal timing, food practices and personal triggers.', rawCaptureIds: ['dietary_pattern']),
  MonitoringModuleV1(id: 'M11', area: 'Daily habits', title: 'Hydration and fluid intake', observations: 'Fluid type, volume and thirst symptoms.', rawCaptureIds: ['water_intake']),
  MonitoringModuleV1(id: 'M12', area: 'Treatment and symptoms', title: 'Medication, supplement and care adherence', observations: 'What was taken or missed as recorded in a care plan.'),
  MonitoringModuleV1(id: 'M13', area: 'Treatment and symptoms', title: 'Pain and episodic symptoms', observations: 'Severity, timing, triggers and notes.', rawCaptureIds: ['symptoms']),
  MonitoringModuleV1(id: 'M14', area: 'Wellbeing', title: 'Mood, stress, energy, fatigue and function', observations: 'Mood, stress, energy, fatigue and daily function.', rawCaptureIds: ['mood', 'energy', 'stress_level']),
  MonitoringModuleV1(id: 'M15', area: 'Reproductive', title: 'Menstrual, reproductive and sexual health tracking', observations: 'Chosen cycle, pain and reproductive-health observations.'),
  MonitoringModuleV1(id: 'M16', area: 'Reproductive', title: 'Pregnancy, postnatal and maternal wellness', observations: 'Care-plan linked observations and wellbeing.'),
  MonitoringModuleV1(id: 'M17', area: 'Children and ageing', title: 'Infant and child growth, feeding and development', observations: 'Caregiver-authorised growth, feeding and development observations.'),
  MonitoringModuleV1(id: 'M18', area: 'Cardiovascular', title: 'Heart failure, oedema and daily fluid status', observations: 'Clinician-plan linked weight, swelling and breathing observations.'),
  MonitoringModuleV1(id: 'M19', area: 'Treatment and symptoms', title: 'Kidney and urinary health', observations: 'Chosen urinary symptoms, swelling and linked readings.'),
  MonitoringModuleV1(id: 'M20', area: 'Treatment and symptoms', title: 'Digestive and bowel health', observations: 'Digestive symptoms, stool timing and food triggers.'),
  MonitoringModuleV1(id: 'M21', area: 'Treatment and symptoms', title: 'Headache, migraine, seizures and neurologic episodes', observations: 'Episodes, timing, recovery and care-plan notes.'),
  MonitoringModuleV1(id: 'M22', area: 'Function and ageing', title: 'Mobility, joint function and rehabilitation', observations: 'Mobility, function and rehabilitation activity.'),
  MonitoringModuleV1(id: 'M23', area: 'Treatment and symptoms', title: 'Skin, wounds and foot checks', observations: 'Skin and foot observations with intentional photo consent when supported.', rawCaptureIds: ['skin']),
  MonitoringModuleV1(id: 'M24', area: 'Function and ageing', title: 'Older-adult independence and cognition', observations: 'Authorised independence, mobility and cognition concerns.'),
  MonitoringModuleV1(id: 'M25', area: 'Condition-specific', title: 'Communicable/chronic infection follow-up', observations: 'Selected symptoms, appointments and adverse effects.'),
  MonitoringModuleV1(id: 'M26', area: 'Preventive and sensory', title: 'Oral, eye and hearing health', observations: 'Pain, sensory concerns and changes in function.'),
  MonitoringModuleV1(id: 'M27', area: 'Environment and context', title: 'Environmental, work and exposure diary', observations: 'Volunteered exposures, work shifts and context.'),
  MonitoringModuleV1(id: 'M28', area: 'Social and economic', title: 'Social connection, care access and financial burden', observations: 'Social support, care barriers and resource burden.'),
];

/// Versioned, extensible definition for a user-selectable HealthPath observation.
/// Clinical reference ranges or fabricated diagnoses are deliberately excluded.
class TrackingDefinition {
  final String id;
  final String name;
  final String description;
  final String category;
  final String subcategory;
  final String type; // 'choice', 'number', 'duration', 'compound', 'text'
  final String? unit;
  final String version;
  final bool dailyByDefault;
  final String frequency; // 'daily', 'selected_days', 'weekly', 'as_needed'
  final String question;
  final List<String> options;
  final double? minValue;
  final double? maxValue;
  final String safetyNotice;
  final String source; // 'patient-reported', 'device-imported', 'researcher-defined'

  const TrackingDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.subcategory = 'General',
    required this.type,
    this.unit,
    this.version = '1.0',
    this.dailyByDefault = false,
    this.frequency = 'daily',
    required this.question,
    this.options = const [],
    this.minValue,
    this.maxValue,
    this.safetyNotice = '',
    this.source = 'patient-reported',
  });
}

/// The 8 canonical HealthPath categories defined in the specification.
class TrackingCategories {
  static const String anthropometry = 'Anthropometry & Growth';
  static const String cardiometabolic = 'Cardiometabolic Health';
  static const String respiratoryTemp = 'Temperature & Respiratory Health';
  static const String nutritionHydration = 'Nutrition & Hydration';
  static const String activitySleep = 'Physical Activity & Sleep';
  static const String mentalWellbeing = 'Mental Wellbeing';
  static const String symptomsGeneral = 'Symptoms & General Health';
  static const String skinPersonalCare = 'Skin & Personal Care';

  static const List<String> all = [
    anthropometry,
    cardiometabolic,
    respiratoryTemp,
    nutritionHydration,
    activitySleep,
    mentalWellbeing,
    symptomsGeneral,
    skinPersonalCare,
  ];
}

const trackingCatalogue = <TrackingDefinition>[
  // 1. Anthropometry & Growth
  TrackingDefinition(
    id: 'height',
    name: 'Height',
    description: 'Standing height in centimetres.',
    category: TrackingCategories.anthropometry,
    subcategory: 'Growth & Stature',
    type: 'number',
    unit: 'cm',
    minValue: 30,
    maxValue: 260,
    frequency: 'as_needed',
    question: 'What is your current height in centimetres?',
  ),
  TrackingDefinition(
    id: 'weight',
    name: 'Weight',
    description: 'Body weight measured in kilograms.',
    category: TrackingCategories.anthropometry,
    subcategory: 'Body Mass',
    type: 'number',
    unit: 'kg',
    minValue: 2,
    maxValue: 350,
    frequency: 'weekly',
    question: 'What is your weight reading today (kg)?',
    safetyNotice: 'Weight can fluctuate naturally based on hydration, time of day, and meals.',
  ),
  TrackingDefinition(
    id: 'waist_circumference',
    name: 'Waist Circumference',
    description: 'Waist measurement measured around the midpoint between hip and ribs.',
    category: TrackingCategories.anthropometry,
    subcategory: 'Body Composition',
    type: 'number',
    unit: 'cm',
    minValue: 30,
    maxValue: 220,
    frequency: 'weekly',
    question: 'What is your waist circumference in centimetres?',
  ),

  // 2. Cardiometabolic Health
  TrackingDefinition(
    id: 'blood_pressure',
    name: 'Blood Pressure',
    description: 'Systolic and diastolic arterial pressure measured with a validated monitor.',
    category: TrackingCategories.cardiometabolic,
    subcategory: 'Hemodynamics',
    type: 'compound',
    unit: 'mmHg',
    dailyByDefault: true,
    frequency: 'daily',
    question: 'Enter your resting systolic and diastolic blood pressure reading (e.g. 120/80):',
    safetyNotice: 'Sit quietly for 5 minutes before measuring. Rest your arm at heart level.',
  ),
  TrackingDefinition(
    id: 'pulse',
    name: 'Pulse / Heart Rate',
    description: 'Resting pulse in beats per minute.',
    category: TrackingCategories.cardiometabolic,
    subcategory: 'Hemodynamics',
    type: 'number',
    unit: 'bpm',
    minValue: 35,
    maxValue: 220,
    frequency: 'daily',
    question: 'What is your pulse or heart rate reading (bpm)?',
  ),
  TrackingDefinition(
    id: 'glucose',
    name: 'Blood Glucose',
    description: 'Blood sugar reading with context (fasting, post-meal, or random).',
    category: TrackingCategories.cardiometabolic,
    subcategory: 'Metabolic',
    type: 'number',
    unit: 'mmol/L',
    minValue: 1.0,
    maxValue: 35.0,
    frequency: 'daily',
    question: 'Enter your blood glucose reading (mmol/L):',
    safetyNotice: 'Record whether this reading was fasting or taken after eating.',
  ),

  // 3. Temperature & Respiratory Health
  TrackingDefinition(
    id: 'temperature',
    name: 'Body Temperature',
    description: 'Body temperature measured with a thermometer.',
    category: TrackingCategories.respiratoryTemp,
    subcategory: 'Thermal Regulation',
    type: 'number',
    unit: '°C',
    minValue: 34.0,
    maxValue: 43.0,
    frequency: 'as_needed',
    question: 'What is your temperature reading (°C)?',
  ),
  TrackingDefinition(
    id: 'oxygen_saturation',
    name: 'Oxygen Saturation (SpO2)',
    description: 'Blood oxygen saturation percentage measured via pulse oximeter.',
    category: TrackingCategories.respiratoryTemp,
    subcategory: 'Respiratory',
    type: 'number',
    unit: '%',
    minValue: 50,
    maxValue: 100,
    frequency: 'as_needed',
    question: 'What is your oxygen saturation (SpO2 %)?',
  ),
  TrackingDefinition(
    id: 'respiratory_rate',
    name: 'Respiratory Rate',
    description: 'Breaths per minute at rest.',
    category: TrackingCategories.respiratoryTemp,
    subcategory: 'Respiratory',
    type: 'number',
    unit: 'breaths/min',
    minValue: 6,
    maxValue: 60,
    frequency: 'as_needed',
    question: 'What is your resting breathing rate (breaths per minute)?',
  ),

  // 4. Nutrition & Hydration
  TrackingDefinition(
    id: 'water_intake',
    name: 'Water & Hydration',
    description: 'Total water or fluids consumed today in litres or glasses.',
    category: TrackingCategories.nutritionHydration,
    subcategory: 'Hydration',
    type: 'number',
    unit: 'L',
    minValue: 0,
    maxValue: 10,
    frequency: 'daily',
    question: 'Approximately how much water have you had today (litres)?',
  ),
  TrackingDefinition(
    id: 'dietary_pattern',
    name: 'Meals & Nutrition Quality',
    description: 'Summary of balanced meals, vegetables, and whole foods consumed.',
    category: TrackingCategories.nutritionHydration,
    subcategory: 'Dietary Intake',
    type: 'choice',
    options: ['Balanced whole foods', 'Moderate nutrition', 'Processed / High sugar', 'Skipped meals'],
    frequency: 'daily',
    question: 'How would you describe your overall nutrition and meals today?',
  ),

  // 5. Physical Activity & Sleep
  TrackingDefinition(
    id: 'sleep',
    name: 'Sleep Duration & Rest',
    description: 'Hours of sleep obtained last night.',
    category: TrackingCategories.activitySleep,
    subcategory: 'Sleep',
    type: 'number',
    unit: 'hours',
    minValue: 0,
    maxValue: 24,
    dailyByDefault: true,
    frequency: 'daily',
    question: 'How many hours did you sleep last night?',
  ),
  TrackingDefinition(
    id: 'sleep_quality',
    name: 'Sleep Restfulness',
    description: 'Subjective restfulness upon waking.',
    category: TrackingCategories.activitySleep,
    subcategory: 'Sleep',
    type: 'choice',
    options: ['Very Rested', 'Rested', 'Fair', 'Poor / Broken Sleep'],
    frequency: 'daily',
    question: 'How refreshed or well-rested did you feel this morning?',
  ),
  TrackingDefinition(
    id: 'activity',
    name: 'Physical Activity & Movement',
    description: 'Active movement or exercise duration.',
    category: TrackingCategories.activitySleep,
    subcategory: 'Movement',
    type: 'number',
    unit: 'minutes',
    minValue: 0,
    maxValue: 600,
    frequency: 'daily',
    question: 'How many minutes of physical activity or movement did you log today?',
  ),

  // 6. Mental Wellbeing
  TrackingDefinition(
    id: 'mood',
    name: 'Mood & Emotional State',
    description: 'Overall emotional feeling and outlook.',
    category: TrackingCategories.mentalWellbeing,
    subcategory: 'Emotional Health',
    type: 'choice',
    options: ['Great', 'Good', 'Neutral', 'Low', 'Anxious', 'Overwhelmed'],
    dailyByDefault: true,
    frequency: 'daily',
    question: 'How has your mood been overall today?',
  ),
  TrackingDefinition(
    id: 'energy',
    name: 'Energy & Vitality',
    description: 'Physical and mental energy level (separate from emotional mood).',
    category: TrackingCategories.mentalWellbeing,
    subcategory: 'Energy',
    type: 'choice',
    options: ['High Energy', 'Normal / Steady', 'Sluggish', 'Exhausted'],
    dailyByDefault: true,
    frequency: 'daily',
    question: 'What was your energy level throughout the day?',
  ),
  TrackingDefinition(
    id: 'stress_level',
    name: 'Stress Level',
    description: 'Perceived stress or tension.',
    category: TrackingCategories.mentalWellbeing,
    subcategory: 'Stress',
    type: 'choice',
    options: ['Low / Calm', 'Manageable', 'Moderate', 'High Stress'],
    frequency: 'daily',
    question: 'How would you rate your stress level today?',
  ),

  // 7. Symptoms & General Health
  TrackingDefinition(
    id: 'symptoms',
    name: 'Symptoms & Physical Notes',
    description: 'Specific physical symptoms, severity, and triggers.',
    category: TrackingCategories.symptomsGeneral,
    subcategory: 'Symptoms',
    type: 'text',
    frequency: 'as_needed',
    question: 'Describe any symptoms experienced today (location, severity, timing):',
    safetyNotice: 'If experiencing severe pain, shortness of breath, or chest pressure, seek emergency medical care immediately.',
  ),
  TrackingDefinition(
    id: 'general_wellbeing',
    name: 'Daily Reflection',
    description: 'General reflection or health notes.',
    category: TrackingCategories.symptomsGeneral,
    subcategory: 'Reflection',
    type: 'text',
    frequency: 'daily',
    question: 'Any reflections, notes, or observations about your health today?',
  ),

  // 8. Skin & Personal Care
  TrackingDefinition(
    id: 'skin',
    name: 'Skin Observation',
    description: 'Skin changes, rashes, dryness, or personal care notes.',
    category: TrackingCategories.skinPersonalCare,
    subcategory: 'Dermatological',
    type: 'text',
    frequency: 'as_needed',
    question: 'Note any skin observations, rashes, itching, or personal care routines:',
  ),
];

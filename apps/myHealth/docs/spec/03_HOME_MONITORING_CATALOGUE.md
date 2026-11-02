# 03. Scientific home monitoring catalogue - 28 groups (v1)

**Scope:** configurable catalogue of *potential* home tracking modules, NOT a recommendation to track everything or a validated diagnostic instrument. Each item below must have a versioned questionnaire definition, age/physiological eligibility rules, an appropriate validated guideline/scale if clinical interpretation is planned, technical validations and resource/cost hooks. User selection determines display frequency. Source-specific numeric rules are purposely not invented here.

## Consolidation decisions
- Earlier #5 diabetes self-care is **not** a duplicate module: it becomes the **Diabetes Programme** that composes M04 Glucose, M12 Medication, and relevant Food, Activity and M23 Foot checks.
- Earlier #16 fatigue/function is merged into **M14 Mood, Stress, Energy, Fatigue and Function** with selectable fatigue/functional questionnaires; clinical condition-specific assessments remain optional.
- Final global catalogue has **28 groups**, though a named programme may compose fields from several groups. This avoids one person entering the same measurement twice.

## Catalogue index
| ID | Area | Group |
|---|---|---|
| M01 | Body, metabolism | Weight, growth and body composition |
| M02 | Cardiovascular | Home blood pressure |
| M03 | Cardiovascular | Pulse, rhythm symptoms and circulation |
| M04 | Metabolic | Glucose and diabetes self-care |
| M05 | Breathing and acute | Breathing and oxygen observations |
| M06 | Breathing and acute | Asthma and COPD action-plan tracking |
| M07 | Breathing and acute | Temperature and common illness |
| M08 | Daily habits | Sleep and rest |
| M09 | Daily habits | Physical activity and sedentary time |
| M10 | Daily habits | Food practices and nutrition |
| M11 | Daily habits | Hydration and fluid intake |
| M12 | Treatment and symptoms | Medication, supplement and care adherence |
| M13 | Treatment and symptoms | Pain and episodic symptoms |
| M14 | Wellbeing | Mood, stress, energy, fatigue and function |
| M15 | Reproductive | Menstrual, reproductive and sexual health tracking |
| M16 | Reproductive | Pregnancy, postnatal and maternal wellness |
| M17 | Children and ageing | Infant and child growth, feeding and development |
| M18 | Cardiovascular | Heart failure, oedema and daily fluid status |
| M19 | Treatment and symptoms | Kidney and urinary health |
| M20 | Treatment and symptoms | Digestive and bowel health |
| M21 | Treatment and symptoms | Headache, migraine, seizures and neurologic episodes |
| M22 | Function and ageing | Mobility, joint function and rehabilitation |
| M23 | Treatment and symptoms | Skin, wounds and foot checks |
| M24 | Function and ageing | Older-adult independence and cognition |
| M25 | Condition-specific | Communicable/chronic infection follow-up |
| M26 | Preventive and sensory | Oral, eye and hearing health |
| M27 | Environment and context | Environmental, work and exposure diary |
| M28 | Social and economic | Social connection, care access and financial burden |

## Common requirements for every group
- Activation per subject, with verified proxy/guardian authority for minors or adults under care.
- Baseline requirements are asked progressively; unknown measurements may stay unknown.
- One logical question per screen, Previous/Next, conditional Skip, review/edit, Confirm/Save.
- Notes and observation context available at every entry; never manufacture readings.
- Consistent source/provenance, time zone, original units, dates and correction history.
- Ask **resource consumption and cost** on any eligible measurement/activity/trial: money spent, quantities, time, who paid, zero/unknown/declined and sharing permission. Link through ledger IDs rather than duplicate totals.
- Consent notice at module setup, private-by-default; separate optional facility or research grants.
- Device and guideline specificity: a self-reported measurement is not automatically clinically validated.

## Module specifications

### M01 - Weight, growth and body composition
**Category:** Body, metabolism.

**Setup baseline / eligibility:** Height or length, weight history, optional waist, measured/estimated method, goal, pregnancy and growth context.

**Home observations / units and data definition:** Dated weight (kg); height (cm); waist (cm); adult BMI derived only when eligible; user-set target/goal direction.

**Conditional questions / age and physiology:** Adult vs child growth; pregnant/postpartum context; scales/calibration; mobility.

**Data validation and provenance:** Non-positive value rejection, unit sanity and implausible-change confirmation; reference date for BMI; no generic adult BMI interpretation in minors/pregnancy.

**Safety routing:** Growth exceptions, unexpected major weight change and clinician-plan alerts.

**Costs and resources potentially recorded:** Scale purchase, batteries, travel to weigh, data/time; distinguish amortised equipment cost. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO child growth standards; locally approved adult anthropometric guidance. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M02 - Home blood pressure
**Category:** Cardiovascular.

**Setup baseline / eligibility:** Known conditions, device and cuff size, personal measurement schedule, clinician action plan when available.

**Home observations / units and data definition:** Systolic and diastolic mmHg; pulse/min optionally; reading-set ID; arm, posture and time.

**Conditional questions / age and physiology:** Pregnancy, adults, older adults, specific paediatric BP guidance; no adult universal target for minors.

**Data validation and provenance:** Require both BP components for a reading set; position/arm, unit, ordering and extreme-value recheck; preserve true extreme readings.

**Safety routing:** Symptoms and emergency guidance independent of automated diagnosis; urgent guidance for concerning symptoms.

**Costs and resources potentially recorded:** Cuff/device, batteries, transport, session time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** AHA home monitoring; 2025 ACC/AHA hypertension guidance. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M03 - Pulse, rhythm symptoms and circulation
**Category:** Cardiovascular.

**Setup baseline / eligibility:** Resting pulse baseline if known; wearables; prescribed monitoring context.

**Home observations / units and data definition:** Pulse/min, activity/rest status, palpitation/irregular feeling, dizziness and duration.

**Conditional questions / age and physiology:** Age, exercise, medications, pregnancy context.

**Data validation and provenance:** Positive rate and units; label wearable estimate; missing rhythm information stays unknown.

**Safety routing:** Syncope, chest pain or severe symptoms require relevant urgent advice.

**Costs and resources potentially recorded:** Pulse device, electricity, consultations, travel. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Clinical reviewer approval required for escalation. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M04 - Glucose and diabetes self-care
**Category:** Metabolic.

**Setup baseline / eligibility:** Diabetes status only if volunteered/verified; meter, units, care-plan schedule, target if clinician-specified, treatment context.

**Home observations / units and data definition:** Glucose mg/dL or mmol/L; fasting/random/pre/post-meal; timestamp; symptoms; hypoglycaemia episode; medication-adherence links.

**Conditional questions / age and physiology:** Pregnancy/gestational diabetes, child, insulin use, clinicians’ action plans.

**Data validation and provenance:** Check unit; reversible mg/dL/mmol/L conversion with original retained; forbid implied normal value; timed relation to meals.

**Safety routing:** Recognized hypoglycaemia scenarios and symptoms require reviewed safety action; never autonomously change insulin.

**Costs and resources potentially recorded:** Test strips, lancets, batteries, meals, transport, time and medication resources linked by ledger IDs. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** ADA Standards of Care and relevant local guidelines; medicine separately in M12. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M05 - Breathing and oxygen observations
**Category:** Breathing and acute.

**Setup baseline / eligibility:** Known respiratory conditions, device, personal baseline if instructed.

**Home observations / units and data definition:** SpO2 %, respiratory rate/min, dyspnoea score, cough/wheeze/sputum, activity tolerance.

**Conditional questions / age and physiology:** Age, altitude, symptoms, comorbidities, device limitations.

**Data validation and provenance:** Percent bounds, measurement conditions, device model; avoid diagnosis from isolated pulse oximetry.

**Safety routing:** Severe breathing difficulty or cyanosis urgent; avoid dependence on a single oximeter reading.

**Costs and resources potentially recorded:** Oximeter purchase/loan, inhaled therapy resources, batteries. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** FDA pulse-oximeter limitations; local clinical protocol. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M06 - Asthma and COPD action-plan tracking
**Category:** Breathing and acute.

**Setup baseline / eligibility:** Verified or self-reported condition, inhaler and action plan, personalized best peak flow when documented.

**Home observations / units and data definition:** Peak flow L/min, reliever use, night waking, triggers, symptoms, adherence links.

**Conditional questions / age and physiology:** Children, age-specific devices, diagnosis, professional action plan.

**Data validation and provenance:** Do not invent green/yellow/red zones; peak-flow meter measurement method.

**Safety routing:** Escalation follows an uploaded clinician-approved action plan; severe breathlessness urgent.

**Costs and resources potentially recorded:** Inhaler resources (prescribed), spacer, peak flow meter, clinic costs. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** GINA/GOLD clinician-reviewed local adaptation. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M07 - Temperature and common illness
**Category:** Breathing and acute.

**Setup baseline / eligibility:** Thermometer type, usual measurement site, exposure and caregiver context.

**Home observations / units and data definition:** Temperature C/F, site, fever onset, hydration and related symptoms.

**Conditional questions / age and physiology:** Infants and older adults require distinct safety messages.

**Data validation and provenance:** Unit conversion, device/site, plausible range review; value cannot replace assessment.

**Safety routing:** Infant fever concerns, confusion, dehydration or serious symptoms prompt appropriate evaluation.

**Costs and resources potentially recorded:** Thermometer, medicines reported, transport, work absence. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Age-specific fever guidance to verify. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M08 - Sleep and rest
**Category:** Daily habits.

**Setup baseline / eligibility:** Typical schedule, shift work, sleep concern, optional equipment.

**Home observations / units and data definition:** Bed/wake times, hours, sleep quality rating, night waking, naps, snoring observations.

**Conditional questions / age and physiology:** Age-dependent sleep requirements, caregiver reporting.

**Data validation and provenance:** Chronology/time-zone/midnight crosses; sleep duration derived not assumed.

**Safety routing:** Persistent severe sleep problems or concerning breathing symptoms → review.

**Costs and resources potentially recorded:** Electricity/lighting, sleep aids as reported, time, devices. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Sleep guidance and validated scales per clinical review. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M09 - Physical activity and sedentary time
**Category:** Daily habits.

**Setup baseline / eligibility:** Activity capability, mobility limits, goals and wearable access.

**Home observations / units and data definition:** Steps, duration min, activity type, exertion rating, sedentary duration.

**Conditional questions / age and physiology:** Child, pregnancy, older adult, chronic disease or disability.

**Data validation and provenance:** Do not convert steps to distance/calories without transparent method; distinguish sensor and self-report.

**Safety routing:** Concerning exertional symptoms or falls prompt review.

**Costs and resources potentially recorded:** Transport, gym/pool, devices, activity time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO physical activity guidelines. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M10 - Food practices and nutrition
**Category:** Daily habits.

**Setup baseline / eligibility:** Diet preferences, restrictions, food security, meal pattern.

**Home observations / units and data definition:** Meal timing, meal types, portions if user elects, food-group intake, personal triggers.

**Conditional questions / age and physiology:** Age, pregnancy, nutrition risk, allergies, eating disorder concerns.

**Data validation and provenance:** Prefer simple classification; nutrient estimation requires validated food database and uncertainty.

**Safety routing:** Flag risk of restrictive diets or concerning symptoms; avoid automatic diets.

**Costs and resources potentially recorded:** Food purchased, cooking fuel, supplements, time/transport. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** National dietary guidance; nutrient model pending. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M11 - Hydration and fluid intake
**Category:** Daily habits.

**Setup baseline / eligibility:** Fluid restriction or clinician plan, vessel/unit preferences.

**Home observations / units and data definition:** Type/volume mL, time, thirst symptoms, fluid-balance notes.

**Conditional questions / age and physiology:** Heart/kidney failure, infant, hot work, pregnancy.

**Data validation and provenance:** Units and total; estimated volume flagged; avoid default fluid goals for restriction.

**Safety routing:** Dehydration symptoms or clinician-defined thresholds.

**Costs and resources potentially recorded:** Drinking water price, containers, transport, preparation time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Care-plan specific; generic goals not authoritative. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M12 - Medication, supplement and care adherence
**Category:** Treatment and symptoms.

**Setup baseline / eligibility:** List from verified care plan or explicit self-report; schedule and mode of access.

**Home observations / units and data definition:** Scheduled vs actually taken, time, product/dose as recorded, missed reason, side effects, refill/adherence.

**Conditional questions / age and physiology:** Medication instructions stay provider-sourced; guardian restrictions; sensitive therapies.

**Data validation and provenance:** Never infer dose from adherence; route/status; drug catalogue references when available.

**Safety routing:** Adverse effects urgent according to reviewed rules; NEVER automatically adjust dose.

**Costs and resources potentially recorded:** Out-of-pocket payment, insured/covered amount, travel and time, device/consumables. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO medication safety; professional reviews. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M13 - Pain and episodic symptoms
**Category:** Treatment and symptoms.

**Setup baseline / eligibility:** Symptom location, individual goal, scale anchors and start date.

**Home observations / units and data definition:** Severity 0–10 when suitable, site, duration, frequency, triggers, interference, treatments, notes.

**Conditional questions / age and physiology:** Children need development-appropriate tool; migraines/headaches separate pack.

**Data validation and provenance:** Keep scale anchors stable; do not auto-diagnose cause.

**Safety routing:** Acute red flags, worsening symptoms or severe impairment require referral guidance.

**Costs and resources potentially recorded:** Pain-management activities, consumables, consultation, lost income. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Validated symptom outcome instruments selected case-by-case. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M14 - Mood, stress, energy, fatigue and function
**Category:** Wellbeing.

**Setup baseline / eligibility:** User priorities, language, validated scale selection, functional baseline.

**Home observations / units and data definition:** Mood, stress, energy, fatigue, sleepiness, concentration, daily functioning, ADL impact; optional validated forms.

**Conditional questions / age and physiology:** Children, adolescents, pregnancy, mental health context, cognitively impaired proxy reports.

**Data validation and provenance:** Keep wellbeing ratings distinct from clinical screening tools; record scale versions and scores.

**Safety routing:** Suicidal ideation / severe distress requires defined human support pathway and safeguarding.

**Costs and resources potentially recorded:** Counselling, travel, self-help products, caregiving/time, work impact. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Validated instruments and mental health safeguards per review. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M15 - Menstrual, reproductive and sexual health tracking
**Category:** Reproductive.

**Setup baseline / eligibility:** Cycle preferences, anatomy/reproductive context, privacy controls, chosen care plans.

**Home observations / units and data definition:** Period start/end, flow, pain, symptoms, selected fertility or contraception notes.

**Conditional questions / age and physiology:** Only when relevant and chosen, not gender stereotype; adolescent privacy.

**Data validation and provenance:** Cycle calculations estimates only; missed days not pregnancy diagnosis.

**Safety routing:** Concerning bleeding, pain or symptom combination guidance.

**Costs and resources potentially recorded:** Menstrual products, transport, testing, care time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO reproductive health/local protocols. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M16 - Pregnancy, postnatal and maternal wellness
**Category:** Reproductive.

**Setup baseline / eligibility:** Verified pregnancy context when available, gestational stage, care plan, facility source.

**Home observations / units and data definition:** Relevant BP, symptoms, weight, visits, medication adherence, postpartum wellbeing and newborn links.

**Conditional questions / age and physiology:** Pregnancy-specific; careful gestational dating; proxy rights for newborn.

**Data validation and provenance:** Never apply adult weight-loss target or routine N-of-1 to pregnancy; source/stage recorded.

**Safety routing:** Danger signs require immediate validated escalation; professional care cannot be replaced.

**Costs and resources potentially recorded:** ANC transport, supplies, tests, lost work, care costs. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO ANC/PNC and Ghana GHS review. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M17 - Infant and child growth, feeding and development
**Category:** Children and ageing.

**Setup baseline / eligibility:** Verified DOB, age-in-days/months, measurement method, caregiver role and milestones.

**Home observations / units and data definition:** Weight, length/height, head circumference where age-appropriate, feeding, sleep, development concern, illness.

**Conditional questions / age and physiology:** Age- and sex-specific growth charts; caregiver authority; minor assent where applicable.

**Data validation and provenance:** WHO child growth curves and validated developmental tools only; units, recumbent length vs standing height.

**Safety routing:** Failure-to-thrive indicators and serious infant symptoms require clinician review.

**Costs and resources potentially recorded:** Formula/food, nappies, travel, caregivers’ time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO growth standards; developmental programme validation. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M18 - Heart failure, oedema and daily fluid status
**Category:** Cardiovascular.

**Setup baseline / eligibility:** Clinician-confirmed condition and care plan where possible, dry-weight baseline if prescribed.

**Home observations / units and data definition:** Weight, ankle swelling, shortness of breath, activity tolerance, fluid intake if ordered.

**Conditional questions / age and physiology:** Condition-specific programme, not universal suggestion.

**Data validation and provenance:** Track weight differences and timing; individualized change thresholds; no auto-diuretic action.

**Safety routing:** Worsening breathlessness/rapid swelling → clinician action plan.

**Costs and resources potentially recorded:** Scale, therapy costs, fluids, transport, time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Heart-failure guidance to be approved. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M19 - Kidney and urinary health
**Category:** Treatment and symptoms.

**Setup baseline / eligibility:** Kidney/urological history if volunteered, fluid restriction, prescribed monitoring.

**Home observations / units and data definition:** Urination frequency, pain/burning, color when chosen, oedema, BP if linked.

**Conditional questions / age and physiology:** Children, pregnancy, CKD stage, catheter/proxy context.

**Data validation and provenance:** Self-reported urine findings not lab test; output volume requires measured method.

**Safety routing:** Serious urinary red flags, low output with symptoms prompt assessment.

**Costs and resources potentially recorded:** Urine aids, travel, prescribed supplies, water. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Renal review; no CKD staging without labs. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M20 - Digestive and bowel health
**Category:** Treatment and symptoms.

**Setup baseline / eligibility:** Usual pattern, trigger suspicions, diet and medication context.

**Home observations / units and data definition:** Pain, reflux, nausea, vomiting, stool timing, Bristol stool scale, food triggers.

**Conditional questions / age and physiology:** Children/infants and pregnancy have different questions.

**Data validation and provenance:** Use coded stool scale and time; avoid diagnosing food intolerance.

**Safety routing:** Bleeding, dehydration, severe acute pain → guidance.

**Costs and resources potentially recorded:** Diet products, oral fluids, medication, lost work. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Validated GI symptom instruments. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M21 - Headache, migraine, seizures and neurologic episodes
**Category:** Treatment and symptoms.

**Setup baseline / eligibility:** Episode type previously evaluated if known, safety/clinician plan, caregiver role.

**Home observations / units and data definition:** Episode onset/end, severity, aura, triggers, recovery, witnessed signs, rescue plan.

**Conditional questions / age and physiology:** Age, safety and high-risk conditions; no unsupervised trials.

**Data validation and provenance:** Event chronology, source/witness, repeated episodes linked.

**Safety routing:** Seizure emergency indicators, sudden severe headache or neurologic deficits prompt urgent review.

**Costs and resources potentially recorded:** Transport, downtime, treatment resources, caregiver time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Neurology guidelines requires medical review. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M22 - Mobility, joint function and rehabilitation
**Category:** Function and ageing.

**Setup baseline / eligibility:** Mobility restrictions, therapy programme, baseline gait/function, falls history.

**Home observations / units and data definition:** Joint stiffness/pain, exercise adherence, range-of-motion if validated, functional goals.

**Conditional questions / age and physiology:** Older adults, post-injury, pregnancy, disability.

**Data validation and provenance:** Measured vs self-assessed ROM; fall count/time; appropriate functional instrument.

**Safety routing:** New weakness, falls with injury, neurologic symptoms → urgent guidance.

**Costs and resources potentially recorded:** Physiotherapy, supports, transport, exercise time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Physiotherapist-approved plans. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M23 - Skin, wounds and foot checks
**Category:** Treatment and symptoms.

**Setup baseline / eligibility:** Conditions/diabetes history, skin-risk profile, facility plan, photo preference.

**Home observations / units and data definition:** Lesion/wound photo with consent, site, pain, colour changes, discharge, foot observations.

**Conditional questions / age and physiology:** Diabetes/neuropathy, children and privacy sensitive photos.

**Data validation and provenance:** Photo provenance/consent; no image-only diagnosis; colour inaccurate across cameras.

**Safety routing:** Worsening infection or concerning wounds require care review.

**Costs and resources potentially recorded:** Dressings, hygiene, supplies, travel, time. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Wound-care clinician review. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M24 - Older-adult independence and cognition
**Category:** Function and ageing.

**Setup baseline / eligibility:** Care needs, consent capacity, functional baseline, assistive devices.

**Home observations / units and data definition:** ADL/IADL items, falls risk, mobility, cognition concerns, medication burden.

**Conditional questions / age and physiology:** Proxy authority must be verified; older adult autonomy protected.

**Data validation and provenance:** Validated instruments and respondent type; do not auto-label dementia.

**Safety routing:** New confusion/acute functional change prompts urgent care.

**Costs and resources potentially recorded:** Caregiving time, aids, home modifications, travel. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Geriatrics/WHO integrated care guidance. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M25 - Communicable/chronic infection follow-up
**Category:** Condition-specific.

**Setup baseline / eligibility:** Clinician plan if linked, treatment confidentiality tier, follow-up schedule.

**Home observations / units and data definition:** Selected symptom events, appointment adherence, medication events, adverse effects.

**Conditional questions / age and physiology:** TB/HIV and other diagnoses require extra access controls; no automatic condition inference.

**Data validation and provenance:** Sensitive condition records marked specially; imported vs self-entered.

**Safety routing:** Urgent adverse symptoms; no autonomous treatment interruptions.

**Costs and resources potentially recorded:** Travel, missed earnings, medicines, test supplies. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** GHS programme-specific protocols. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M26 - Oral, eye and hearing health
**Category:** Preventive and sensory.

**Setup baseline / eligibility:** Baseline limitations, assistive devices, previous visits.

**Home observations / units and data definition:** Pain, vision/hearing complaints, oral hygiene behaviour, changes in function.

**Conditional questions / age and physiology:** Children and older adults; accessible response modes.

**Data validation and provenance:** Self-report clearly separated from eye/hearing tests.

**Safety routing:** Sudden visual loss or other serious changes → urgent assessment.

**Costs and resources potentially recorded:** Dentist/optometrist/hearing aids, supplies, transport. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** Professional screening guidelines. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M27 - Environmental, work and exposure diary
**Category:** Environment and context.

**Setup baseline / eligibility:** Occupation, environmental interests, avoid collecting GPS by default.

**Home observations / units and data definition:** Smoke/air pollution exposure, heat, irritants, work shifts, user-volunteered tobacco/alcohol.

**Conditional questions / age and physiology:** Privacy, age, occupational vulnerability.

**Data validation and provenance:** Manual vs sensor source, unit and device provenance; avoid false causation.

**Safety routing:** Hazardous exposures require established safety advice.

**Costs and resources potentially recorded:** PPE, travel, cooling, filters, work-time cost. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** WHO environmental health guidance. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

### M28 - Social connection, care access and financial burden
**Category:** Social and economic.

**Setup baseline / eligibility:** Access preferences, support network, household constraints, currency and payer preferences.

**Home observations / units and data definition:** Loneliness/social support, care barriers, lost time/income, transport and direct costs, user-defined good day.

**Conditional questions / age and physiology:** All ages by appropriate version; sensitive personal finances optional.

**Data validation and provenance:** No coercive sensitive financial disclosure, amount and currency provenance.

**Safety routing:** Danger/violence concerns routed to appropriate support policy.

**Costs and resources potentially recorded:** Direct, nonmedical, time and opportunity costs; primary resource ledger. User can explicitly report zero or unknown; no implicit expenditure from scheduled events.

**Evidence/approval requirement:** CHEERS 2022 as analysis transparency reference. The proposed interpretation or escalation requires reviewed, versioned local rules; user measurement capture itself must not infer diagnosis.

## Programme composition (no duplicate observations)
A "Diabetes Programme" composes M04 + M12 + M10 + M09 + M23; a "Heart Failure Programme" composes M18 + M02 + M11 + M12; an ANC home-monitoring plan may compose M16 + M02 + M12 and pregnancy-specific questionnaires; an older-adult plan may compose M24 + M22 + M12 + M08. All view the same underlying observations and ledger expenses.

## Activation levels
Level 0 information-only; Level 1 low-risk user-selected tracking; Level 2 sensitive/age-specific with relevant notices and proxy/assent; Level 3 requiring verified clinician plan for target or action thresholds; Level 4 clinician/research supervised investigation only. Each module has a `minimum_activation_level` and optional source-dependent rules.

# 04. Measurement validation, evidence governance and clinical safety

## 4.1 Design principle: recording is not diagnosing
The module catalogue provides optional self-monitoring. Capturing a raw home observation does not constitute a clinical diagnosis, risk score, treatment recommendation, or validated warning. Distinguish **syntactic validation** (field/type/unit), **plausibility prompts** (check possible error without deleting true extremes), **condition-specific clinical action rules** (reviewed guidance), **escalation** (urgent symptoms assessed independent of numeric threshold), and **analytical inference** (research-only until validated). Do not generate adult cutoffs for children or normal targets from unknown pregnancy/medication status.

## 4.2 Rule engine contract
A rule must be uniquely versioned and reviewable. Required fields: `rule_id`, `module_id`, `metric_codes`, `applies_to` (age intervals, sex-specific physiology, pregnancy, known condition, verified care plan, source and device), `measurement_method`, `code_system`, `unit_ucum`, `thresholds`, `temporal_context`, `quality_checks`, `action_category`, `user_facing_message`, `facility_action_path`, `references`, `citation_version_date`, `approved_by`, `approved_at`, `effective_from`, `expires_or_review_by`, `localization`, `test_fixture_ids`, `retraction_state`.

Rules are signed/validated configuration, not arbitrary executable expressions downloaded from a server. Missing applicable rule => accept well-formed raw value with "not interpreted", not "normal". Professional individualised targets take precedence only when verified, versioned and scoped to that person. A global update never retroactively rewrites a raw value; record which rule version was used.

## 4.3 Validation layers
| Layer | Examples | Allowed response |
|---|---|---|
| Input type | numeric vs string; no empty required answer | field error, remain on step |
| Unit semantics | mmol/L vs mg/dL; °C vs °F; kg vs lb | explicit conversion retaining original |
| Logical consistency | diastolic >= systolic; negative quantity; future date | ask recheck; preserve entered data as draft where needed |
| Plausibility | impossible growth jump or meter mis-entry | ask to verify, do not suppress a genuine critical value |
| Completeness | missing device or fasting context | mark uncertainty, ask optional question |
| Clinical context | pregnant, child, supervised insulin, valid clinician plan | select appropriate approved evidence rules only |
| Safety escalation | severe symptoms or defined dangerous readings | display help immediately, record warning acknowledgement without conditioning emergency advice on save |
| Trend computation | multi-day moving average, outlier and missingness | show descriptive interpretation with provenance and limitation |

## 4.4 Standards to verify, not blindly hard-code
- Blood pressure: AHA home measurement guidance and 2025 ACC/AHA adult guidance; record cuff, posture, arm, timing and repeat pair; pregnancy and paediatrics require separate rules. See https://www.heart.org/en/health-topics/high-blood-pressure/understanding-blood-pressure-readings/monitoring-your-blood-pressure-at-home and https://www.jacc.org/doi/10.1016/j.jacc.2025.05.007.
- Glucose: current ADA Standards of Care and international/local diabetes protocols; explicitly compare mg/dL and mmol/L, measurement conditions and person-specific targets. Distinguish hypoglycaemia response from diagnosis and insulin dosing. Threshold decisions require a versioned medical review.
- Children: WHO Growth Standards, including age/sex-specific reference and exact age; https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age . For ages outside the WHO 0–5 standards verify applicable WHO 5–19 references or local policy.
- Activity: WHO activity guidance by age/condition; do not issue universal targets for high-risk limitations without review.
- Respiratory: FDA device-accuracy caveats and symptom context; a lone consumer SpO2 may be unreliable.
- Pregnancy/postpartum: WHO ANC/PNC/Ghana GHS protocol and clinical-reviewer sign-off for danger signs; self-monitoring does not replace ANC.
- Mental health: validated questionnaire licence, age suitability, scoring, safeguarding and crisis guidance for each operating jurisdiction; do not infer psychiatric diagnosis from mood sliders.
- Medicine: never automate dose changes or medicine withdrawal. Record adherence accurately, respecting provider plan and medicines' safety.

## 4.5 Action categories and precedence
`ENTRY_ERROR` (invalid format; no claim), `VERIFY` (unit/plausibility), `EDUCATION`, `ROUTINE_REVIEW`, `PROMPT_PROFESSIONAL`, `URGENT_CARE`, `UNSUPPORTED_RULE`. Urgent symptom messages outrank convenience prompts. The system can advise appropriate action but must avoid implying that a human clinician has reviewed the entry when this did not happen. Show "If you have severe symptoms, seek urgent medical help" through localized guidance where warranted, not as a substitute for emergency services.

## 4.6 Test suites
Test boundaries and unit switching; physiologic strata; pregnancy and child exclusions; midnight timestamps; two-step BP paired readings; high/low readings not rejected; false "normal" prevented; source attribution; missing data; rapid duplicate button presses and offline submission retry; alert rule expired; loss of clinical context; corrections to an already-shared observation; delayed notifications; non-English locale and accessible screen readers. Rules lacking reviewer status cannot activate diagnosis, categorization, medical dosing or high-consequence triage in real-patient mode.

## 4.7 Human sign-off checklist
Clinical lead signs evidence date, original guideline and applicability, metric code/unit, interpretation and local Ghana practice, patient educational copy, escalation service availability, three boundary fixtures, contraindications, and scheduled review cycle. Record owner of the rule and ability to withdraw it quickly without losing historical raw observations.

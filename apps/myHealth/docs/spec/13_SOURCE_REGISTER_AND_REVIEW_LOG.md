# 13. Evidence register, literature sources and accountable reviews

## Origin of product and design requirements
- User's October 2026 discussion: new one-app myHealth Home, seven settings/profile sections, 28-group consolidated tracking, one-item-per-screen surveys, cost/resource measurement for all applicable check-ins/trials, split sharing permissions and native security.
- Earlier user-supplied **interactive companion HTML prototype**: large touch targets, conversation wizards, progress, low-literacy help, daily log and cost/insight charts. This was a DEMONSTRATION with hardcoded fictitious values and insecure four-digit PIN; do not ship those.
- Earlier **Terra myHealth integration brief**: boundary among personal observations, professional record exchange and shared foundation, granular record sharing, caregiver distinction, biometrics/key security, offline-first.
- Earlier **personal research master plan**: longitudinal monitoring, personal trials, affordability/Cost per Good Day, human participant consent and staged statistics.
- October 12 field-test readiness note: synthetic-only evidence; no clinical patient-use authorisation and backend/security restrictions described at that time. Refresh this evidence against *current repository* rather than assuming all findings remain unchanged.

## Authoritative technical and scientific resources
1. CENT 2015 N-of-1 reporting: Vohra et al. BMJ 2015, https://www.bmj.com/content/350/bmj.h1738.full ; E&E https://doi.org/10.1136/bmj.h1793. Use for trial design/reporting, not a substitute for ethics/research supervision.
2. CHEERS 2022 health economic reporting: https://www.bmj.com/content/376/bmj-2021-067975 ; https://www.ispor.org/heor-resources/good-practices/cheers. Reporting guidance, not modelling validation.
3. EDPB Guidelines 05/2020 on consent, https://www.edpb.europa.eu/documents/guideline/guidelines-052020-on-consent-under-regulation-2016679_en. Conditionality/unbundling guidance relevant to EU GDPR; obtain region-specific counsel.
4. Ghana Data Protection Act 2012 (Act 843) and Ghana Data Protection Commission as local privacy-law starting points; obtain current official law and counsel review before live deployment. Do not assume automatically compliant.
5. US HHS HIPAA de-identification guidance (for covered uses), https://www.hhs.gov/hipaa/for-professionals/special-topics/de-identification/index.html. Safe Harbor and Expert Determination, not global guarantee.
6. Apple LocalAuthentication/Keychain https://developer.apple.com/documentation/localauthentication/accessing-keychain-items-with-face-id-or-touch-id .
7. Android BiometricPrompt and Keystore https://developer.android.com/identity/sign-in/biometric-auth .
8. OWASP Mobile Application Security Verification Standard https://mas.owasp.org/MASVS/ .
9. AHA home BP procedure https://www.heart.org/en/health-topics/high-blood-pressure/understanding-blood-pressure-readings/monitoring-your-blood-pressure-at-home and 2025 ACC/AHA https://www.jacc.org/doi/10.1016/j.jacc.2025.05.007 .
10. WHO child growth BMI-for-age https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age .
11. HL7 FHIR R4 QuestionnaireResponse https://hl7.org/fhir/R4/questionnaireresponse.html ; FHIR resources used as interoperability mapping targets, not certification.

## Evidence maturity legend
- **Established authority cited:** direct publicly available standards/guidance as of package creation.
- **Product design proposal:** choices from the user conversation/earlier companion; needs field usability validation.
- **Clinical review pending:** interpretation thresholds, actions and population applicability; not activated as real-patient rules without signoff.
- **Security evidence pending:** native implementation, threats, penetration tests, key recovery and claims.
- **Statistical review pending:** Bayesian priors/models, adaptation, pooling and economic comparability.
- **Legal/ethics review pending:** study enrolment conditions, cross-border transfers, child assent, controller responsibilities and retention.

## Named reviewer slots (to fill before activation)
| Domain | Required reviewer role | Sign-off evidence |
|---|---|---|
| Clinical thresholds and red flags | qualified clinical lead for each programme and jurisdiction | rule-bundle version, approved guideline, test fixtures |
| Family/pregnancy/children | relevant paediatric, maternal and safeguarding leads | age/capacity protocol, proxy/assent and referral rules |
| N-of-1 methodology | trialist and biostatistician | simulation, analysis plan, CENT reporting validation |
| Health economics | health economist | perspective, cost allocation and resource dictionary, CHEERS mapping |
| Data protection | Ghana privacy counsel/DPO + additional local counsel as expansion requires | DPIA, lawful basis, transfers, notices and DPA |
| Cybersecurity | mobile and backend security assessor | MASVS control tests, independent pen-test and restore drills |
| Product/accessibility | representative user panels, accessibility specialist | device/user tests and screenshot parity |
| Deployment | authorised accountable release owner | explicit production GO, signed artifacts, rollback and incident response |

## Open decisions (not hidden assumptions)
- Confirm precise current app navigation/tab labels and keep or adapt existing Home when the agent inspects source.
- Confirm whether all seven blocks live under a Profile hub, a Settings hub, or profile first with Settings subroutes; specification recommends one hub.
- Select jurisdiction-specific data controller(s) and legal bases; determine whether any separately sponsored research programme will have mandatory study-specific data transfer, without coercive global app consent.
- Identify appropriate vetted clinical guideline edition, per measurement and Ghana operational pathway; define approvers.
- Choose exact portable encrypted local database and key wrapping for Flutter with tested iOS/Android support, and secure PWA limitations.
- Decide verified recipient and external de-identification risk approval process; optional research hosting and data residency.
- Define participant eligibility and ethics boundary for low-risk self-experimentation and N-of-1 adaptation.
- Confirm the existing companion HTML prototype and current Flutter screenshot access for actual side-by-side approval.

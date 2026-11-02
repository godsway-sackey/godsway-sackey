# 07. N-of-1, personal discovery and prospective Bayesian analysis protocol

## 7.1 Scientific aim and boundaries
Personal discovery is a scientifically disciplined, optional part of myHealth, not a diagnostic or prescribing engine. It may compare suitable low-risk routines and observations at home, with separate ethical and clinical approval for any protocol that includes consequential treatment changes, prescription changes, pregnancy-related interventions, vulnerable participants or research intended to generate generalisable evidence. The app cannot automatically claim "personalised medicine" from 28 days of logging.

## 7.2 Preliminary monitoring: a four-week readiness milestone
Offer an optional trends review after roughly four weeks, **not an automatic diagnosis or trial invitation to every user**. Check outcome completeness, interval regularity, within-person variability, instrument reliability, potential confounders, age/capacity, safety and user interest. Missingness is part of the dataset; do not invent readings. Consider a longer baseline for highly variable/slow-changing effects, and sometimes shorter for simple routines where scientifically warranted. The four-week milestone never overrides design-specific sample size or power considerations.

## 7.3 Separate activity from effect
Define (a) proposed intervention/activity, (b) schedule, (c) activity performed yes/no/partial, start/end/time and coarse context location (Home/Work/Other; no GPS by default), (d) resource and cost lines, (e) independent primary outcome observation and notes, (f) adverse event and deviation from plan, (g) evidence of persistence and data completeness. Neither scheduling an activity nor tapping Done creates a health benefit observation.

## 7.4 Suitable study designs
| Class | Procedure | Causal strength and limitations |
|---|---|---|
| Daily pattern finder | longitudinal observations with exposure logging | descriptive association; no experimental allocation |
| A-B | baseline A followed by routine B | weak causal attribution due to trends and confounding |
| A-B-A-B or B-A-B-A | multiple switches with reversibility | stronger within-person contrast when order and carryover addressed |
| Balanced paired randomized crossover | randomized paired order of A/B with multiple periods | preferred where feasible and safe for reversible exposures |
| A-B-C or 3-option rotation | more than two low-risk options and adequate periods | larger burden; needs specific design and multiplicity approach |
| Adaptive N-of-1 | Bayesian response-adaptive allocation | **research-only/locked until ethics, statistical simulation, governance and prospective design approvals** |

Do not call every before/after or observational study an N-of-1 randomized trial. Follow CENT 2015 reporting of period lengths, run-in, washout, sequence generation, outcomes and protocol deviations: https://www.bmj.com/content/350/bmj.h1738.full and https://doi.org/10.1136/bmj.h1793 .

## 7.5 Conversation-driven nine-step protocol builder
1. **Introduction:** examples, uncertainty and limits; choose observational vs compare routines; separate research enrolment.
2. **Goal:** what outcome meaningful to this person? formulate a measurable personal objective.
3. **Interventions:** low-risk alternatives with descriptions, safety eligibility, excluded medicine/herb/care-plan changes without formal oversight.
4. **Primary outcome:** measure name, instrument/unit, scale anchors, direction of improvement, minimally important difference and observation time; secondaries optional.
5. **Design:** risk-appropriate A-B, repeated crossover etc; show what result can and cannot demonstrate.
6. **Baseline and washout:** baseline optional when valid, assess habituation, carryover and reversibility; never impose an arbitrary fixed washout for all routines.
7. **Duration and schedule:** periods, days per period, repeat count, sequence and random seed/provenance when approved. Compute complete total `run-in + baseline + sum(period days) + washouts + planned gaps`; preview calendar and burden.
8. **Adherence, expenses and reminders:** activity time, outcome prompts, missed-activity reasons, resource costs, adverse events and separate sharing rights.
9. **Review/approve:** full immutable plan, version, participant choices, explicit safe-protocol acceptance, final Confirm. Start only if appropriate eligibility flags active.

Each question is one screen with Previous/Next and review/edit. Modifying protocol after start creates an amendment with reason/version, not hidden rewriting.

## 7.6 Methodological pre-registration before any confirmatory claim
Specify PICO-like question, eligible population and intervention risk, primary endpoint, measurement error and clinically/user-meaningful threshold, baseline, outcome frequency, block length, time trends, autocorrelation, carryover, washout rationale, randomisation seed/method, adherence estimand (assignment-based vs performed), missing data strategy, early stopping/adverse events, multiple outcomes and planned analysis. Register/version lock trial before looking at outcomes if claiming confirmatory inference. Describe pragmatic blinding limitations. Sample size and design adequacy require simulation in a representative data generating process; avoid universal "7 days per intervention" recommendations.

## 7.7 Initial safe analytics
Always start with raw timeline, phase labels, observed measurement count, missing count, descriptive central tendency (mean/median when suitable), variability, uncertainty context, observed adherence and resource spending. Plot actual recordings rather than smoothed imaginary observations. Show confounder notes and phase-start markers. Inform users when sample insufficient or measurement frequency uneven.

## 7.8 Bayesian model: research stage
Candidate continuous primary endpoint model: `y_t ~ Normal(mu_t, sigma)` where `mu_t = alpha + beta*I(B at t) + gamma*time_t + delta*carryover_t + theta*covariates_t + u_t`; serial dependence may be represented by `u_t = rho*u_(t-1)+eps_t`. Ordinal/binary/count endpoint families require appropriate likelihoods, never default Normal. Prespecify priors (sceptical regularising beta, weakly informative variance/time/carryover bounds), posterior checks, MCMC convergence criteria (when used), sensitivity to priors, period effects, missingness and nonadherence. Extract posterior contrast, interval, probability difference exceeds *predefined meaningful effect*, and decision with `insufficient_evidence` option. Nonstationary treatments (weight change, learning) may invalidate crossover even with washout.

## 7.9 Costs jointly with outcome
Cost is a tagged outcome/resource collection linked to intervention and period. Model paid vs estimated cost, non-normal cost distribution, unpaid time and indirect costs separately; define individual/household/provider/societal perspectives. Report raw cost per phase, rate of missing, total and incremental cost, optionally a pre-defined "Cost per Good Day" measure. Joint/correlated Bayesian cost-outcome modelling and hierarchical pooling **only after** statistically reviewed validation, sufficient comparability, explicit research consent, privacy evaluation and fairness assessment. One person's result cannot become a treatment recommendation to another by default.

## 7.10 Adaptive and pooling safeguards
Response-adaptive allocation is disabled by default. Before activation require protocol specifying allowable adaptations, decision frequency, prior and posterior stopping thresholds, type-I error or operating-characteristics simulations, safety oversight, adverse-event stopping, audit and protocol transparency, conflict with participant preference, compliance review. Pooling series of N-of-1 results requires harmonized outcome instruments, intervention equivalence, population effects plus individual heterogeneity, hierarchical assumptions, bias evaluation, de-identification and research approvals. Never train a user-facing autonomous treatment recommender on unreviewed exports.

## 7.11 Trial report and visualisations
Plot period calendar, actual observations as points, phase-specific summaries, missing days, intervention performed/not performed, estimated/paid expenses by category, cost/benefit exploration, posterior difference with interval (if validated), sensitivity summaries, adverse events, and self-reflection. Export participant report with explicit study class, methodology, start/end, protocol amendments, sample size, adherence, missingness, costs, limitations and separate sharing controls. CENT 2015 remains a principal reporting target for rigorous N-of-1 crossover studies; CHEERS 2022 for formal economic evaluations, not for every app dashboard.

## 7.12 Ethics and regulatory gates
An app routine tracker can allow very low-risk personal wellbeing comparisons subject to reviewed safety classification. Any protocol involving prescription medicines, supplements with plausible significant effects, herbal remedies, physiological harm, diagnosis-specific targets, children, pregnancy or clinician-managed disease changes must be blocked from unsupervised initiation pending approved clinical/research pathways. Provide adverse event reporting, stop/pause action and emergency prompts. Professional/ethics bodies determine clinical trial obligations; software cannot self-authorize.

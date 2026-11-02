import '../../core/models.dart';

/// Whether a provider's terms allow it to use submitted content.
enum ProviderDataTier {
  /// e.g. a free tier where the provider may use content to improve products.
  freeContentMayBeUsed,

  /// Paid / contracted tier with appropriate data terms.
  contracted,
}

class AiProviderInfo {
  const AiProviderInfo({required this.label, required this.tier});
  final String label;
  final ProviderDataTier tier;
}

/// Record of a user's explicit per-job opt-in. Never holds keys or content.
class AiTransmissionConsent {
  const AiTransmissionConsent({
    required this.jobId,
    required this.at,
    required this.providerLabel,
    required this.sendsImage,
    required this.disclosureVersion,
  });
  final String jobId;
  final DateTime at;
  final String providerLabel;
  final bool sendsImage;
  final String disclosureVersion;
}

enum AiBlockReason {
  aiDisabled('AI is turned off'),
  noProvider('No AI provider is set up'),
  offline('Device is offline'),
  sensitiveNeedsApproval('Medical / sensitive documents need an approved, contracted provider'),
  freeTierSensitive('Free-tier AI may reuse content; not allowed for sensitive documents'),
  consentMissing('You have not approved sending this job');

  const AiBlockReason(this.message);
  final String message;
}

class AiRequestContext {
  const AiRequestContext({
    required this.jobId,
    required this.sensitivity,
    this.aiEnabled = false,
    this.provider,
    this.online = false,
    this.consent,
    this.organisationApprovedSensitive = false,
  });

  final String jobId;
  final SensitivityLevel sensitivity;
  final bool aiEnabled;
  final AiProviderInfo? provider;
  final bool online;
  final AiTransmissionConsent? consent;
  final bool organisationApprovedSensitive;
}

class AiPolicyDecision {
  const AiPolicyDecision(this.reasons);
  final List<AiBlockReason> reasons;
  bool get allowed => reasons.isEmpty;

  String get userMessage => allowed
      ? 'AI may be used for this job.'
      : 'AI unavailable (local text and review still work): ${reasons.first.message}.';
}

/// Domain-level gate for any remote AI call (AGENTS.md privacy rules).
/// Fails closed: every condition must pass. A stored API key alone is never
/// a reason to send content.
class PrivacyPolicyEngine {
  const PrivacyPolicyEngine();

  AiPolicyDecision evaluate(AiRequestContext ctx) {
    final reasons = <AiBlockReason>[];
    if (!ctx.aiEnabled) reasons.add(AiBlockReason.aiDisabled);
    final provider = ctx.provider;
    if (provider == null) reasons.add(AiBlockReason.noProvider);
    if (!ctx.online) reasons.add(AiBlockReason.offline);
    if (ctx.sensitivity == SensitivityLevel.medical && provider != null) {
      if (provider.tier == ProviderDataTier.freeContentMayBeUsed) {
        reasons.add(AiBlockReason.freeTierSensitive);
      } else if (!ctx.organisationApprovedSensitive) {
        reasons.add(AiBlockReason.sensitiveNeedsApproval);
      }
    }
    final consent = ctx.consent;
    if (consent == null || consent.jobId != ctx.jobId) {
      reasons.add(AiBlockReason.consentMissing);
    }
    return AiPolicyDecision(reasons);
  }
}


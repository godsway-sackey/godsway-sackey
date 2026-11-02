import 'package:meta/meta.dart';

/// Result of evaluating device cloud sync/backup budget quota.
@immutable
class CloudSyncQuotaCheck {
  final bool isAllowed;
  final int operationsUsed24h;
  final int maxAllowed24h;
  final int remainingQuota;
  final Duration? timeUntilNextReset;
  final String statusMessage;

  const CloudSyncQuotaCheck({
    required this.isAllowed,
    required this.operationsUsed24h,
    required this.maxAllowed24h,
    required this.remainingQuota,
    this.timeUntilNextReset,
    required this.statusMessage,
  });
}

/// Enforces the field testing budget guard: caps automated cloud backup,
/// writing, or reading to maximum 2 operations per device per 24 hours to avoid
/// unnecessary egress and Cloudflare D1 costs.
///
/// Offline encrypted exchange between health workers remains unlimited.
class CloudSyncRateLimiter {
  static const int defaultMaxOperations24h = 2;
  static const Duration rollingWindow = Duration(hours: 24);

  final int maxOperations24h;
  final DateTime Function() _clock;
  final List<DateTime> _history = [];

  CloudSyncRateLimiter({
    this.maxOperations24h = defaultMaxOperations24h,
    DateTime Function()? clock,
    List<DateTime>? initialHistory,
  }) : _clock = clock ?? DateTime.now {
    if (initialHistory != null) {
      _history.addAll(initialHistory);
    }
  }

  void _pruneOldEntries(DateTime now) {
    final cutoff = now.subtract(rollingWindow);
    _history.removeWhere((ts) => ts.isBefore(cutoff));
  }

  /// Checks whether a cloud sync/backup operation is currently permitted.
  CloudSyncQuotaCheck checkQuota() {
    final now = _clock();
    _pruneOldEntries(now);

    final used = _history.length;
    final remaining = (maxOperations24h - used).clamp(0, maxOperations24h);
    final allowed = used < maxOperations24h;

    Duration? timeUntilReset;
    if (!allowed && _history.isNotEmpty) {
      final oldestInWindow = _history.first;
      timeUntilReset = oldestInWindow.add(rollingWindow).difference(now);
      if (timeUntilReset.isNegative) timeUntilReset = Duration.zero;
    }

    final message = allowed
        ? 'Cloud sync quota available ($used/$maxOperations24h used in last 24h).'
        : 'Daily cloud sync quota reached ($used/$maxOperations24h in last 24h). '
            'Offline encrypted exchange remains available to prevent cloud cost overruns.';

    return CloudSyncQuotaCheck(
      isAllowed: allowed,
      operationsUsed24h: used,
      maxAllowed24h: maxOperations24h,
      remainingQuota: remaining,
      timeUntilNextReset: timeUntilReset,
      statusMessage: message,
    );
  }

  /// Attempts to record a cloud sync operation. Returns true if permitted and
  /// recorded, or false if the 2-per-24h budget limit was exceeded.
  bool recordOperation() {
    final now = _clock();
    _pruneOldEntries(now);

    if (_history.length >= maxOperations24h) {
      return false;
    }

    _history.add(now);
    return true;
  }

  /// Serializes recent operation timestamps for persistent device storage.
  List<String> toIsoHistory() {
    final now = _clock();
    _pruneOldEntries(now);
    return _history.map((d) => d.toUtc().toIso8601String()).toList();
  }

  /// Reconstitutes the rate limiter from stored ISO timestamps.
  factory CloudSyncRateLimiter.fromIsoHistory(
    List<dynamic> list, {
    int maxOperations24h = defaultMaxOperations24h,
    DateTime Function()? clock,
  }) {
    final parsed = list
        .map((s) => DateTime.tryParse(s.toString())?.toUtc())
        .whereType<DateTime>()
        .toList();
    return CloudSyncRateLimiter(
      maxOperations24h: maxOperations24h,
      clock: clock,
      initialHistory: parsed,
    );
  }
}


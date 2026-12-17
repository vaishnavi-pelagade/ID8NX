import 'dart:math';

/// Exponential backoff with an upper bound and optional jitter.
///
/// There is deliberately no maximum attempt count: a visit is the agent's
/// work, so the app never gives up on it. The cap keeps a phone that was
/// offline all day from waiting hours once the signal returns.
class RetryPolicy {
  const RetryPolicy({
    this.baseDelay = const Duration(seconds: 5),
    this.maxDelay = const Duration(minutes: 5),
    this.jitter = 0.2,
    Random? random,
  }) : assert(jitter >= 0 && jitter < 1),
       _random = random;

  final Duration baseDelay;
  final Duration maxDelay;

  /// Spreads each delay by ±[jitter] (as a fraction), so phones that come
  /// back online at the same time don't all retry in lockstep.
  final double jitter;

  final Random? _random;

  /// How long to wait after the [attempt]-th failure (1-based).
  Duration delayFor(int attempt) {
    assert(attempt >= 1);
    // Cap the exponent before shifting so very large attempt counts can't
    // overflow the int.
    final exponent = min(attempt - 1, 20);
    final rawMs = baseDelay.inMilliseconds * (1 << exponent);
    final cappedMs = min(rawMs, maxDelay.inMilliseconds);

    if (jitter == 0) return Duration(milliseconds: cappedMs);

    final random = _random ?? Random();
    final spread = 1 + jitter * (random.nextDouble() * 2 - 1);
    final jitteredMs = (cappedMs * spread).round();
    return Duration(milliseconds: min(jitteredMs, maxDelay.inMilliseconds));
  }
}

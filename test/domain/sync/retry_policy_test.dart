import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:id8nx/domain/sync/retry_policy.dart';

void main() {
  test('grows exponentially from the base delay', () {
    const policy = RetryPolicy(baseDelay: Duration(seconds: 2), jitter: 0);

    expect(policy.delayFor(1), const Duration(seconds: 2));
    expect(policy.delayFor(2), const Duration(seconds: 4));
    expect(policy.delayFor(3), const Duration(seconds: 8));
  });

  test('never exceeds the max delay, even after many attempts', () {
    const policy = RetryPolicy(baseDelay: Duration(seconds: 5), maxDelay: Duration(minutes: 5), jitter: 0);

    expect(policy.delayFor(10), const Duration(minutes: 5));
    expect(policy.delayFor(1000), const Duration(minutes: 5));
  });

  test('jitter stays within the configured spread', () {
    final policy = RetryPolicy(baseDelay: const Duration(seconds: 10), jitter: 0.2, random: Random(42));

    for (var i = 0; i < 200; i++) {
      final ms = policy.delayFor(1).inMilliseconds;
      expect(ms, inInclusiveRange(8000, 12000));
    }
  });
}

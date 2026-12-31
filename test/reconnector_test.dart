import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/services/reconnect_policy.dart';
import 'package:las_fuesas/core/services/reconnector.dart';

const _policy = ReconnectPolicy(
  maxAttempts: 2,
  delay: Duration(seconds: 2),
  stablePeriod: Duration(seconds: 30),
);

void main() {
  late Reconnector reconnector;

  setUp(() => reconnector = Reconnector(_policy));
  tearDown(() => reconnector.dispose());

  /// Whether there was another attempt, letting its delay pass.
  Future<bool> attempt(WidgetTester tester) async {
    final next = reconnector.waitForNextAttempt();
    await tester.pump(_policy.delay);
    return next;
  }

  testWidgets('allows as many attempts as the policy says', (tester) async {
    expect(await attempt(tester), isTrue);
    expect(await attempt(tester), isTrue);
    expect(await attempt(tester), isFalse);
  });

  testWidgets('counts anew after playing steadily', (tester) async {
    await attempt(tester);
    await attempt(tester);

    reconnector.trackStability(isSteady: true);
    await tester.pump(_policy.stablePeriod);

    expect(await attempt(tester), isTrue);
  });

  testWidgets('does not count anew if interrupted before', (tester) async {
    await attempt(tester);
    await attempt(tester);

    reconnector.trackStability(isSteady: true);
    await tester.pump(const Duration(seconds: 10));
    reconnector.trackStability(isSteady: false);
    await tester.pump(_policy.stablePeriod);

    expect(await attempt(tester), isFalse);
  });
}

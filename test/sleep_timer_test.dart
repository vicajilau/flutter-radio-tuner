import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/services/sleep_timer.dart';

void main() {
  testWidgets('counts down and expires once', (tester) async {
    final ticks = <int>[];
    var expired = 0;
    SleepTimer().start(
      const Duration(seconds: 3),
      onTick: ticks.add,
      onExpired: () => expired++,
    );

    await tester.pump(const Duration(seconds: 10));

    expect(ticks, [3, 2, 1, 0]);
    expect(expired, 1);
  });

  testWidgets('starting again replaces the countdown', (tester) async {
    var expired = 0;
    final timer = SleepTimer();
    void start(int seconds) => timer.start(
      Duration(seconds: seconds),
      onTick: (_) {},
      onExpired: () => expired++,
    );

    start(2);
    start(5);
    await tester.pump(const Duration(seconds: 3));
    expect(expired, 0);

    timer.cancel();
    await tester.pump(const Duration(seconds: 10));
    expect(expired, 0);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/providers/playback_provider.dart';

import 'support/fake_platforms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lists a station as recently played as soon as it is played', () async {
    final container = (await startPlayback()).container;
    container.read(browserProvider);
    await settle();

    final other = Station.fromJson({
      'stationuuid': 'def',
      'name': 'Other Radio',
      'url': 'https://other.test/live',
    });
    await container.read(playbackProvider.notifier).playStation(other);
    await settle();

    expect(container.read(browserProvider).historyStations.map((s) => s.name), [
      'Other Radio',
      'Test Radio',
    ]);
  });
}

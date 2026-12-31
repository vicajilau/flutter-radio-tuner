import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/providers/playback_provider.dart';

import 'support/fake_platforms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeConnectivity connectivity;
  late FakeJustAudio justAudio;
  late ProviderContainer container;

  setUp(() async {
    final playback = await startPlayback();
    container = playback.container;
    justAudio = playback.audio;
    connectivity = playback.connectivity;
  });

  test('does not resume after a pause made outside the app', () async {
    justAudio.players.last.setPlayingExternally(false);
    await settle();

    connectivity.emit(ConnectivityResult.mobile);
    await settle();

    expect(justAudio.loads, 1);
    expect(container.read(playbackProvider).isPlaying, isFalse);
  });

  test('resumes when the connection returns after being lost', () async {
    connectivity.emit(ConnectivityResult.none);
    await settle();
    expect(container.read(playbackProvider).isPlaying, isFalse);

    connectivity.emit(ConnectivityResult.wifi);
    await settle();

    expect(container.read(playbackProvider).isPlaying, isTrue);
    expect(container.read(playbackProvider).error, isNull);
  });

  test('keeps resuming after several connection losses', () async {
    for (var i = 0; i < 2; i++) {
      connectivity.emit(ConnectivityResult.none);
      await settle();
      connectivity.emit(ConnectivityResult.wifi);
      await settle();
    }

    expect(container.read(playbackProvider).isPlaying, isTrue);
  });

  test('resumes again if playback was restarted outside the app', () async {
    justAudio.players.last.setPlayingExternally(false);
    await settle();
    justAudio.players.last.setPlayingExternally(true);
    await settle();

    connectivity.emit(ConnectivityResult.none);
    await settle();
    connectivity.emit(ConnectivityResult.wifi);
    await settle();

    expect(container.read(playbackProvider).isPlaying, isTrue);
  });
}

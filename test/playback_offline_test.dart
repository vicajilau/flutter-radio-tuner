import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/providers/playback_provider.dart';

import 'support/fake_platforms.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late FakeConnectivity connectivity;
  late FakeJustAudio audio;
  late ProviderContainer container;

  PlaybackState state() => container.read(playbackProvider);
  Playback playback() => container.read(playbackProvider.notifier);

  Future<void> leaveAndReturn() async {
    for (final lifecycle in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(lifecycle);
    }
    await settle();
  }

  setUp(() async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final started = await startPlayback();
    container = started.container;
    audio = started.audio;
    connectivity = started.connectivity;

    // The network is lost, and comes back without any change being reported.
    connectivity.emit(ConnectivityResult.none);
    await settle();
    expect(state().error, PlaybackError.noInternet);
  });

  test('checks the connection again when play is pressed', () async {
    connectivity.current = [ConnectivityResult.wifi];

    playback().togglePlay();
    await settle();

    expect(audio.loads, 2);
    expect(state().error, isNull);
    expect(state().isPlaying, isTrue);
  });

  test('keeps the error if play is pressed while still offline', () async {
    playback().togglePlay();
    await settle();

    expect(audio.loads, 1);
    expect(state().error, PlaybackError.noInternet);
  });

  test('resumes on returning to the app once back online', () async {
    connectivity.current = [ConnectivityResult.wifi];

    await leaveAndReturn();

    expect(audio.loads, 2);
    expect(state().error, isNull);
    expect(state().isPlaying, isTrue);
  });

  test('does not resume on return if the radio was stopped', () async {
    connectivity.current = [ConnectivityResult.wifi];
    await playback().stopRadio();

    await leaveAndReturn();

    expect(audio.loads, 1);
  });
}

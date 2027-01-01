import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// The radio, as whoever takes its place needs it.
abstract interface class RadioControls {
  /// Stops sounding, without forgetting what was on.
  Future<void> suspend();

  /// Leaves the radio silent when it gets its place back.
  void stayQuiet();

  /// Plays again what [suspend] stopped, unless there is a reason not to.
  Future<void> resume();
}

/// What can borrow the controls of the system from the radio for a while.
abstract interface class SystemControls {
  void onSystemPlay();
  void onSystemPause();
  void onSystemStop();
}

/// Decides who sounds: the radio, or whoever borrows its place for a while.
///
/// It is also what the system sees of the app: the notification, the lock screen
/// and the buttons of headphones. It tells them what is sounding, and passes on
/// what is asked there.
class AudioCoordinator extends BaseAudioHandler {
  AudioPlayer? _player;
  RadioControls? _radio;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _isWanted = false;
  SystemControls? _borrower;
  MediaItem? _radioItem;

  /// Whether the user wants to hear the radio, even if it cannot right now.
  set isWanted(bool value) {
    _isWanted = value;
    _broadcast();
  }

  /// Takes on the radio: [player] to follow, and [radio] to silence it.
  void attach(AudioPlayer player, RadioControls radio) {
    detach();
    _player = player;
    _radio = radio;
    _subscriptions
      ..add(player.playbackEventStream.listen((_) => _broadcast()))
      // Pausing and resuming do not always come with a playback event.
      ..add(player.playingStream.listen((_) => _broadcast()));
  }

  void detach() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _player = null;
    _radio = null;
  }

  /// Describes what the radio is about to play.
  void show(MediaItem item) {
    _radioItem = item;
    if (_borrower == null) mediaItem.add(item);
  }

  /// Silences the radio and gives its place to [borrower], until [giveBack].
  Future<void> borrow(SystemControls borrower) async {
    _borrower = borrower;
    // Nothing to play until it reports otherwise.
    playbackState.add(PlaybackState());
    await _radio?.suspend();
  }

  /// Shows the system that the borrower is playing [item], or has nothing to
  /// play if not [isActive]. If [item] has a duration, [position] is how far
  /// into it things are.
  void report(
    MediaItem item, {
    required bool isActive,
    required bool isPlaying,
    Duration position = Duration.zero,
  }) {
    if (_borrower == null) return;
    final shown = mediaItem.value;
    // Items are equal by their id alone, so the duration is compared too.
    if (shown?.id != item.id || shown?.duration != item.duration) {
      mediaItem.add(item);
    }
    playbackState.add(
      PlaybackState(
        controls: [
          if (isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const [0],
        processingState: isActive
            ? AudioProcessingState.ready
            : AudioProcessingState.idle,
        playing: isActive && isPlaying,
        updatePosition: position,
      ),
    );
  }

  /// Leaves the radio silent once it gets its place back.
  void keepRadioQuiet() => _radio?.stayQuiet();

  /// Returns the place to the radio.
  Future<void> giveBack() async {
    if (_borrower == null) return;
    _borrower = null;
    final item = _radioItem;
    if (item != null) mediaItem.add(item);
    _broadcast();
    await _radio?.resume();
  }

  void _broadcast() {
    final player = _player;
    if (player == null || _borrower != null) return;

    final event = player.playbackEvent;
    final playing =
        player.playing &&
        event.processingState != ProcessingState.idle &&
        event.processingState != ProcessingState.completed;

    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          if (player.playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const [0],
        // While the radio is wanted it is never idle, which would take down the
        // background service, and Android does not allow starting it again from
        // there once a failed stream comes back.
        processingState: event.errorCode != null
            ? AudioProcessingState.error
            : switch (event.processingState) {
                ProcessingState.idle when _isWanted =>
                  AudioProcessingState.loading,
                ProcessingState.idle => AudioProcessingState.idle,
                ProcessingState.loading => AudioProcessingState.loading,
                ProcessingState.buffering => AudioProcessingState.buffering,
                ProcessingState.ready => AudioProcessingState.ready,
                ProcessingState.completed => AudioProcessingState.completed,
              },
        playing: playing,
        updatePosition: event.updatePosition,
        bufferedPosition: event.bufferedPosition,
        errorCode: event.errorCode,
        errorMessage: event.errorMessage,
      ),
    );
  }

  @override
  Future<void> play() async {
    if (_borrower case final borrower?) return borrower.onSystemPlay();
    // Completes when playback ends, so it is not awaited.
    unawaited(_player?.play());
  }

  @override
  Future<void> pause() async {
    if (_borrower case final borrower?) return borrower.onSystemPause();
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    if (_borrower case final borrower?) return borrower.onSystemStop();
    _isWanted = false;
    await _player?.stop();
    await super.stop();
  }
}

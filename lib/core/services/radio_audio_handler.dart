import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// What can borrow the controls of the system from the radio for a while.
abstract interface class SystemControls {
  void onSystemPlay();
  void onSystemPause();
  void onSystemStop();
}

/// What the system sees of the radio: the notification, the lock screen and the
/// buttons of headphones. It tells them what the player is doing, and passes on
/// to it what is asked there.
class RadioAudioHandler extends BaseAudioHandler {
  AudioPlayer? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _isWanted = false;
  SystemControls? _borrower;
  MediaItem? _radioItem;

  /// Whether the user wants to hear the radio, even if it cannot right now.
  set isWanted(bool value) {
    _isWanted = value;
    _broadcast();
  }

  /// Follows [player], which is the one of the radio.
  void attach(AudioPlayer player) {
    detach();
    _player = player;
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
  }

  /// Describes what the radio is about to play.
  void show(MediaItem item) {
    _radioItem = item;
    if (_borrower == null) mediaItem.add(item);
  }

  /// Gives the controls to [borrower], which is playing [item], or has nothing
  /// to play if not [isActive].
  void lend(
    SystemControls borrower,
    MediaItem item, {
    required bool isActive,
    required bool isPlaying,
  }) {
    _borrower = borrower;
    if (mediaItem.value?.id != item.id) mediaItem.add(item);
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
      ),
    );
  }

  /// Takes the controls back for the radio.
  void giveBack() {
    if (_borrower == null) return;
    _borrower = null;
    final item = _radioItem;
    if (item != null) mediaItem.add(item);
    _broadcast();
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

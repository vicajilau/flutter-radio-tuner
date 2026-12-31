import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/illustration.dart';
import '../../../providers/playback_provider.dart';
import '../common/glowing_cricket.dart';
import '../common/landscape.dart';
import '../common/rising_mark.dart';
import '../splash/frogs.dart';
import '../splash/picture_rect.dart';

/// What the animals do, after what the radio is doing.
enum _Mood { playing, waiting, asleep }

/// The animals on the rocks of the header: frogs by day and crickets by night.
/// They sing while the radio plays and rest while it does not.
class HeaderAnimals extends ConsumerStatefulWidget {
  const HeaderAnimals({super.key});

  static const sleepingFrog = 'assets/frog_sleep.png';
  static const singingFrog = 'assets/frog_sing.png';
  static const sleepingCricket = 'assets/cricket_sleep.png';

  @override
  ConsumerState<HeaderAnimals> createState() => _HeaderAnimalsState();
}

class _HeaderAnimalsState extends ConsumerState<HeaderAnimals>
    with SingleTickerProviderStateMixin {
  /// Rocks of the illustration, as fractions of it, and whether the one on
  /// each looks left.
  static const _spots = [
    (Offset(0.23, 0.882), false),
    (Offset(0.78, 0.9), true),
  ];

  /// Times the "z" go up after falling asleep. Then they are gone and
  /// everything stays still, so that an app left open does not keep drawing.
  static const _snores = 3;

  /// What a turn of the clock lasts. Snoring takes several in one go.
  static const _turn = Duration(seconds: 6);

  /// Length of the song of a frog, as a fraction of a turn of the clock, the
  /// croaks in it and how much of each the throat stays full.
  static const _song = 0.36;
  static const _croaks = 3;
  static const _puffed = 0.65;

  late final AnimationController _clock = AnimationController(vsync: this);
  _Mood _mood = _Mood.asleep;

  // Nothing moves while nobody can see it.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _look(isAppShown: false),
    onShow: () => _look(isAppShown: true),
  );
  ScrollPosition? _scroll;
  double _headerHeight = 0;
  bool _isAppShown = true;
  bool _isScrolledAway = false;

  @override
  void initState() {
    super.initState();
    _lifecycle; // Starts listening.
    _mood = _moodOf(ref.read(playbackProvider));
    ref.listenManual(playbackProvider.select(_moodOf), (_, mood) {
      setState(() => _mood = mood);
      _animate();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _headerHeight = Landscape.headerHeight(context);
    _scroll?.removeListener(_onScroll);
    _scroll = Scrollable.maybeOf(context)?.position?..addListener(_onScroll);
    _animate();
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    _lifecycle.dispose();
    _clock.dispose();
    super.dispose();
  }

  static _Mood _moodOf(PlaybackState state) {
    if (state.isBuffering) return _Mood.waiting;
    return state.isPlaying ? _Mood.playing : _Mood.asleep;
  }

  /// The header is the first thing of the list, so it is out of sight once
  /// that much has been scrolled.
  void _onScroll() => _look(isScrolledAway: _scroll!.pixels >= _headerHeight);

  void _look({bool? isAppShown, bool? isScrolledAway}) {
    final wasSeen = _isAppShown && !_isScrolledAway;
    _isAppShown = isAppShown ?? _isAppShown;
    _isScrolledAway = isScrolledAway ?? _isScrolledAway;
    // Only on a change, not to start over with every step of the scroll.
    if ((_isAppShown && !_isScrolledAway) != wasSeen) _animate();
  }

  /// Turns gone by since the clock started.
  double get _turns =>
      _clock.value * _clock.duration!.inMicroseconds / _turn.inMicroseconds;

  void _animate() {
    _clock
      ..stop()
      ..duration = _mood == _Mood.asleep ? _turn * _snores : _turn
      ..value = 0;
    // Nothing moves on its own if the device asks for no animations.
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (!_isAppShown || _isScrolledAway) return;

    switch (_mood) {
      case _Mood.playing:
        unawaited(_clock.repeat());
      case _Mood.asleep:
        unawaited(_clock.forward());
      case _Mood.waiting:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNight = Theme.of(context).brightness == Brightness.dark;

    // Decoration: nothing here to read out.
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final picture = pictureRect(size, Landscape.headerAlignment);
          final width = math.min(picture.width * 0.107, 44.0);

          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) => Stack(
              children: [
                for (final (index, (spot, looksLeft)) in _spots.indexed)
                  ...(isNight ? _cricket : _frog)(
                    ground: picture.topLeft + spot * picture.width,
                    bottom: size.height,
                    width: width,
                    looksLeft: looksLeft,
                    phase: index * 0.5,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _frog({
    required Offset ground,
    required double bottom,
    required double width,
    required bool looksLeft,
    required double phase,
  }) {
    final isAsleep = _mood == _Mood.asleep;
    final isPlaying = _mood == _Mood.playing;
    // They take turns: one croaks a few times while the other listens.
    final song = (_clock.value - phase) % 1;
    final isSinging = isPlaying && song < _song;
    final croak = (song / _song * _croaks) % 1;
    final isCroaking = isSinging && croak < _puffed;
    // It swells with each croak, and otherwise just breathes.
    final swell = isCroaking ? math.sin(math.pi * croak / _puffed) * 0.05 : 0.0;
    final breath = _mood == _Mood.waiting
        ? 0.0
        : math.sin(2 * math.pi * (2 * _turns + phase)) * 0.02;
    final side = looksLeft ? -1 : 1;
    // The other drawings are wider than the one sitting. The throat grows to
    // the front, so the back of the frog stays where it was.
    final drawn =
        width *
        (isAsleep
            ? 1.19
            : isCroaking
            ? 224 / 208
            : 1);
    final forward = isCroaking ? side * (drawn - width) / 2 : 0.0;

    return [
      Positioned(
        left: ground.dx + forward - drawn / 2,
        bottom: bottom - ground.dy,
        width: drawn,
        child: Transform.scale(
          scaleX: 1 + swell / 2,
          scaleY: 1 + swell + breath,
          alignment: Alignment.bottomCenter,
          child: Transform.flip(
            flipX: looksLeft,
            child: Image.asset(
              isAsleep
                  ? HeaderAnimals.sleepingFrog
                  : isCroaking
                  ? HeaderAnimals.singingFrog
                  : Frogs.sitting,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
      if (isAsleep && _clock.isAnimating)
        ..._snoring(ground, width, side, phase),
      if (isSinging)
        _note(
          ground: ground,
          width: width,
          side: side,
          progress: song / _song,
          color: Illustration.amber,
          outline: Illustration.ink,
        ),
    ];
  }

  List<Widget> _cricket({
    required Offset ground,
    required double bottom,
    required double width,
    required bool looksLeft,
    required double phase,
  }) {
    final isAsleep = _mood == _Mood.asleep;
    final isPlaying = _mood == _Mood.playing;
    final isChirping = isPlaying && (8 * _clock.value + phase) % 1 < 0.5;
    final side = looksLeft ? -1 : 1;
    // Lying down, the drawing is wider.
    final drawn = isAsleep ? width * 290 / 274 : width;

    return [
      Positioned(
        left: ground.dx - drawn / 2,
        bottom: bottom - ground.dy,
        width: drawn,
        child: Transform.flip(
          flipX: looksLeft,
          child: GlowingCricket(
            asset: isAsleep
                ? HeaderAnimals.sleepingCricket
                : isChirping
                ? GlowingCricket.singing
                : GlowingCricket.resting,
            width: drawn,
            // Dim while it sleeps.
            light: switch (_mood) {
              _Mood.playing => isChirping ? 1 : 0.7,
              _Mood.waiting => 0.6,
              _Mood.asleep => 0.3,
            },
          ),
        ),
      ),
      if (isAsleep && _clock.isAnimating)
        ..._snoring(ground, width, side, phase),
      if (isPlaying)
        _note(
          ground: ground,
          width: width,
          side: side,
          progress: (3 * _clock.value + phase) % 1,
          color: GlowingCricket.color,
          outline: GlowingCricket.color,
        ),
    ];
  }

  /// Two "z" going up from the head of a sleeper that looks to [side].
  ///
  /// Each one rises twice in a turn. No new ones start near the end, so the
  /// last ones fade away on their way up instead of vanishing.
  List<Widget> _snoring(Offset ground, double width, int side, double phase) {
    double progress(int z) {
      final rises = 2 * _turns - 0.4 * z - phase / 5;
      return rises > 0 && rises < 2 * _snores - 1 ? rises % 1 : 0;
    }

    return [
      for (var z = 0; z < 2; z++)
        RisingMark(
          from: ground + Offset(side * 0.45 * width, -width * 0.6),
          progress: progress(z),
          rise: width * 0.6,
          drift: side * 0.3 * width,
          size: width * 0.3,
          child: Text(
            'z',
            style: TextStyle(
              fontSize: width * 0.32,
              height: 1,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              shadows: const [Shadow(color: Illustration.ink, blurRadius: 4)],
            ),
          ),
        ),
    ];
  }

  /// A note out of the mouth of a singer that looks to [side].
  Widget _note({
    required Offset ground,
    required double width,
    required int side,
    required double progress,
    required Color color,
    required Color outline,
  }) => RisingMark(
    from: ground + Offset(side * 0.35 * width, -width * 0.7),
    progress: progress,
    rise: width * 0.7,
    drift: side * 0.2 * width,
    size: width * 0.35,
    child: Icon(
      Icons.music_note_rounded,
      size: width * 0.35,
      color: color,
      shadows: [Shadow(color: outline, blurRadius: 4)],
    ),
  );
}

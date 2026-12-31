import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/illustration.dart';
import '../../../models/night_sound.dart';
import '../common/glowing_cricket.dart';
import '../common/rising_mark.dart';
import '../home/header_animals.dart';
import '../splash/frogs.dart';
import 'night_layout.dart';

/// The frog, the cricket, the owls and the campfire: asleep or out until their sound is
/// turned on. To be laid in a [Stack] over the scene, in [picture].
List<Widget> nightCreatures({
  required Rect picture,
  required double clock,
  required Set<NightSound> sounding,
}) {
  final isFrogSinging = sounding.contains(NightSound.frogs);
  final isCricketSinging = sounding.contains(NightSound.crickets);
  final isFireLit = sounding.contains(NightSound.campfire);
  final areOwlsHooting = sounding.contains(NightSound.owls);

  final scale = picture.width / NightLayout.size.width;

  Widget standing(Offset ground, double width, Widget child) => Positioned(
    left: picture.left + (ground.dx - width / 2) * scale,
    bottom: picture.bottom - (picture.top + ground.dy * scale),
    width: width * scale,
    child: IgnorePointer(child: ExcludeSemantics(child: child)),
  );

  Widget note(Offset ground, double side, double progress, Color color) =>
      RisingMark(
        from: picture.topLeft + (ground + Offset(side * 45, -90)) * scale,
        progress: progress,
        rise: 90 * scale,
        drift: side * 30 * scale,
        size: 40 * scale,
        child: Icon(
          Icons.music_note_rounded,
          size: 40 * scale,
          color: color,
          shadows: const [Shadow(color: Illustration.ink, blurRadius: 4)],
        ),
      );

  /// A slow swell from 0 to 1 and back, [times] in a turn of the clock.
  double wave(int times) => (1 - math.cos(2 * math.pi * times * clock)) / 2;

  // Every ten seconds the frog croaks three times, and the cricket chirps for
  // two out of every five.
  final song = (clock * 6) % 1;
  final isCroaking = isFrogSinging && song < 0.3 && (song / 0.1) % 1 < 0.65;
  final chirp = (clock * 12) % 1 / 0.4;
  final isChirping = isCricketSinging && chirp < 1;
  final flicker = wave(14);

  // The owls take turns too, every six seconds: first the big one.
  final call = (clock * 10) % 1;
  final isOwlHooting = areOwlsHooting && call < 0.35;
  final isOwletHooting = areOwlsHooting && call >= 0.55 && call < 0.8;

  Widget owl(String name, bool isHooting) => Transform.scale(
    // It breathes while it is awake.
    scaleY: 1 + (areOwlsHooting ? 0.025 * wave(15) : 0),
    alignment: Alignment.bottomCenter,
    child: Image.asset(
      'assets/${name}_${isHooting ? 'sing' : 'sleep'}.png',
      gaplessPlayback: true,
    ),
  );

  return [
    standing(NightLayout.owlSeat, 82, owl('owl', isOwlHooting)),
    standing(NightLayout.owletSeat, 58, owl('owlet', isOwletHooting)),
    if (isOwlHooting) note(NightLayout.owlSeat, -1, call / 0.35, Colors.white),
    if (isOwletHooting)
      note(NightLayout.owletSeat, 1, (call - 0.55) / 0.25, Colors.white),
    if (isFireLit)
      Positioned.fromRect(
        rect: NightLayout.place(
          Rect.fromCircle(
            center: NightLayout.fireBase - const Offset(0, 90),
            radius: 252 + 16 * flicker,
          ),
          picture,
        ),
        child: const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              backgroundBlendMode: BlendMode.plus,
              gradient: RadialGradient(
                colors: [Color(0x66FF9A2E), Color(0x00FF9A2E)],
              ),
            ),
          ),
        ),
      ),
    standing(
      NightLayout.fireBase,
      260,
      !isFireLit
          ? Image.asset('assets/fire_off.png', gaplessPlayback: true)
          // One shape of the flames melts into the other.
          : Stack(
              children: [
                Image.asset('assets/fire_1.png', gaplessPlayback: true),
                Opacity(
                  opacity: wave(40),
                  child: Image.asset(
                    'assets/fire_2.png',
                    gaplessPlayback: true,
                  ),
                ),
              ],
            ),
    ),
    standing(
      NightLayout.frogSeat,
      !isFrogSinging ? 140 : 118,
      Image.asset(
        !isFrogSinging
            ? HeaderAnimals.sleepingFrog
            : isCroaking
            ? HeaderAnimals.singingFrog
            : Frogs.sitting,
        gaplessPlayback: true,
      ),
    ),
    standing(
      NightLayout.cricketSeat,
      115,
      LayoutBuilder(
        builder: (context, constraints) => Transform.flip(
          flipX: true,
          child: GlowingCricket(
            asset: !isCricketSinging
                ? HeaderAnimals.sleepingCricket
                : isChirping
                ? GlowingCricket.singing
                : GlowingCricket.resting,
            width: constraints.maxWidth,
            light: !isCricketSinging
                ? 0.3
                : isChirping
                // Its light comes and goes instead of blinking.
                ? 0.6 + 0.4 * math.sin(math.pi * chirp)
                : 0.6,
          ),
        ),
      ),
    ),
    if (isFrogSinging)
      note(NightLayout.frogSeat, 1, (clock * 12) % 1, Illustration.amber),
    if (isCricketSinging)
      note(
        NightLayout.cricketSeat,
        -1,
        (clock * 12 + 0.5) % 1,
        GlowingCricket.color,
      ),
  ];
}

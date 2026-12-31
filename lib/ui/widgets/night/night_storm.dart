import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'night_layout.dart';

/// The cloud of the thunder. It comes in over the one of the scene while the
/// storm sounds, and every so often lights up from inside, slowly: a flash
/// would be no help to fall asleep. To be laid in a [Stack] over the scene.
class NightStormCloud extends StatelessWidget {
  const NightStormCloud({
    super.key,
    required this.clock,
    required this.picture,
    required this.isShown,
  });

  static const cloud = 'assets/storm_cloud.png';
  static const lit = 'assets/storm_cloud_lit.png';

  /// From 0 to 1, once a minute.
  final Animation<double> clock;
  final Rect picture;
  final bool isShown;

  /// How lit it is: three times in a turn of the clock, up in a second and a
  /// half and down in two and a half.
  static double _light(double clock) {
    final since = (clock * 3 - 0.1) % 1 * 20;
    if (since >= 4) return 0;
    return math.sin(
      math.pi / 2 * (since < 1.5 ? since / 1.5 : (4 - since) / 2.5),
    );
  }

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: NightLayout.place(NightLayout.stormCloud, picture),
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: isShown ? 1 : 0,
        duration: const Duration(seconds: 2),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(cloud, alignment: Alignment.topCenter),
            FadeTransition(
              opacity: clock.drive(Animatable<double>.fromCallback(_light)),
              child: Image.asset(lit, alignment: Alignment.topCenter),
            ),
          ],
        ),
      ),
    ),
  );
}

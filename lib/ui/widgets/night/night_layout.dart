import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Where things are on the night scene, in pixels of the picture.
abstract final class NightLayout {
  static const size = Size(756, 1344);

  static const moon = Rect.fromLTRB(420, 105, 590, 285);
  static const leftCloud = Rect.fromLTRB(0, 235, 265, 375);
  static const rightCloud = Rect.fromLTRB(430, 310, 690, 490);

  /// Where the storm cloud is drawn, well inside what narrow screens show.
  static const stormCloud = Rect.fromLTRB(430, 315, 690, 500);
  static const tree = Rect.fromLTRB(0, 440, 320, 920);
  static const stream = Rect.fromLTRB(235, 860, 560, 990);
  static const frog = Rect.fromLTRB(90, 900, 250, 1060);
  static const cricket = Rect.fromLTRB(525, 925, 685, 1070);
  static const owls = Rect.fromLTRB(110, 590, 265, 718);
  static const campfire = Rect.fromLTRB(245, 1000, 510, 1175);

  /// Where the frog and the cricket sit.
  static const frogSeat = Offset(170, 1005);
  static const cricketSeat = Offset(605, 1030);

  /// Where the two owls perch, on a branch of the tree.
  static const owlSeat = Offset(160, 712);
  static const owletSeat = Offset(226, 694);

  /// The bottom center of the fire.
  static const fireBase = Offset(378, 1170);

  /// The picture covering [screen], keeping its ground in view.
  static Rect pictureIn(Size screen) {
    final scale = math.max(
      screen.width / size.width,
      screen.height / size.height,
    );
    return Alignment.bottomCenter.inscribe(size * scale, Offset.zero & screen);
  }

  /// [spot] of the picture, on the screen.
  static Rect place(Rect spot, Rect picture) {
    final scale = picture.width / size.width;
    return Rect.fromLTRB(
      spot.left * scale,
      spot.top * scale,
      spot.right * scale,
      spot.bottom * scale,
    ).shift(picture.topLeft);
  }
}

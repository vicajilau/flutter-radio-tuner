import 'package:material_ui/material_ui.dart';

/// Where the illustration falls when it covers [size] framed with [alignment],
/// to draw things on it. It is square, and covers as BoxFit.cover does.
Rect pictureRect(Size size, Alignment alignment) =>
    alignment.inscribe(Size.square(size.longestSide), Offset.zero & size);

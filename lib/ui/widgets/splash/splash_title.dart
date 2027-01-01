import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/illustration.dart';

/// The app name as a cartoon sticker: rounded letters with a dark outline.
class SplashTitle extends StatelessWidget {
  const SplashTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 52,
      fontWeight: FontWeight.w700,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Text(
              text,
              style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 9
                  ..strokeJoin = StrokeJoin.round
                  ..color = Illustration.ink,
              ),
            ),
          ),
          Text(text, style: style.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

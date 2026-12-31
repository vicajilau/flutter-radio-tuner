import 'dart:math';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/browser_provider.dart';
import '../../core/extensions/context_l10n.dart';
import '../widgets/landscape.dart';
import 'home_screen.dart';

/// Animated entry point screen of the application.
/// Displays branding, resolves the active Radio Browser API server,
/// and pre-loads initial data before navigating to the home dashboard.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

/// Animation and initialization logic state for [SplashScreen].
///
/// The home screen is built underneath before leaving: building it takes long
/// enough to swallow an animation that runs at the same time.
class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _titleScale = Tween<double>(
    begin: 0.4,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _entrance, curve: Curves.elasticOut));
  late final Animation<double> _sceneScale = Tween<double>(
    begin: 1.08,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));

  bool _buildHome = false;
  bool _done = false;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _entrance.forward();
    _leave();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final suffix = isDark ? '_night' : '';
    // Holds the first frame until the illustration can be on it.
    final binding = WidgetsBinding.instance..deferFirstFrame();
    precacheImage(
      AssetImage('assets/splash$suffix.jpg'),
      context,
    ).whenComplete(binding.allowFirstFrame);
    precacheImage(AssetImage('assets/landscape$suffix.jpg'), context);
  }

  Future<void> _leave() async {
    // Give the splash screen animations time to run, and wait for RadioProvider initialization
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 2200)),
      _waitForInitialization(),
    ]);
    if (!mounted) return;

    setState(() => _buildHome = true);
    // Time for the home screen to be drawn and to load its pictures.
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    await _exit.forward();
    if (mounted) setState(() => _done = true);
  }

  Future<void> _waitForInitialization() async {
    if (ref.read(browserProvider).isInitialized) return;
    // Wait until initialized or times out
    int elapsed = 0;
    while (!ref.read(browserProvider).isInitialized && elapsed < 8000) {
      await Future.delayed(const Duration(milliseconds: 100));
      elapsed += 100;
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_buildHome) HomeScreen(showHeader: _done),
        if (!_done) _splash(context),
      ],
    );
  }

  Widget _splash(BuildContext context) {
    // By day in light theme, by night in dark.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? _nightSky : _sky;
    // The title leaves first, then the sky opens onto the home screen.
    final content = CurvedAnimation(
      parent: _exit,
      curve: const Interval(0, 0.3),
    );
    final sky = CurvedAnimation(
      parent: _exit,
      curve: const Interval(0.1, 0.7, curve: Curves.easeInOut),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: IgnorePointer(
        ignoring: _exit.isAnimating,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              FadeTransition(
                opacity: ReverseAnimation(sky),
                child: ColoredBox(color: background),
              ),
              LayoutBuilder(builder: _scene),
              FadeTransition(
                opacity: ReverseAnimation(content),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    child: Column(
                      children: [
                        const Spacer(),
                        ScaleTransition(
                          scale: _titleScale,
                          child: const _Title('Las Fuesas'),
                        ),
                        const Spacer(flex: 8),
                        const _LoadingPill(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The illustration. On a tall screen it sits at the bottom, a bit wider
  /// than the screen, and its sky carries on into the background above it.
  /// On the way out it shrinks into the header of the home screen.
  Widget _scene(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final side = max(width, min(width * 1.5, height * 0.72));
    final start = width >= height
        ? Rect.fromLTWH(0, 0, width, height)
        : Rect.fromLTWH((width - side) / 2, height - side, side, side);
    final end = Rect.fromLTWH(0, 0, width, Landscape.headerHeight(context));
    final suffix = Theme.of(context).brightness == Brightness.dark
        ? '_night'
        : '';

    return AnimatedBuilder(
      animation: _exit,
      builder: (context, _) {
        final t = Curves.easeInOutSine.transform(_exit.value);
        final alignment = Alignment.lerp(
          const Alignment(0, -0.2),
          Landscape.headerAlignment,
          t,
        )!;
        // The edges dissolve, so that the picture does not end in straight
        // lines. The upper one is gone by the time it reaches the top.
        final top = 0.15 * (1 - t);
        final bottom = 0.45 * min(1.0, t * 4);

        return Stack(
          children: [
            Positioned.fromRect(
              rect: Rect.lerp(start, end, t)!,
              child: ScaleTransition(
                scale: _sceneScale,
                alignment: Alignment.bottomCenter,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, top, 1 - bottom, 1],
                    colors: [
                      Colors.black.withValues(alpha: top == 0 ? 1 : 0),
                      Colors.black,
                      Colors.black,
                      Colors.black.withValues(alpha: bottom == 0 ? 1 : 0),
                    ],
                  ).createShader(bounds),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/splash$suffix.jpg',
                        fit: BoxFit.cover,
                        alignment: alignment,
                      ),
                      // The tower fades away, leaving the village alone.
                      if (t > 0)
                        Opacity(
                          opacity: t,
                          child: Landscape(alignment: alignment, fadeOut: true),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The colors of the sky at the top of each illustration. The native launch
/// screens use them too.
const _sky = Color(0xFF47ACE2);
const _nightSky = Color(0xFF0E1836);

const _ink = Color(0xFF17406B);

/// The app name as a cartoon sticker: rounded letters with a dark outline.
class _Title extends StatelessWidget {
  final String text;

  const _Title(this.text);

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.fredoka(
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
                  ..color = _ink,
              ),
            ),
          ),
          Text(text, style: style.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class _LoadingPill extends StatelessWidget {
  const _LoadingPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: _ink, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Color(0xFFF26522),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            context.l10n.resolvingNodes,
            style: GoogleFonts.fredoka(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }
}

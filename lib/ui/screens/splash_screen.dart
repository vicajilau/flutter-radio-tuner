import 'dart:math';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/browser_provider.dart';
import '../../core/extensions/context_l10n.dart';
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
class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _titleScale;
  late Animation<double> _sceneScale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _titleScale = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _sceneScale = Tween<double>(
      begin: 1.08,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
    _navigateToHome();
  }

  Future<void> _navigateToHome() async {
    // Give the splash screen animations time to run, and wait for RadioProvider initialization
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 2200)),
      _waitForInitialization(),
    ]);

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The illustration is always a sunny day, whatever the theme.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _sky,
        body: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(builder: _scene),
            SafeArea(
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
          ],
        ),
      ),
    );
  }

  /// The illustration. On a tall screen it sits at the bottom, a bit wider
  /// than the screen, and its sky carries on into the background above it.
  Widget _scene(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final image = ScaleTransition(
      scale: _sceneScale,
      alignment: Alignment.bottomCenter,
      child: Image.asset(
        'assets/splash.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.2),
      ),
    );
    if (width >= height) return image;

    final side = max(width, min(width * 1.5, height * 0.72));
    return Stack(
      children: [
        Positioned(
          left: (width - side) / 2,
          bottom: 0,
          width: side,
          height: side,
          child: image,
        ),
      ],
    );
  }
}

/// The color of the sky at the top of the illustration. The native launch
/// screens use it too.
const _sky = Color(0xFF47ACE2);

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

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/illustration.dart';
import '../../providers/browser_provider.dart';
import '../widgets/common/glowing_cricket.dart';
import '../widgets/home/header_animals.dart';
import '../widgets/splash/frogs.dart';
import '../widgets/splash/loading_pill.dart';
import '../widgets/splash/splash_scene.dart';
import '../widgets/splash/splash_title.dart';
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
/// The home screen is built underneath from the start. Building it blocks the
/// screen for a moment: with the first frame still held, the still launch screen
/// of the system covers it, while later it would freeze the spinner.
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
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final Animation<double> _titleScale = Tween<double>(
    begin: 0.4,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _entrance, curve: Curves.elasticOut));
  late final Animation<double> _sceneScale = Tween<double>(
    begin: 1.08,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));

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
    // Nothing moves on its own if the device asks for no animations.
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      unawaited(_clock.repeat());
    }
    if (_precached) return;
    _precached = true;

    // Holds the first frame until the illustration can be on it.
    final binding = WidgetsBinding.instance..deferFirstFrame();
    precacheImage(
      AssetImage(Illustration.splash(context)),
      context,
    ).whenComplete(binding.allowFirstFrame);
    precacheImage(AssetImage(Illustration.landscape(context)), context);
    for (final animal in const [
      Frogs.sitting,
      Frogs.jumping,
      GlowingCricket.resting,
      GlowingCricket.singing,
      HeaderAnimals.sleepingFrog,
      HeaderAnimals.singingFrog,
      HeaderAnimals.sleepingCricket,
    ]) {
      precacheImage(AssetImage(animal), context);
    }
  }

  Future<void> _leave() async {
    // Give the splash screen animations time to run, and wait for the first stations to load
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 2200)),
      _waitForInitialization(),
    ]);
    if (!mounted) return;

    // Time for the home screen to draw what just arrived and load its pictures.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    await _exit.forward();
    if (!mounted) return;
    _clock.stop();
    setState(() => _done = true);
  }

  /// Until the first stations are loaded, or too long has passed.
  Future<void> _waitForInitialization() async {
    if (ref.read(browserProvider).isInitialized) return;

    final ready = Completer<void>();
    final subscription = ref.listenManual(
      browserProvider.select((s) => s.isInitialized),
      (_, isInitialized) {
        if (isInitialized && !ready.isCompleted) ready.complete();
      },
    );
    await ready.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    subscription.close();
  }

  @override
  void dispose() {
    _entrance.dispose();
    _exit.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Screen readers only get what can be seen.
        ExcludeSemantics(
          excluding: !_done,
          child: HomeScreen(showHeader: _done),
        ),
        if (!_done) _splash(context),
      ],
    );
  }

  Widget _splash(BuildContext context) {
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
                child: ColoredBox(color: Illustration.sky(context)),
              ),
              SplashScene(exit: _exit, scale: _sceneScale, clock: _clock),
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
                          child: const SplashTitle('Las Fuesas'),
                        ),
                        const Spacer(flex: 8),
                        const LoadingPill(),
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
}

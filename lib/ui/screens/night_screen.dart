import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/night_provider.dart';
import '../extensions/context_l10n.dart';
import '../widgets/night/night_creatures.dart';
import '../widgets/night/night_layout.dart';
import '../widgets/night/night_mixer_sheet.dart';
import '../widgets/night/night_storm.dart';
import '../widgets/night/night_weather.dart';
import '../widgets/night/saved_mixes.dart';
import '../widgets/player/sleep_timer_sheet.dart';

/// Opens the night screen, with the radio silent for as long as it is open.
Future<void> openNightScreen(BuildContext context, WidgetRef ref) async {
  final night = ref.read(nightProvider.notifier);
  await night.enter(title: context.l10n.nightSounds);
  if (!context.mounted) return night.leave();

  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      // Dark whatever the theme of the device: it is night here.
      pageBuilder: (_, _, _) =>
          Theme(data: AppTheme.darkTheme, child: const NightScreen()),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
  await night.leave();
}

/// A night landscape that is itself the control: touching a part of it turns
/// its sound on or off, and the moon sets when everything stops.
class NightScreen extends ConsumerStatefulWidget {
  const NightScreen({super.key});

  @override
  ConsumerState<NightScreen> createState() => _NightScreenState();
}

class _NightScreenState extends ConsumerState<NightScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    // Long, so that everything on it can move slowly and still repeat.
    duration: const Duration(minutes: 1),
  );

  // Nothing moves while nobody can see it.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () {
      _isAppShown = false;
      _animate();
    },
    onShow: () {
      _isAppShown = true;
      _animate();
    },
  );
  bool _isAppShown = true;

  @override
  void initState() {
    super.initState();
    // The picture is upright, and would not fit across.
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    _lifecycle; // Starts listening.
    ref.listenManual(
      nightProvider.select((night) => night.isSounding),
      (_, _) => _animate(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate();
  }

  @override
  void dispose() {
    // Back to whatever the device allows.
    unawaited(SystemChrome.setPreferredOrientations([]));
    _lifecycle.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _animate() {
    final moves =
        _isAppShown &&
        ref.read(nightProvider).isSounding &&
        !MediaQuery.disableAnimationsOf(context);
    if (!moves) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      unawaited(_clock.repeat());
    }
  }

  void _chooseTimer() => unawaited(
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SleepTimerSheet(
        onSelected: ref.read(nightProvider.notifier).setTimer,
      ),
    ),
  );

  void _openMixer() {
    if (ref.read(nightProvider).sounds.isEmpty) return;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        // The scene stays in view while the levels are set.
        barrierColor: Colors.black26,
        builder: (context) => const NightMixerSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final night = ref.watch(nightProvider);
    final l10n = context.l10n;

    bool isOn(NightSound sound) => night.sounds.contains(sound);
    bool sounds(NightSound sound) => night.isSounding && isOn(sound);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF080E20),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final picture = NightLayout.pictureIn(constraints.biggest);

            Widget spot(
              Rect area,
              String label,
              VoidCallback onTap, {
              bool? isSelected,
              VoidCallback? onLongPress,
            }) => Positioned.fromRect(
              rect: NightLayout.place(area, picture),
              child: Semantics(
                button: true,
                toggled: isSelected,
                label: label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: onLongPress,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    onTap();
                  },
                ),
              ),
            );

            Widget sound(Rect area, NightSound sound, String label) => spot(
              area,
              label,
              () => ref.read(nightProvider.notifier).toggle(sound),
              isSelected: isOn(sound),
              onLongPress: _openMixer,
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fromRect(
                  rect: picture,
                  child: Image.asset('assets/night_scene.jpg'),
                ),
                AnimatedBuilder(
                  animation: _clock,
                  builder: (context, _) => Stack(
                    fit: StackFit.expand,
                    children: nightCreatures(
                      picture: picture,
                      clock: _clock.value,
                      isFrogSinging: sounds(NightSound.frogs),
                      isCricketSinging: sounds(NightSound.crickets),
                      isFireLit: sounds(NightSound.campfire),
                      areOwlsHooting: sounds(NightSound.owls),
                    ),
                  ),
                ),
                NightStormCloud(
                  clock: _clock,
                  picture: picture,
                  isShown: sounds(NightSound.thunder),
                ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: NightWeatherPainter(
                      clock: _clock,
                      sounds: night.isSounding ? night.sounds : const {},
                    ),
                  ),
                ),
                sound(NightLayout.tree, NightSound.wind, l10n.soundWind),
                // Over the tree, so that touching them is not touching it.
                sound(NightLayout.owls, NightSound.owls, l10n.soundOwls),
                sound(NightLayout.leftCloud, NightSound.rain, l10n.soundRain),
                sound(
                  NightLayout.rightCloud,
                  NightSound.thunder,
                  l10n.soundThunder,
                ),
                sound(NightLayout.stream, NightSound.stream, l10n.soundStream),
                sound(NightLayout.frog, NightSound.frogs, l10n.soundFrogs),
                sound(
                  NightLayout.cricket,
                  NightSound.crickets,
                  l10n.soundCrickets,
                ),
                sound(
                  NightLayout.campfire,
                  NightSound.campfire,
                  l10n.soundCampfire,
                ),
                spot(NightLayout.moon, l10n.sleepTimer, _chooseTimer),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const BackButton(color: Colors.white),
                            const Spacer(),
                            if (night.sounds.isNotEmpty)
                              IconButton(
                                onPressed: _openMixer,
                                tooltip: l10n.soundLevels,
                                color: Colors.white,
                                icon: const Icon(Icons.tune_rounded),
                              ),
                            if (night.secondsLeft > 0)
                              TextButton.icon(
                                onPressed: _chooseTimer,
                                icon: const Icon(Icons.bedtime_rounded),
                                label: Text(_clockText(night.secondsLeft)),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        if (night.sounds.isEmpty)
                          IgnorePointer(
                            child: Text(
                              l10n.nightHint,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                shadows: [
                                  Shadow(color: Colors.black, blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        const SavedMixes(),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _clockText(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

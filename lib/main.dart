import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/di/di_providers.dart';
import 'core/services/audio_initializer.dart';
import 'core/services/hive_service.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'ui/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveService().initialize();
  final audioCoordinator = await AudioInitializer.initialize();
  runApp(
    ProviderScope(
      overrides: [audioCoordinatorProvider.overrideWithValue(audioCoordinator)],
      child: const RadioApp(),
    ),
  );
}

/// The app: its themes, its languages and the first screen.
class RadioApp extends StatelessWidget {
  const RadioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Las Fuesas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SplashScreen(),
    );
  }
}

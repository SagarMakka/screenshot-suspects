import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/game_controller.dart';
import 'router.dart';
import 'theme.dart';

class ScreenshotSuspectsApp extends ConsumerWidget {
  const ScreenshotSuspectsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(gameControllerProvider).settings;
    return MaterialApp.router(
      title: 'Screenshot Suspects',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(highContrast: settings.highContrast),
      routerConfig: createRouter(),
    );
  }
}

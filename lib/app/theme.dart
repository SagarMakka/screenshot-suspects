import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const ink = Color(0xFF07080D);
  static const panel = Color(0xFF10131D);
  static const panelSoft = Color(0xFF171B27);
  static const glass = Color(0xB21D2233);
  static const purple = Color(0xFF8B5CF6);
  static const lime = Color(0xFFB8F34A);
  static const coral = Color(0xFFFF5C7A);
  static const cyan = Color(0xFF35D0FF);
  static const text = Color(0xFFF7F7FB);
  static const muted = Color(0xFF9CA3B7);
  static const outline = Color(0xFF2B3145);
  static const warning = Color(0xFFFFB703);
}

ThemeData buildAppTheme({bool highContrast = false}) {
  final scheme = ColorScheme.fromSeed(
    brightness: Brightness.dark,
    seedColor: AppColors.purple,
    surface: highContrast ? Colors.black : AppColors.ink,
    primary: AppColors.purple,
    secondary: AppColors.lime,
    tertiary: AppColors.coral,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.ink,
    fontFamily: 'Roboto',
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
          fontFamily: 'Roboto',
        )
        .copyWith(
          displaySmall: base.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            height: 1.35,
            letterSpacing: 0,
          ),
        ),
    cardTheme: const CardThemeData(
      color: AppColors.panel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        side: BorderSide(color: AppColors.outline),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.panel,
      modalBackgroundColor: AppColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? AppColors.lime : Colors.white,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.lime.withValues(alpha: 0.35)
            : AppColors.outline,
      ),
    ),
  );
}

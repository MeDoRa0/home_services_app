import 'package:material_ui/material_ui.dart';

enum AppBrand {
  customer(Color(0xFF0F766E)),
  provider(Color(0xFF1E3A5F));

  const AppBrand(this.primaryColor);

  final Color primaryColor;
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

const _accentColor = Color(0xFFF59E0B);
const _darkText = Color(0xFF1F2937);

ThemeData buildAppTheme(AppBrand brand) {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: brand.primaryColor,
    primary: brand.primaryColor,
    onPrimary: Colors.white,
    secondary: _accentColor,
    onSecondary: _darkText,
    surface: Colors.white,
    onSurface: _darkText,
    onSurfaceVariant: const Color(0xFF4B5563),
    outline: const Color(0xFF9CA3AF),
    outlineVariant: const Color(0xFFE5E7EB),
  );
  const scaffoldColor = Color(0xFFFAFAF7);
  const buttonSize = Size(64, 48);
  final controlRadius = BorderRadius.circular(12);
  final buttonShape = RoundedRectangleBorder(borderRadius: controlRadius);

  return ThemeData(
    colorScheme: colorScheme,
    fontFamily: 'Cairo',
    package: 'shared',
    scaffoldBackgroundColor: scaffoldColor,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: const AppBarThemeData(
      backgroundColor: scaffoldColor,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: controlRadius),
      enabledBorder: OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: colorScheme.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: buttonSize, shape: buttonShape),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Centralized Material 3 light and dark theme definitions.
class AppTheme {
  AppTheme._();

  // Backward-compatible color aliases backed by AppConstants
  static const Color primary = AppConstants.primary;
  static const Color primaryLight = AppConstants.primaryLight;
  static const Color secondary = AppConstants.secondary;
  static const Color background = AppConstants.background;
  static const Color surface = AppConstants.surface;
  static const Color textPrimary = AppConstants.textPrimary;
  static const Color textSecondary = AppConstants.textSecondary;
  static const Color border = AppConstants.border;

  static const Color darkPrimary = AppConstants.darkPrimary;
  static const Color darkBackground = AppConstants.darkBackground;
  static const Color darkSurface = AppConstants.darkSurface;
  static const Color darkBorder = AppConstants.darkBorder;
  static const Color darkTextPrimary = AppConstants.darkTextPrimary;
  static const Color darkTextSecondary = AppConstants.darkTextSecondary;

  static final ThemeData lightTheme = _buildTheme(isDark: false);
  static final ThemeData darkTheme = _buildTheme(isDark: true);

  /// Builds a consistent Material 3 theme parameterized by brightness.
  static ThemeData _buildTheme({required bool isDark}) {
    final activePrimary = isDark ? darkPrimary : primary;
    final bgColor = isDark ? darkBackground : background;
    final cardColor = isDark ? darkSurface : surface;
    final borderColor = isDark ? darkBorder : border;
    final fgPrimary = isDark ? darkTextPrimary : textPrimary;
    final fgSecondary = isDark ? darkTextSecondary : textSecondary;

    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: darkPrimary,
            secondary: primaryLight,
            surface: darkSurface,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: darkTextPrimary,
            error: Colors.redAccent,
          )
        : ColorScheme.light(
            primary: primary,
            secondary: primaryLight,
            surface: surface,
            onPrimary: Colors.white,
            onSecondary: textPrimary,
            onSurface: textPrimary,
            error: Colors.redAccent,
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bgColor,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: fgPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: isDark ? 2 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          side: BorderSide(color: borderColor, width: 0.5),
        ),
      ),
      dialogTheme: isDark
          ? const DialogThemeData(
              backgroundColor: darkSurface,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppConstants.radiusLarge),
                ),
                side: BorderSide(color: darkBorder, width: 0.5),
              ),
            )
          : null,
      inputDecorationTheme: _buildInputDecorationTheme(
        fillColor: cardColor,
        borderColor: borderColor,
        focusColor: activePrimary,
        hintColor: isDark ? darkTextSecondary : null,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: activePrimary,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: cardColor,
        selectedItemColor: activePrimary,
        unselectedItemColor: fgSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      navigationBarTheme: _buildNavigationBarTheme(
        isDark: isDark,
        selectedColor: activePrimary,
        unselectedColor: fgSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? primary.withValues(alpha: 0.22)
            : primaryLight.withValues(alpha: 0.3),
        selectedColor: primary,
        labelStyle: TextStyle(color: fgPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 0.5),
      iconTheme: IconThemeData(color: fgSecondary, size: 24),
      sliderTheme: SliderThemeData(
        activeTrackColor: activePrimary,
        inactiveTrackColor: borderColor,
        thumbColor: activePrimary,
        overlayColor: activePrimary.withValues(alpha: 0.2),
      ),
    );
  }

  static InputDecorationTheme _buildInputDecorationTheme({
    required Color fillColor,
    required Color borderColor,
    required Color focusColor,
    Color? hintColor,
  }) {
    OutlineInputBorder roundedBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      hintStyle: hintColor != null ? TextStyle(color: hintColor) : null,
      labelStyle: hintColor != null ? TextStyle(color: hintColor) : null,
      border: roundedBorder(borderColor),
      enabledBorder: roundedBorder(borderColor),
      focusedBorder: roundedBorder(focusColor, width: 2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  static NavigationBarThemeData _buildNavigationBarTheme({
    required bool isDark,
    required Color selectedColor,
    required Color unselectedColor,
  }) {
    return NavigationBarThemeData(
      backgroundColor: isDark ? const Color(0xFF142019) : surface,
      indicatorColor: (isDark ? primary : primaryLight).withValues(alpha: 0.4),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? selectedColor
              : unselectedColor,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.bold
              : FontWeight.normal,
          color: states.contains(WidgetState.selected)
              ? selectedColor
              : unselectedColor,
        ),
      ),
    );
  }
}

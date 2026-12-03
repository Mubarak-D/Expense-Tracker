import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EtmlColors {
  static const background = Color(0xFFF2F3ED);
  static const backgroundAlt = Color(0xFFFFFFFF);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFE6E9DF);
  static const fill = Color(0xFFF1F3EC);
  static const text = Color(0xFF111A14);
  static const muted = Color(0xFF4E5A52);
  static const blue = Color(0xFF2456C8);
  static const violet = Color(0xFF5B45C9);
  static const accent = Color(0xFF0B6B4B);
  static const warning = Color(0xFF8F4700);
  static const danger = Color(0xFFB3203F);
  static const onAccent = Color(0xFFFFFFFF);
  static const outline = Color(0xFFDDE1D6);

  /// Deep green block behind headline figures, with lime highlights.
  static const hero = Color(0xFF10291F);
  static const lime = Color(0xFFC9F26B);
  static const onHeroMuted = Color(0xFFB5C9BD);
  static const onHeroWarning = Color(0xFFFFC58A);
}

class EtmlTheme {
  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(bodyColor: EtmlColors.text, displayColor: EtmlColors.text);

    return base.copyWith(
      scaffoldBackgroundColor: EtmlColors.background,
      colorScheme: const ColorScheme.light(
        primary: EtmlColors.accent,
        onPrimary: EtmlColors.onAccent,
        secondary: EtmlColors.accent,
        onSecondary: EtmlColors.onAccent,
        secondaryContainer: EtmlColors.lime,
        onSecondaryContainer: EtmlColors.text,
        surface: EtmlColors.surface,
        onSurface: EtmlColors.text,
        onSurfaceVariant: EtmlColors.muted,
        outline: EtmlColors.outline,
        error: EtmlColors.danger,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: EtmlColors.accent,
        selectionColor: EtmlColors.accent.withValues(alpha: 0.3),
        selectionHandleColor: EtmlColors.accent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: EtmlColors.backgroundAlt,
        indicatorColor: EtmlColors.lime,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? EtmlColors.text
                : EtmlColors.muted,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: EtmlColors.surface,
        selectedColor: EtmlColors.lime,
        side: const BorderSide(color: EtmlColors.outline),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge?.copyWith(color: EtmlColors.text),
      ),
      textTheme: textTheme.copyWith(
        displaySmall: textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
          height: 1,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          color: EtmlColors.muted,
          height: 1.45,
        ),
        labelLarge: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: EtmlColors.text,
          letterSpacing: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EtmlColors.fill,
        labelStyle: const TextStyle(color: EtmlColors.muted),
        hintStyle: TextStyle(color: EtmlColors.muted.withValues(alpha: 0.7)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: _fieldBorder(EtmlColors.outline),
        enabledBorder: _fieldBorder(EtmlColors.outline),
        focusedBorder: _fieldBorder(EtmlColors.accent),
        errorBorder: _fieldBorder(EtmlColors.danger),
        focusedErrorBorder: _fieldBorder(EtmlColors.danger),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: EtmlColors.hero,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: EtmlColors.accent,
        linearTrackColor: EtmlColors.surfaceLight,
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
  }
}

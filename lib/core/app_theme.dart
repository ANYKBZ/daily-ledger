import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

enum Accent { blue, teal, graphite }

enum AppFont { system, serif }

abstract final class AppTheme {
  static ThemeData build(Brightness brightness, Accent accent, AppFont font) {
    final dark = brightness == Brightness.dark;
    final foreground = dark ? Colors.white : Colors.black;
    final background = dark ? Colors.black : Colors.white;
    final panel = dark ? const Color(0xff1c1c1e) : Colors.white;
    final grouped = Color(dark ? 0xff121214 : 0xfff2f2f7);
    final soft = Color(dark ? 0xff2c2c2e : 0xfff0f0f4);
    final divider = Color(dark ? 0xff38383a : 0xffe0e0e5);
    final primary = switch (accent) {
      Accent.blue => Color(dark ? 0xff0a84ff : 0xff007aff),
      Accent.teal => Color(dark ? 0xff36bfac : 0xff00786c),
      Accent.graphite => Color(dark ? 0xffc6c6ce : 0xff323238),
    };
    final onPrimary = dark && accent != Accent.blue
        ? Colors.black
        : Colors.white;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: onPrimary,
          secondary: primary,
          onSecondary: onPrimary,
          surface: background,
          onSurface: foreground,
          surfaceContainerLow: panel,
          surfaceContainerLowest: background,
          surfaceContainer: grouped,
          surfaceContainerHigh: soft,
          surfaceContainerHighest: soft,
          surfaceTint: Colors.transparent,
          outlineVariant: divider,
          onSurfaceVariant: Color(dark ? 0xffb3b3ba : 0xff626269),
          primaryContainer: Color.alphaBlend(
            primary.withValues(alpha: 0.12),
            background,
          ),
          onPrimaryContainer: primary,
          secondaryContainer: primary,
          onSecondaryContainer: onPrimary,
          error: Color(dark ? 0xffff6961 : 0xffc02d28),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: font == AppFont.system ? null : 'Georgia',
      fontFamilyFallback: font == AppFont.system
          ? null
          : const ['Songti SC', 'serif'],
      dividerColor: divider,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: panel,
        margin: EdgeInsets.zero,
        shadowColor: Colors.black.withValues(alpha: .15),
        elevation: dark ? 0 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: divider, width: 0.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

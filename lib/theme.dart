import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 「看唱改」的视觉语言：工具型台面。
///
/// 一套颜色、一套圆角、一套间距，所有页面共用。浅色与深色各一份。
abstract final class StudioColors {
  // 浅色
  static const ink = Color(0xFF1C1B1A);
  static const inkSoft = Color(0xFF6B6660);
  static const paper = Color(0xFFF6F5F1);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFE6E2DA);
  static const accent = Color(0xFF0F8B8D);
  static const accentDeep = Color(0xFF0B6364);
  static const accentWash = Color(0xFFE2F1F0);
  static const coral = Color(0xFFF25C4A);
  static const danger = Color(0xFFB3261E);
  static const dangerWash = Color(0xFFFBEDEB);
  static const sun = Color(0xFFF2A541);

  // 深色
  static const inkDark = Color(0xFFECEAE6);
  static const inkSoftDark = Color(0xFFA3A09A);
  static const paperDark = Color(0xFF141516);
  static const cardDark = Color(0xFF1F2022);
  static const lineDark = Color(0xFF2E3033);
  static const accentDark = Color(0xFF3FB3B4);
  static const accentWashDark = Color(0xFF16393A);
  static const dangerDark = Color(0xFFF2B8B5);
  static const dangerWashDark = Color(0xFF3A1F1D);
}

/// 一组随主题变化的颜色，页面里通过 `context.colors` 取。
class StudioPalette {
  const StudioPalette({
    required this.ink,
    required this.inkSoft,
    required this.paper,
    required this.card,
    required this.line,
    required this.accent,
    required this.accentWash,
    required this.coral,
    required this.danger,
    required this.dangerWash,
    required this.sun,
  });

  final Color ink;
  final Color inkSoft;
  final Color paper;
  final Color card;
  final Color line;
  final Color accent;
  final Color accentWash;
  final Color coral;
  final Color danger;
  final Color dangerWash;
  final Color sun;

  static const light = StudioPalette(
    ink: StudioColors.ink,
    inkSoft: StudioColors.inkSoft,
    paper: StudioColors.paper,
    card: StudioColors.card,
    line: StudioColors.line,
    accent: StudioColors.accent,
    accentWash: StudioColors.accentWash,
    coral: StudioColors.coral,
    danger: StudioColors.danger,
    dangerWash: StudioColors.dangerWash,
    sun: StudioColors.sun,
  );

  static const dark = StudioPalette(
    ink: StudioColors.inkDark,
    inkSoft: StudioColors.inkSoftDark,
    paper: StudioColors.paperDark,
    card: StudioColors.cardDark,
    line: StudioColors.lineDark,
    accent: StudioColors.accentDark,
    accentWash: StudioColors.accentWashDark,
    coral: StudioColors.coral,
    danger: StudioColors.dangerDark,
    dangerWash: StudioColors.dangerWashDark,
    sun: StudioColors.sun,
  );

  static StudioPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// 字号层级。全部不写死，让系统的文字缩放设置能生效（TextScaleFactor）。
abstract final class StudioText {
  static const display = TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.15);
  static const title = TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.25);
  static const headline = TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3);
  static const body = TextStyle(fontSize: 16, height: 1.55);
  static const callout = TextStyle(fontSize: 15, height: 1.5);
  static const caption = TextStyle(fontSize: 13, height: 1.4);
}

ThemeData buildStudioTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final p = dark ? StudioPalette.dark : StudioPalette.light;
  final base = ThemeData(useMaterial3: true, brightness: brightness);
  final scheme = ColorScheme.fromSeed(
    seedColor: StudioColors.accent,
    brightness: brightness,
    surface: p.paper,
  ).copyWith(
    primary: p.accent,
    onPrimary: dark ? const Color(0xFF0B1C1C) : Colors.white,
    error: p.danger,
    outline: p.line,
  );

  final textTheme = base.textTheme
      .apply(bodyColor: p.ink, displayColor: p.ink)
      .copyWith(
        displaySmall: StudioText.display.copyWith(color: p.ink),
        titleLarge: StudioText.title.copyWith(color: p.ink),
        titleMedium: StudioText.headline.copyWith(color: p.ink),
        bodyLarge: StudioText.body.copyWith(color: p.ink),
        bodyMedium: StudioText.callout.copyWith(color: p.ink),
        bodySmall: StudioText.caption.copyWith(color: p.inkSoft),
      );

  return base.copyWith(
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: p.paper,
    appBarTheme: AppBarTheme(
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      foregroundColor: p.ink,
      systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.accentWash,
      height: 64,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12, color: p.inkSoft),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size.fromHeight(52),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        side: BorderSide(color: p.line),
        minimumSize: const Size.fromHeight(52),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.accent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.accent, width: 1.6),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.line, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFECEAE6) : p.ink,
      contentTextStyle: TextStyle(color: dark ? p.paper : Colors.white),
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: p.accent,
      scaffoldBackgroundColor: p.paper,
      textTheme: CupertinoTextThemeData(
        primaryColor: p.ink,
        textStyle: StudioText.body.copyWith(color: p.ink),
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NoorColors {
  static const cyan = Color(0xFF00E5FF);
  static const slate950 = Color(0xFF080D12);
  static const slate900 = Color(0xFF0B1117);
  static const slate800 = Color(0xFF121B24);
  static const slate700 = Color(0xFF1C2835);
  static const walnut = Color(0xFF2A1E17);
  static const sand = Color(0xFFF6F1E8);
  static const muted = Color(0xFF8FA3B3);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? NoorColors.slate900 : NoorColors.sand;
  final surface = dark ? NoorColors.slate800 : Colors.white;
  final onSurface = dark ? Colors.white : NoorColors.slate950;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: NoorColors.cyan,
      onPrimary: NoorColors.slate950,
      secondary: dark ? const Color(0xFFB08D6B) : NoorColors.walnut,
      onSecondary: Colors.white,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: dark ? NoorColors.slate700 : const Color(0xFFEDE5D8),
      error: dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      onError: dark ? NoorColors.slate950 : Colors.white,
      outline: dark ? NoorColors.slate700 : const Color(0xFFD5CDBF),
    ),
    scaffoldBackgroundColor: background,
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: dark ? NoorColors.slate700 : const Color(0xFFE2D9CB)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: NoorColors.cyan.withValues(alpha: 0.18),
      labelTextStyle: WidgetStateProperty.all(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: onSurface),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? NoorColors.cyan : NoorColors.muted,
          )),
    ),
    iconTheme: IconThemeData(color: onSurface),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: onSurface,
      elevation: 0,
      centerTitle: false,
      systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: onSurface),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? NoorColors.slate800 : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: NoorColors.cyan,
        foregroundColor: NoorColors.slate950,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: dark ? NoorColors.cyan : NoorColors.walnut),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: NoorColors.cyan,
      thumbColor: NoorColors.cyan,
      inactiveTrackColor: dark ? NoorColors.slate700 : const Color(0xFFD5CDBF),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: dark ? NoorColors.slate800 : Colors.white,
      selectedColor: NoorColors.cyan.withValues(alpha: 0.2),
      side: BorderSide(color: dark ? NoorColors.slate700 : const Color(0xFFD5CDBF)),
      labelStyle: TextStyle(color: onSurface),
    ),
    dividerTheme: DividerThemeData(color: dark ? NoorColors.slate700 : const Color(0xFFE2D9CB)),
  );
}

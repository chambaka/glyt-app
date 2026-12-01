import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Official GoLyt brand: navy + cyan from the wordmark.
class GoLyt {
  static const navy = Color(0xFF002050);
  static const navySoft = Color(0xFF0A3366);
  static const cyan = Color(0xFF00A8E8);
  static const cyanDeep = Color(0xFF0090C8);
  static const cyanSoft = Color(0xFFE6F7FD);
  static const mist = Color(0xFFF5FAFC);
  static const white = Color(0xFFFFFFFF);
  static const background = Color(0xFFF5FAFC);
  static const text = Color(0xFF243A52);
  static const muted = Color(0xFF5A7188);
  static const success = Color(0xFF1F7A4D);
  static const warning = Color(0xFFB86A12);
  static const error = Color(0xFFB42318);
  static const border = Color(0xFFD5E8F2);

  /// Legacy aliases used across screens.
  static const blue = cyan;
  static const lightBlue = muted;

  static const double buttonRadius = 10;

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.18),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: cyan.withValues(alpha: 0.22),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get buttonShadowPressed => [
        BoxShadow(
          color: navy.withValues(alpha: 0.14),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static ThemeData theme() {
    final textTheme = GoogleFonts.manropeTextTheme().apply(
      bodyColor: text,
      displayColor: navy,
    );

    final labelStyle = GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontSize: 15,
      letterSpacing: 0.15,
      height: 1.1,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: navy,
        onPrimary: white,
        secondary: cyan,
        onSecondary: white,
        surface: white,
        error: error,
        onError: white,
      ),
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: white,
        foregroundColor: navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.manrope(
          color: navy,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
        iconTheme: const IconThemeData(color: navy, size: 22),
        actionsIconTheme: const IconThemeData(color: navy, size: 22),
      ),
      cardTheme: CardThemeData(
        color: white.withValues(alpha: 0.92),
        elevation: 0,
        shadowColor: navy.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white,
        labelStyle: GoogleFonts.manrope(color: navy, fontWeight: FontWeight.w700, fontSize: 13),
        floatingLabelStyle: GoogleFonts.manrope(color: cyanDeep, fontWeight: FontWeight.w700),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: cyan, width: 1.6)),
      ),

      // Primary CTA — solid cyan, soft lift, no harsh outline.
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return muted.withValues(alpha: 0.35);
            if (states.contains(WidgetState.pressed)) return cyanDeep;
            if (states.contains(WidgetState.hovered)) return const Color(0xFF12B4F0);
            return cyan;
          }),
          foregroundColor: WidgetStateProperty.all(white),
          // Finite width: Size.fromHeight uses w=Infinity and breaks buttons in Rows.
          minimumSize: const WidgetStatePropertyAll(Size(72, 54)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return 0;
            if (states.contains(WidgetState.pressed)) return 1;
            return 6;
          }),
          shadowColor: WidgetStateProperty.all(navy.withValues(alpha: 0.38)),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          overlayColor: WidgetStateProperty.all(navy.withValues(alpha: 0.08)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)),
          ),
          textStyle: WidgetStateProperty.all(labelStyle),
        ),
      ),

      // Secondary — white plate, navy edge, lifted so it reads as a control.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return muted;
            return navy;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) return cyanSoft;
            return white;
          }),
          minimumSize: const WidgetStatePropertyAll(Size(72, 54)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return 0;
            if (states.contains(WidgetState.pressed)) return 1;
            return 4;
          }),
          shadowColor: WidgetStateProperty.all(navy.withValues(alpha: 0.22)),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: border, width: 1.5);
            }
            if (states.contains(WidgetState.pressed) || states.contains(WidgetState.focused)) {
              return const BorderSide(color: cyanDeep, width: 2);
            }
            return const BorderSide(color: navy, width: 1.7);
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)),
          ),
          textStyle: WidgetStateProperty.all(labelStyle),
        ),
      ),

      // Quiet actions — text only, no fake chrome.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cyanDeep,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return muted.withValues(alpha: 0.35);
            if (states.contains(WidgetState.pressed)) return navySoft;
            return navy;
          }),
          foregroundColor: const WidgetStatePropertyAll(white),
          minimumSize: const WidgetStatePropertyAll(Size(72, 54)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return 0;
            if (states.contains(WidgetState.pressed)) return 1;
            return 6;
          }),
          shadowColor: WidgetStateProperty.all(navy.withValues(alpha: 0.4)),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)),
          ),
          textStyle: WidgetStateProperty.all(labelStyle),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cyan,
        foregroundColor: white,
        elevation: 8,
        focusElevation: 10,
        hoverElevation: 10,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
        extendedTextStyle: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 0.2),
      ),

      // Keep icon buttons clean (AppBar / eye / password) — no boxed chrome.
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: navy,
          backgroundColor: Colors.transparent,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: navy,
        contentTextStyle: GoogleFonts.manrope(color: white, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: white,
        indicatorColor: cyanSoft,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: navy.withValues(alpha: 0.12),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? navy : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? cyanDeep : muted, size: 22);
        }),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: cyan),
    );
  }
}

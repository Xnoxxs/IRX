import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Monospace style used for exact technical references and table headings.
TextStyle irxMono({double size = 13, Color? color, FontWeight weight = FontWeight.w500}) =>
    GoogleFonts.ibmPlexMono(fontSize: size, color: color ?? IrxColors.ink, fontWeight: weight, letterSpacing: 0.2);

/// Builds the theme for the palette currently selected in [IrxColors.dark].
ThemeData buildIrxTheme() {
  final brightness = IrxColors.dark ? Brightness.dark : Brightness.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: IrxColors.green,
      primary: IrxColors.green,
      onPrimary: IrxColors.onGreen,
      secondary: IrxColors.mint,
      surface: IrxColors.surface,
      onSurface: IrxColors.ink,
      error: IrxColors.danger,
    ),
    scaffoldBackgroundColor: IrxColors.paper,
  );
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: IrxColors.ink,
    displayColor: IrxColors.ink,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(IrxRadius.control),
        borderSide: BorderSide(color: c, width: w),
      );
  return base.copyWith(
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1.1),
      headlineMedium: text.headlineMedium?.copyWith(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.8),
      headlineSmall: text.headlineSmall?.copyWith(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: text.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 1.45),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
      bodySmall: text.bodySmall?.copyWith(fontSize: 13, color: IrxColors.slate),
      labelLarge: text.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    dividerTheme: DividerThemeData(color: IrxColors.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: IrxColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(IrxColors.line),
      enabledBorder: border(IrxColors.line),
      focusedBorder: border(IrxColors.focus, 2),
      errorBorder: border(IrxColors.danger),
      focusedErrorBorder: border(IrxColors.danger, 2),
      labelStyle: TextStyle(color: IrxColors.slate),
      hintStyle: TextStyle(color: IrxColors.slate),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: IrxColors.green,
        foregroundColor: IrxColors.onGreen,
        disabledBackgroundColor: IrxColors.line,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(IrxRadius.control)),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: IrxColors.ink,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: BorderSide(color: IrxColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(IrxRadius.control)),
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: IrxColors.green,
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      side: BorderSide(color: IrxColors.line),
      backgroundColor: IrxColors.surface,
      selectedColor: IrxColors.greenTint,
      labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: IrxColors.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    cardTheme: CardThemeData(
      color: IrxColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IrxRadius.surface),
        side: BorderSide(color: IrxColors.line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: IrxColors.brandInk),
  );
}

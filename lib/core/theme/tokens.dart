import 'package:material_ui/material_ui.dart';

/// IRX visual identity, carried over from HW1/HW2 and the Paper designs.
/// Light values are the original palette; dark values keep the same roles.
abstract final class IrxColors {
  /// Set by the app before each themed build; selects the dark palette.
  static bool dark = false;

  /// Text on mint accents; stays dark in both modes.
  static const onMint = Color(0xFF101D25);

  static Color get ink => dark ? const Color(0xFFE6EDEF) : const Color(0xFF101D25);
  static Color get inkSoft => dark ? const Color(0xFF22333D) : const Color(0xFF1B2B35);
  static Color get mint => dark ? const Color(0xFFA9DDBB) : const Color(0xFFA9DDBB);
  static Color get green => dark ? const Color(0xFF6CC797) : const Color(0xFF226447);
  static Color get greenDark => dark ? const Color(0xFF8FD6B0) : const Color(0xFF1A4E37);
  static Color get greenTint => dark ? const Color(0xFF173A2B) : const Color(0xFFE8F3EC);
  static Color get slate => dark ? const Color(0xFF9AABB3) : const Color(0xFF536771);
  static Color get line => dark ? const Color(0xFF2A3A44) : const Color(0xFFD6DFE0);
  static Color get paper => dark ? const Color(0xFF0D171D) : const Color(0xFFF3F6F6);
  static Color get surface => dark ? const Color(0xFF15222A) : const Color(0xFFFFFFFF);
  static Color get artBg => dark ? const Color(0xFF1C2C35) : const Color(0xFFEAF0F1);
  static Color get focus => dark ? const Color(0xFF6AA9DA) : const Color(0xFF3885BC);
  static Color get danger => dark ? const Color(0xFFF28B82) : const Color(0xFFB3261E);
  static Color get dangerTint => dark ? const Color(0xFF3A1F1E) : const Color(0xFFFCEDEC);
  static Color get amber => dark ? const Color(0xFFF2C063) : const Color(0xFF8A5A00);
  static Color get amberTint => dark ? const Color(0xFF3A2E14) : const Color(0xFFFFF4DC);
  static Color get blue => dark ? const Color(0xFF8CC3EC) : const Color(0xFF1F5F8B);
  static Color get blueTint => dark ? const Color(0xFF16293A) : const Color(0xFFE7F0F7);
  static Color get brandInk => dark ? const Color(0xFF1A2A33) : const Color(0xFF101D25);
  static Color get brandInkSoft => dark ? const Color(0xFF263842) : const Color(0xFF1B2B35);
  static Color get onGreen => dark ? const Color(0xFF0D171D) : const Color(0xFFFFFFFF);
}

abstract final class IrxSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
  static const gutter = 56.0;
  static const maxWidth = 1280.0;
}

abstract final class IrxRadius {
  static const control = 8.0;
  static const surface = 12.0;
}

abstract final class IrxBreakpoints {
  static const mobile = 600.0;
  static const tablet = 960.0;
}

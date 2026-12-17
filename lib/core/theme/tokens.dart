import 'package:material_ui/material_ui.dart';

/// IRX visual identity, carried over from HW1/HW2 and the Paper designs.
abstract final class IrxColors {
  static const ink = Color(0xFF101D25);
  static const inkSoft = Color(0xFF1B2B35);
  static const mint = Color(0xFFA9DDBB);
  static const green = Color(0xFF226447);
  static const greenDark = Color(0xFF1A4E37);
  static const greenTint = Color(0xFFE8F3EC);
  static const slate = Color(0xFF536771);
  static const line = Color(0xFFD6DFE0);
  static const paper = Color(0xFFF3F6F6);
  static const surface = Colors.white;
  static const artBg = Color(0xFFEAF0F1);
  static const focus = Color(0xFF3885BC);
  static const danger = Color(0xFFB3261E);
  static const dangerTint = Color(0xFFFCEDEC);
  static const amber = Color(0xFF8A5A00);
  static const amberTint = Color(0xFFFFF4DC);
  static const blue = Color(0xFF1F5F8B);
  static const blueTint = Color(0xFFE7F0F7);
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

import 'package:material_ui/material_ui.dart';

abstract final class WfColors {
  // Light
  static const ink = Color(0xFF1C2420);
  static const inkMuted = Color(0xFF55625A);
  static const background = Color(0xFFEEF2EC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFE2EADF);
  static const outline = Color(0xFFD2DCCE);
  static const primary = Color(0xFF2F5A45);
  static const primaryContainer = Color(0xFFD5E6DA);
  static const onPrimaryContainer = Color(0xFF16352A);
  static const destination = Color(0xFFC2603F); // ONLY destination pin and arrival accents
  static const start = Color(0xFF2563EB);
  static const success = Color(0xFF047857);
  static const warning = Color(0xFFB45309);
  static const danger = Color(0xFFDC2626);
  // Dark
  static const inkDark = Color(0xFFE4ECE6);
  static const inkMutedDark = Color(0xFF9DAAA2);
  static const backgroundDark = Color(0xFF0E1411);
  static const surfaceDark = Color(0xFF151D19);
  static const surfaceMutedDark = Color(0xFF1E2923);
  static const outlineDark = Color(0xFF2C3832);
  static const primaryDark = Color(0xFF8FC4A6);
  static const primaryContainerDark = Color(0xFF1E3A2D);
  static const warningDark = Color(0xFFFB923C); // warning text on dark surfaces (7.7:1)

  /// Warning colour for text and icons on the current surface.
  static Color warningOn(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? warningDark : warning;
}

abstract final class WfSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0, xxxl = 40.0;
  static const gutter = 16.0;
}

abstract final class WfRadius {
  static const sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, pill = 999.0;
}

abstract final class WfSize {
  static const touch = 48.0;
  static const iconSm = 16.0, icon = 24.0, iconTile = 44.0, thumb = 48.0;
}

abstract final class WfMotion {
  static const press = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 200);
  static const enter = Duration(milliseconds: 280);
  static const exit = Duration(milliseconds: 160);
  static const enterCurve = Curves.easeOutCubic;
  static const exitCurve = Curves.easeInCubic;

  /// Returns Duration.zero when the OS asks for reduced motion.
  static Duration of(BuildContext c, Duration d) =>
      MediaQuery.disableAnimationsOf(c) ? Duration.zero : d;
}

/// Section colour coding (signage). Same everywhere: grid, list, badges, markers.
class SectionTint {
  const SectionTint(this.bg, this.fg, this.bgDark, this.fgDark);
  final Color bg, fg, bgDark, fgDark;
}

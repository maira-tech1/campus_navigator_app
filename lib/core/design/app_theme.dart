import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// CampusWay Material 3 themes (contract 9.3 + 9.4).
abstract final class AppTheme {
  static ThemeData light() => _build(
        const ColorScheme(
          brightness: Brightness.light,
          primary: WfColors.primary,
          onPrimary: WfColors.surface,
          primaryContainer: WfColors.primaryContainer,
          onPrimaryContainer: WfColors.onPrimaryContainer,
          secondary: WfColors.primary,
          onSecondary: WfColors.surface,
          secondaryContainer: WfColors.primaryContainer,
          onSecondaryContainer: WfColors.onPrimaryContainer,
          tertiary: WfColors.start,
          onTertiary: WfColors.surface,
          error: WfColors.danger,
          onError: WfColors.surface,
          surface: WfColors.surface,
          onSurface: WfColors.ink,
          onSurfaceVariant: WfColors.inkMuted,
          surfaceContainerLowest: WfColors.surface,
          surfaceContainerLow: WfColors.background,
          surfaceContainer: WfColors.surfaceMuted,
          surfaceContainerHigh: WfColors.surfaceMuted,
          surfaceContainerHighest: WfColors.surfaceMuted,
          outline: WfColors.outline,
          outlineVariant: WfColors.outline,
          shadow: WfColors.ink,
          scrim: WfColors.ink,
          inverseSurface: WfColors.ink,
          onInverseSurface: WfColors.background,
          inversePrimary: WfColors.primaryDark,
          surfaceTint: Colors.transparent,
        ),
        background: WfColors.background,
        surfaceMuted: WfColors.surfaceMuted,
        ink: WfColors.ink,
        inkMuted: WfColors.inkMuted,
      );

  static ThemeData dark() => _build(
        const ColorScheme(
          brightness: Brightness.dark,
          primary: WfColors.primaryDark,
          onPrimary: WfColors.backgroundDark,
          primaryContainer: WfColors.primaryContainerDark,
          onPrimaryContainer: WfColors.primaryContainer,
          secondary: WfColors.primaryDark,
          onSecondary: WfColors.backgroundDark,
          secondaryContainer: WfColors.primaryContainerDark,
          onSecondaryContainer: WfColors.primaryContainer,
          tertiary: WfColors.start,
          onTertiary: WfColors.surface,
          error: WfColors.danger,
          onError: WfColors.surface,
          surface: WfColors.surfaceDark,
          onSurface: WfColors.inkDark,
          onSurfaceVariant: WfColors.inkMutedDark,
          surfaceContainerLowest: WfColors.backgroundDark,
          surfaceContainerLow: WfColors.surfaceDark,
          surfaceContainer: WfColors.surfaceMutedDark,
          surfaceContainerHigh: WfColors.surfaceMutedDark,
          surfaceContainerHighest: WfColors.surfaceMutedDark,
          outline: WfColors.outlineDark,
          outlineVariant: WfColors.outlineDark,
          shadow: WfColors.backgroundDark,
          scrim: WfColors.backgroundDark,
          inverseSurface: WfColors.inkDark,
          onInverseSurface: WfColors.backgroundDark,
          inversePrimary: WfColors.primary,
          surfaceTint: Colors.transparent,
        ),
        background: WfColors.backgroundDark,
        surfaceMuted: WfColors.surfaceMutedDark,
        ink: WfColors.inkDark,
        inkMuted: WfColors.inkMutedDark,
      );

  static TextTheme _textTheme(Color ink, Color inkMuted) {
    final base = GoogleFonts.montserratTextTheme().apply(bodyColor: ink, displayColor: ink);
    TextStyle s(
      TextStyle? b,
      double size,
      double line,
      FontWeight weight, {
      double letterSpacing = 0,
      Color? color,
    }) =>
        (b ?? const TextStyle()).copyWith(
          fontSize: size,
          height: line / size,
          fontWeight: weight,
          letterSpacing: letterSpacing,
          color: color ?? ink,
        );

    return base.copyWith(
      headlineSmall: s(base.headlineSmall, 26, 32, FontWeight.w700, letterSpacing: -0.4),
      titleLarge: s(base.titleLarge, 20, 26, FontWeight.w600),
      titleMedium: s(base.titleMedium, 16, 22, FontWeight.w600),
      bodyLarge: s(base.bodyLarge, 16, 24, FontWeight.w400),
      bodyMedium: s(base.bodyMedium, 14, 20, FontWeight.w400, color: inkMuted),
      bodySmall: base.bodySmall?.copyWith(color: inkMuted),
      labelLarge: s(base.labelLarge, 15, 20, FontWeight.w600),
      // UPPERCASE is applied by the widget (Flutter has no text-transform).
      labelSmall: s(base.labelSmall, 11, 14, FontWeight.w700, letterSpacing: 0.8),
    );
  }

  static ThemeData _build(
    ColorScheme scheme, {
    required Color background,
    required Color surfaceMuted,
    required Color ink,
    required Color inkMuted,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    final text = _textTheme(ink, inkMuted);
    final radiusMd = BorderRadius.circular(WfRadius.md);
    final shapeMd = RoundedRectangleBorder(borderRadius: radiusMd);
    final shapeButton = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const buttonMinSize = Size(64, 52);
    const buttonPadding = EdgeInsets.symmetric(horizontal: WfSpace.xl);

    OutlineInputBorder inputBorder(BorderSide side) =>
        OutlineInputBorder(borderRadius: radiusMd, borderSide: side);

    final overlay = (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: background,
      systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: scheme.outline,
      dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: ink, size: WfSize.icon),
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        systemOverlayStyle: overlay,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        // Light: borderless white card on sage with a soft shadow. Dark: hairline.
        elevation: isDark ? 0 : 2,
        shadowColor: const Color(0x2E1C2420),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WfRadius.xl),
          side: isDark ? BorderSide(color: scheme.outline) : BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: shapeButton,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: shapeButton,
          textStyle: text.labelLarge,
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(WfSize.touch, WfSize.touch),
          shape: shapeMd,
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: surfaceMuted,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.symmetric(horizontal: WfSpace.lg, vertical: 14),
        labelStyle: text.bodyLarge?.copyWith(color: inkMuted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: inkMuted, fontWeight: FontWeight.w600),
        hintStyle: text.bodyLarge?.copyWith(color: inkMuted),
        helperStyle: text.bodySmall,
        helperMaxLines: 2,
        errorMaxLines: 2,
        prefixIconColor: inkMuted,
        suffixIconColor: inkMuted,
        border: inputBorder(BorderSide.none),
        enabledBorder: inputBorder(BorderSide.none),
        disabledBorder: inputBorder(BorderSide.none),
        focusedBorder: inputBorder(BorderSide(color: scheme.primary, width: 2)),
        errorBorder: inputBorder(const BorderSide(color: WfColors.danger)),
        focusedErrorBorder: inputBorder(const BorderSide(color: WfColors.danger, width: 2)),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: scheme.surface,
        selectedColor: scheme.primary,
        showCheckmark: false,
        labelStyle: text.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
        secondaryLabelStyle:
            text.labelLarge?.copyWith(fontSize: 14, color: scheme.onPrimary),
        padding: const EdgeInsets.symmetric(horizontal: WfSpace.sm),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        actionTextColor: scheme.inversePrimary,
        shape: shapeMd,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        modalBackgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(WfRadius.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(WfRadius.xl)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyLarge?.copyWith(color: inkMuted),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: inkMuted,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodyMedium,
        minVerticalPadding: WfSpace.sm,
      ),
    );
  }
}

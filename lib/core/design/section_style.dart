import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Signage colour + icon for a section `iconKey` (contract 9.2).
///
/// The tint hex values below ARE the section tokens; widgets must read them
/// through [SectionStyle.of] and [bg]/[fg], never copy them.
class SectionStyle {
  const SectionStyle._(this.key, this.icon, this.tint);

  final String key;
  final IconData icon;
  final SectionTint tint;

  /// All valid icon keys, in contract order.
  static const iconKeys = <String>[
    'lecture',
    'exam',
    'office',
    'lab',
    'library',
    'facility',
    'other',
  ];

  static const _lecture = SectionStyle._(
    'lecture',
    Icons.co_present_rounded,
    SectionTint(Color(0xFFDBEAFE), Color(0xFF1D4ED8), Color(0xFF1B2E5C), Color(0xFF9CC0FF)),
  );
  static const _exam = SectionStyle._(
    'exam',
    Icons.assignment_rounded,
    SectionTint(Color(0xFFEDE9FE), Color(0xFF6D28D9), Color(0xFF2E2257), Color(0xFFC4B5FD)),
  );
  static const _office = SectionStyle._(
    'office',
    Icons.badge_rounded,
    SectionTint(Color(0xFFCCFBF1), Color(0xFF0F766E), Color(0xFF123B38), Color(0xFF5EEAD4)),
  );
  static const _lab = SectionStyle._(
    'lab',
    Icons.science_rounded,
    SectionTint(Color(0xFFFEF3C7), Color(0xFFB45309), Color(0xFF3D2E10), Color(0xFFFCD34D)),
  );
  static const _library = SectionStyle._(
    'library',
    Icons.local_library_rounded,
    SectionTint(Color(0xFFE0E7FF), Color(0xFF4338CA), Color(0xFF232A5C), Color(0xFFA5B4FC)),
  );
  static const _facility = SectionStyle._(
    'facility',
    Icons.storefront_rounded,
    SectionTint(Color(0xFFFFE4E6), Color(0xFFBE123C), Color(0xFF4A1D2A), Color(0xFFFDA4AF)),
  );
  static const _other = SectionStyle._(
    'other',
    Icons.place_rounded,
    SectionTint(Color(0xFFE2E8F0), Color(0xFF334155), Color(0xFF253043), Color(0xFFCBD5E1)),
  );

  /// Style for [iconKey]; unknown keys fall back to `other`.
  static SectionStyle of(String iconKey) => switch (iconKey) {
        'lecture' => _lecture,
        'exam' => _exam,
        'office' => _office,
        'lab' => _lab,
        'library' => _library,
        'facility' => _facility,
        _ => _other,
      };

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Tint background for the current theme brightness.
  Color bg(BuildContext context) => _isDark(context) ? tint.bgDark : tint.bg;

  /// Tint foreground (icon/text) for the current theme brightness.
  Color fg(BuildContext context) => _isDark(context) ? tint.fgDark : tint.fg;
}

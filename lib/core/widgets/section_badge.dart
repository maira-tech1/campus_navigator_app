import 'package:material_ui/material_ui.dart';

import '../design/section_style.dart';
import '../design/tokens.dart';
import '../models/section.dart';

/// Pill showing the section icon + UPPERCASE name in the section tint.
class SectionBadge extends StatelessWidget {
  const SectionBadge(this.section, {super.key});

  final Section section;

  @override
  Widget build(BuildContext context) {
    final style = SectionStyle.of(section.iconKey);
    final fg = style.fg(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: WfSpace.sm, vertical: 2),
      decoration: BoxDecoration(
        color: style.bg(context),
        borderRadius: BorderRadius.circular(WfRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: fg),
          const SizedBox(width: WfSpace.xs),
          Flexible(
            child: Text(
              section.name.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

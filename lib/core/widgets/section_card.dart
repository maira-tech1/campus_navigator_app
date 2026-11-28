import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../design/section_style.dart';
import '../design/tokens.dart';
import '../models/section.dart';

/// Section with icon tile, name and "N locations".
///
/// Grid cell by default; `dense: true` renders a full-width row.
class SectionCard extends StatefulWidget {
  const SectionCard(
    this.section,
    this.count, {
    super.key,
    this.onTap,
    this.trailing,
    this.dense = false,
  });

  final Section section;
  final int count;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool dense;

  @override
  State<SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<SectionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = SectionStyle.of(widget.section.iconKey);

    final iconTile = Container(
      width: WfSize.iconTile,
      height: WfSize.iconTile,
      decoration: BoxDecoration(
        color: style.bg(context),
        borderRadius: BorderRadius.circular(WfRadius.md),
      ),
      child: Icon(style.icon, color: style.fg(context), size: WfSize.icon),
    );

    final name = Text(
      widget.section.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleMedium,
    );

    final count = Text(
      AppStrings.locationsCount(widget.count),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final Widget content = widget.dense
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WfSpace.lg, vertical: WfSpace.md),
              child: Row(
                children: [
                  iconTile,
                  const SizedBox(width: WfSpace.md),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, const SizedBox(height: 2), count],
                    ),
                  ),
                  if (widget.trailing != null) ...[
                    const SizedBox(width: WfSpace.sm),
                    widget.trailing!,
                  ] else if (widget.onTap != null) ...[
                    const SizedBox(width: WfSpace.sm),
                    Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
                  ],
                ],
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(WfSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    iconTile,
                    const Spacer(),
                    ?widget.trailing,
                  ],
                ),
                const SizedBox(height: WfSpace.md),
                Flexible(child: name),
                const SizedBox(height: 2),
                count,
              ],
            ),
          );

    return Semantics(
      button: widget.onTap != null,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: WfMotion.of(context, WfMotion.press),
        curve: WfMotion.enterCurve,
        child: Card(
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: widget.onTap == null
                ? null
                : (v) => setState(() => _pressed = v),
            child: content,
          ),
        ),
      ),
    );
  }
}

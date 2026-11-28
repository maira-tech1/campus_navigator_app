import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../design/section_style.dart';
import '../design/tokens.dart';
import '../media/cloudinary_url.dart';
import '../models/campus_location.dart';
import '../models/section.dart';
import 'section_badge.dart';

/// List row for a location: thumb (or tinted section icon), name, place line,
/// optional person line and optional section badge. Min height 72.
///
/// The thumb is wrapped in `Hero(tag: 'loc-img-{id}')` for the details screen.
class LocationTile extends StatelessWidget {
  const LocationTile(
    this.location,
    this.section, {
    super.key,
    this.onTap,
    this.trailing,
    this.showSection = false,
  });

  final CampusLocation location;
  final Section? section;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showSection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final muted = theme.colorScheme.onSurfaceVariant;
    final person = location.personName?.trim() ?? '';
    final place = location.placeLine;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: WfSpace.gutter,
              vertical: WfSpace.md,
            ),
            child: Row(
              children: [
                Hero(
                  tag: 'loc-img-${location.id}',
                  child: LocationThumb(location: location, section: section),
                ),
                const SizedBox(width: WfSpace.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium,
                      ),
                      if (place.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium,
                        ),
                      ],
                      if (person.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.person_rounded, size: WfSize.iconSm, color: muted),
                            const SizedBox(width: WfSpace.xs),
                            Expanded(
                              child: Text(
                                person,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (showSection && section != null) ...[
                        const SizedBox(height: WfSpace.sm),
                        SectionBadge(section!),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: WfSpace.sm),
                  trailing!,
                ] else if (onTap != null) ...[
                  const SizedBox(width: WfSpace.sm),
                  Icon(Icons.chevron_right_rounded, color: muted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 48 dp square thumbnail: Cloudinary 160x160 photo, or the tinted section icon.
class LocationThumb extends StatelessWidget {
  const LocationThumb({super.key, required this.location, this.section, this.size = WfSize.thumb});

  final CampusLocation location;
  final Section? section;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = SectionStyle.of(section?.iconKey ?? 'other');
    final fallback = Container(
      width: size,
      height: size,
      color: style.bg(context),
      alignment: Alignment.center,
      child: Icon(style.icon, color: style.fg(context), size: WfSize.icon),
    );
    final url = location.imageUrl?.trim() ?? '';
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(WfRadius.md),
      child: SizedBox(
        width: size,
        height: size,
        child: url.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: cloudinaryTransform(url, w: 160, h: 160),
                width: size,
                height: size,
                fit: BoxFit.cover,
                memCacheWidth: (size * dpr).round(),
                fadeInDuration: WfMotion.of(context, WfMotion.base),
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

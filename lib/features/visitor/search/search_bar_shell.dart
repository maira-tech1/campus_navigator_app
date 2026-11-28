import 'package:material_ui/material_ui.dart';

import 'package:campusnav/core/core.dart';

/// Hero tag shared by the home search look-alike and the real search field.
const searchHeroTag = 'search';

/// Outlined 52 dp search pill. On the visitor home it is the tap target that
/// opens search; during the Hero flight it is the shuttle, so the moving
/// widget never contains a live `TextField`.
class SearchBarShell extends StatelessWidget {
  const SearchBarShell({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: onTap != null,
      label: AppStrings.searchHint,
      excludeSemantics: true,
      child: Material(
        color: scheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WfRadius.md),
          side: BorderSide(color: scheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WfSpace.lg),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
                  const SizedBox(width: WfSpace.md),
                  Expanded(
                    child: Text(
                      AppStrings.searchHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Flight shuttle for [searchHeroTag] in both directions.
Widget searchHeroShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) =>
    const SearchBarShell();

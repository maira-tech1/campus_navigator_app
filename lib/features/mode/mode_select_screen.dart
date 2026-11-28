import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/config/app_strings.dart';
import '../../core/design/tokens.dart';

/// Welcome / mode select (`/`). Static first draft: the route-draw intro
/// animation (contract 9.7) and `last_mode` restore are added later.
class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              WfSpace.gutter, WfSpace.xxl, WfSpace.gutter, WfSpace.xl),
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: scheme.primary, shape: BoxShape.circle),
                  child: Icon(Icons.near_me_rounded,
                      color: scheme.onPrimary, size: WfSize.icon),
                ),
                const SizedBox(width: WfSpace.md),
                Expanded(
                  child: Text(AppStrings.appName,
                      style: text.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: WfSpace.xl),
            Text(AppStrings.welcomeTitle, style: text.headlineSmall),
            const SizedBox(height: WfSpace.sm),
            Text(AppConfig.campusName,
                style: text.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: WfSpace.xxl),
            Text(AppStrings.modeQuestion, style: text.titleMedium),
            const SizedBox(height: WfSpace.md),
            _ModeCard(
              icon: Icons.explore_rounded,
              title: AppStrings.iAmVisitor,
              subtitle: AppStrings.iAmVisitorDesc,
              onTap: () => context.go('/visitor/welcome'),
            ),
            const SizedBox(height: WfSpace.md),
            _ModeCard(
              icon: Icons.admin_panel_settings_rounded,
              title: AppStrings.iAmAdmin,
              subtitle: AppStrings.iAmAdminDesc,
              onTap: () => context.go('/admin'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatefulWidget {
  const _ModeCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: WfMotion.of(context, WfMotion.press),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(WfSpace.lg),
              child: Row(
                children: [
                  Container(
                    width: WfSize.iconTile,
                    height: WfSize.iconTile,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(WfRadius.md),
                    ),
                    child: Icon(widget.icon,
                        color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: WfSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(widget.title,
                            style: text.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: WfSpace.xs),
                        Text(widget.subtitle,
                            style: text.bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campusnav/core/core.dart';
import 'package:campusnav/features/mode/mode_switch_button.dart';
import 'package:campusnav/features/mode/visitor_session.dart';

import '../search/search_bar_shell.dart';

// TODO(strings): move to AppStrings.
const _title = 'Where do you need to go?';
const _browseBySection = 'Browse by section';
const _noSectionsMessage = 'Campus locations will appear here as soon as the admin adds them.';

/// `/visitor`: campus heading, search entry and the live section grid.
class VisitorHomeScreen extends StatelessWidget {
  const VisitorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          actions: const [AdminModeButton(), SizedBox(width: WfSpace.xs)],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              const OfflineBanner(),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(WfSpace.gutter, 0, WfSpace.gutter, WfSpace.xl),
                      sliver: SliverToBoxAdapter(child: _Header()),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: WfSpace.gutter),
                      sliver: SliverToBoxAdapter(
                        child: Hero(
                          tag: searchHeroTag,
                          flightShuttleBuilder: searchHeroShuttle,
                          child: SearchBarShell(onTap: () => context.push('/visitor/search')),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                          WfSpace.gutter, WfSpace.xxl, WfSpace.gutter, 0),
                      sliver: SliverToBoxAdapter(
                        child: Semantics(
                          header: true,
                          child: Text(
                            _browseBySection,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                    ),
                    const _SectionsSliver(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppConfig.campusName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.bodyMedium,
        ),
        const SizedBox(height: WfSpace.xs),
        Semantics(
          header: true,
          child: Text(_title, maxLines: 3, overflow: TextOverflow.ellipsis, style: text.headlineSmall),
        ),
        const _Greeting(),
      ],
    );
  }
}

/// "Hi, Ali" under the title. Hidden for guests and before a session exists.
class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(
      visitorSessionProvider.select((s) => s == null || s.isGuest ? null : s.name),
    );
    if (name == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: WfSpace.xs),
      child: Text(
        AppStrings.greeting(name),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

/// Grid cell height that fits icon tile + 2-line name + count at the
/// current text scale (never below 132).
double _cellExtent(BuildContext context) {
  final ts = MediaQuery.textScalerOf(context);
  // padding 2*lg + icon tile + gap md + 2 lines titleMedium (22) + 2 + bodyMedium (20)
  final h = 2 * WfSpace.lg + WfSize.iconTile + WfSpace.md + 2 + ts.scale(22) * 2 + ts.scale(20) + 2;
  return h < 132 ? 132 : h.ceilToDouble();
}

class _SectionsSliver extends ConsumerWidget {
  const _SectionsSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(sectionsProvider);
    final extent = _cellExtent(context);
    return sections.when(
      loading: () => SliverToBoxAdapter(child: _GridSkeleton(extent: extent)),
      error: (_, _) => SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorView(AppStrings.somethingWentWrong, () => ref.invalidate(sectionsProvider)),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(Icons.map_rounded, AppStrings.noSectionsTitle, _noSectionsMessage),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.all(WfSpace.gutter),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: WfSpace.md,
              crossAxisSpacing: WfSpace.md,
              mainAxisExtent: extent,
            ),
            itemCount: list.length,
            itemBuilder: (context, i) => _SectionCell(list[i], key: ValueKey(list[i].id)),
          ),
        );
      },
    );
  }
}

/// Watches only its own section's count.
class _SectionCell extends ConsumerWidget {
  const _SectionCell(this.section, {super.key});

  final Section section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(locationCountsProvider.select((m) => m[section.id] ?? 0));
    return SectionCard(
      section,
      count,
      onTap: () => context.push('/visitor/sections/${section.id}'),
    );
  }
}

/// [SkeletonGrid] sized to match the real grid cells (3 rows of 2).
class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton({required this.extent});

  final double extent;

  static const _rows = 3;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cellWidth = (c.maxWidth - 2 * WfSpace.gutter - WfSpace.md) / 2;
        return SizedBox(
          height: _rows * extent + (_rows - 1) * WfSpace.md + 2 * WfSpace.gutter,
          child: SkeletonGrid(_rows * 2, childAspectRatio: cellWidth / extent),
        );
      },
    );
  }
}

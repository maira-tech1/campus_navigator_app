import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campusnav/core/core.dart';

// TODO(strings): move to AppStrings.
const _search = 'Search';
const _sectionRemovedTitle = 'This section was removed';
const _sectionRemovedMessage = 'The admin deleted it while you were viewing it.';
const _backToSections = 'Back to sections';

/// Aligns list dividers with the tile text (gutter + thumb + gap).
const _dividerIndent = WfSpace.gutter + WfSize.thumb + WfSpace.md;

enum _Load { loading, error, ready }

/// `/visitor/sections/:sid`: every location in one section, live.
class VisitorSectionScreen extends StatelessWidget {
  const VisitorSectionScreen({super.key, required this.sectionId});

  final String sectionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: _SectionTitle(sectionId)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(child: _SectionBody(sectionId)),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends ConsumerWidget {
  const _SectionTitle(this.sectionId);

  final String sectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(sectionByIdProvider(sectionId).select((s) => s?.name)) ?? '';
    return Text(name, maxLines: 1, overflow: TextOverflow.ellipsis);
  }
}

class _SectionBody extends ConsumerWidget {
  const _SectionBody(this.sectionId);

  final String sectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final load = ref.watch(
      sectionsProvider.select(
        (a) => a.hasValue ? _Load.ready : (a.hasError ? _Load.error : _Load.loading),
      ),
    );
    switch (load) {
      case _Load.loading:
        return const SkeletonList(6);
      case _Load.error:
        return ErrorView(AppStrings.somethingWentWrong, () => ref.invalidate(sectionsProvider));
      case _Load.ready:
        break;
    }

    final section = ref.watch(sectionByIdProvider(sectionId));
    if (section == null) {
      return EmptyState(
        Icons.folder_off_rounded,
        _sectionRemovedTitle,
        _sectionRemovedMessage,
        actionLabel: _backToSections,
        actionIcon: Icons.grid_view_rounded,
        onAction: () => context.go('/visitor'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionSummary(section),
        Expanded(child: _LocationList(section)),
      ],
    );
  }
}

/// Section badge + live "N locations".
class _SectionSummary extends ConsumerWidget {
  const _SectionSummary(this.section);

  final Section section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(locationCountsProvider.select((m) => m[section.id] ?? 0));
    return Padding(
      padding: const EdgeInsets.fromLTRB(WfSpace.gutter, 0, WfSpace.gutter, WfSpace.sm),
      child: Wrap(
        spacing: WfSpace.md,
        runSpacing: WfSpace.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SectionBadge(section),
          Text(
            AppStrings.locationsCount(count),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}

class _LocationList extends ConsumerWidget {
  const _LocationList(this.section);

  final Section section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locations = ref.watch(locationsBySectionProvider(section.id));
    return locations.when(
      loading: () => const SkeletonList(6),
      error: (_, _) => ErrorView(
        AppStrings.somethingWentWrong,
        () => ref.invalidate(locationsProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            SectionStyle.of(section.iconKey).icon,
            AppStrings.noLocationsIn(section.name),
            AppStrings.noLocationsMessage,
            actionLabel: _search,
            actionIcon: Icons.search_rounded,
            onAction: () => context.push('/visitor/search'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: WfSpace.xl),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(indent: _dividerIndent),
          itemBuilder: (context, i) {
            final l = list[i];
            return LocationTile(
              l,
              section,
              key: ValueKey(l.id),
              onTap: () => context.push('/visitor/locations/${l.id}'),
            );
          },
        );
      },
    );
  }
}

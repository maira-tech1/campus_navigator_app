import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:campusnav/core/core.dart';

import 'section_editor_sheet.dart';

enum _MenuAction { visitors, visitorMode, signOut }

class AdminSectionsScreen extends ConsumerWidget {
  const AdminSectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(sectionsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.sections),
        actions: [
          const AdminPill(),
          PopupMenuButton<_MenuAction>(
            tooltip: 'More',
            onSelected: (a) async {
              switch (a) {
                case _MenuAction.visitors:
                  context.push('/admin/visitors');
                case _MenuAction.visitorMode:
                  context.go('/visitor');
                case _MenuAction.signOut:
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) context.go('/');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: _MenuAction.visitors, child: Text(AppStrings.visitors)),
              PopupMenuItem(
                  value: _MenuAction.visitorMode,
                  child: Text('Switch to visitor mode')),
              PopupMenuItem(
                  value: _MenuAction.signOut, child: Text('Sign out')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showSectionEditorSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New section'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: sections.when(
                loading: () => const SkeletonList(6),
                error: (_, _) => ErrorView(
                  AppStrings.somethingWentWrong,
                  () => ref.invalidate(sectionsProvider),
                ),
                data: (list) => list.isEmpty
                    ? _Empty(onCreate: () => showSectionEditorSheet(context))
                    : _SectionList(sections: list),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: EmptyState(
            Icons.map_rounded,
            AppStrings.noSectionsTitle,
            'Create your first section or load the sample campus to start.',
            actionLabel: 'Load sample campus',
            onAction: () async {
              final messenger = ScaffoldMessenger.of(context);
              final write =
                  ref.read(campusRepositoryProvider).seedSampleCampus();
              if (ref.read(connectedProvider).value == false) {
                write.ignore(); // queued; resolves only on server ack
                messenger.showSnackBar(const SnackBar(
                    content: Text(AppStrings.savedOffline)));
                return;
              }
              try {
                await write;
                HapticFeedback.lightImpact();
                messenger.showSnackBar(
                    const SnackBar(content: Text('Sample campus loaded')));
              } catch (_) {
                messenger.showSnackBar(const SnackBar(
                    content: Text(AppStrings.somethingWentWrong)));
              }
            },
          ),
        ),
        TextButton(onPressed: onCreate, child: const Text('Create section')),
        const SizedBox(height: WfSpace.xl),
      ],
    );
  }
}

class _SectionList extends ConsumerWidget {
  const _SectionList({required this.sections});
  final List<Section> sections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(locationCountsProvider);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
          WfSpace.gutter, WfSpace.sm, WfSpace.gutter, 96),
      itemCount: sections.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return const _StatsRow();
        final s = sections[i - 1];
        return Padding(
          key: ValueKey(s.id),
          padding: const EdgeInsets.only(bottom: WfSpace.sm),
          child: SectionCard(
            s,
            counts[s.id] ?? 0,
            dense: true,
            onTap: () => context.push('/admin/sections/${s.id}'),
            trailing: PopupMenuButton<String>(
              tooltip: 'Section actions',
              onSelected: (v) => v == 'rename'
                  ? showSectionEditorSheet(context, section: s)
                  : confirmDeleteSection(context, ref, s),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'delete', child: Text(AppStrings.delete)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatsRow extends ConsumerWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = ref.watch(visitsProvider).value?.where((v) {
          final a = v.at.toLocal();
          return a.year == now.year && a.month == now.month && a.day == now.day;
        }).length ??
        0;
    final sections = ref.watch(sectionsProvider).value?.length ?? 0;
    final locations = ref.watch(locationsProvider).value?.length ?? 0;
    final routes = ref.watch(routesProvider).value?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: WfSpace.md),
      child: LayoutBuilder(builder: (context, c) {
        final w = (c.maxWidth - WfSpace.sm) / 2;
        return Wrap(
          spacing: WfSpace.sm,
          runSpacing: WfSpace.sm,
          children: [
            _Stat(width: w, label: AppStrings.sections, value: sections),
            _Stat(width: w, label: AppStrings.locations, value: locations),
            _Stat(width: w, label: '${AppStrings.route}s', value: routes),
            _Stat(
              width: w,
              label: 'Visitors today',
              value: today,
              onTap: () => context.push('/admin/visitors'),
            ),
          ],
        );
      }),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(
      {required this.width,
      required this.label,
      required this.value,
      this.onTap});
  final double width;
  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: WfSpace.md, vertical: WfSpace.sm),
            child: Row(
              children: [
                Text('$value',
                    style: theme.textTheme.titleLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
                const SizedBox(width: WfSpace.sm),
                Expanded(
                  child: Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded,
                      size: WfSize.iconSm,
                      color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

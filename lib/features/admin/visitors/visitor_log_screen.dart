import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:campusnav/core/core.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _tabular = [FontFeature.tabularFigures()];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _dayLabel(DateTime at, DateTime now) {
  if (_sameDay(at, now)) return 'Today';
  if (_sameDay(at, DateTime(now.year, now.month, now.day - 1))) {
    return 'Yesterday';
  }
  return '${at.day} ${_months[at.month - 1]} ${at.year}';
}

String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Null once older than a day. Negative durations (clock skew) read as just now.
String? _ago(DateTime at, DateTime now) {
  final d = now.difference(at);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return null;
}

/// Flattens visits (already newest first) into day headers (String) and visits.
List<Object> _grouped(List<Visit> visits, DateTime now) {
  final items = <Object>[];
  String? last;
  for (final v in visits) {
    final label = _dayLabel(v.at, now);
    if (label != last) {
      items.add(label);
      last = label;
    }
    items.add(v);
  }
  return items;
}

/// Admin visitor log: visits grouped by day, with live relative times.
class VisitorLogScreen extends ConsumerWidget {
  const VisitorLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.visitors),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: WfSpace.sm),
            child: AdminPill(),
          ),
          PopupMenuButton<String>(
            itemBuilder: (_) =>
                const [PopupMenuItem(value: 'clear', child: Text('Clear log'))],
            onSelected: (_) async {
              final ok = await ConfirmDialog.show(
                context,
                title: 'Clear the visitor log?',
                message: 'All visit records are deleted. This cannot be undone.',
                confirmLabel: 'Clear log',
              );
              if (!ok || !context.mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              final write = ref.read(campusRepositoryProvider).clearVisits();
              // RTDB futures resolve only on server ack: never wait offline.
              if (ref.read(connectedProvider).value == false) {
                write.ignore();
              } else {
                try {
                  await write;
                } catch (_) {
                  messenger.showSnackBar(const SnackBar(
                      content: Text(AppStrings.somethingWentWrong)));
                  return;
                }
              }
              messenger.showSnackBar(
                const SnackBar(content: Text('Visitor log cleared')),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: ref.watch(visitsProvider).when(
                    data: (visits) {
                      final today =
                          visits.where((v) => _sameDay(v.at, now)).length;
                      return Column(
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                WfSpace.gutter,
                                WfSpace.sm,
                                WfSpace.gutter,
                                WfSpace.sm,
                              ),
                              child: Text(
                                AppStrings.visitorsToday(today),
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontFeatures: _tabular),
                              ),
                            ),
                          ),
                          Expanded(
                            child: visits.isEmpty
                                ? const EmptyState(
                                    Icons.groups_rounded,
                                    AppStrings.noVisitors,
                                    'Visits appear here when someone opens Visitor mode.',
                                  )
                                : _VisitList(visits: visits),
                          ),
                        ],
                      );
                    },
                    loading: () => const SkeletonList(6),
                    error: (_, _) => ErrorView(
                      AppStrings.somethingWentWrong,
                      () => ref.invalidate(visitsProvider),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Owns the 60 s timer that keeps the "N min ago" labels fresh.
class _VisitList extends StatefulWidget {
  const _VisitList({required this.visits});

  final List<Visit> visits;

  @override
  State<_VisitList> createState() => _VisitListState();
}

class _VisitListState extends State<_VisitList> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 60),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final items = _grouped(widget.visits, now);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        WfSpace.gutter,
        0,
        WfSpace.gutter,
        WfSpace.lg,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        if (item is String) return _DayHeader(item);
        final visit = item as Visit;
        return _VisitRow(key: ValueKey(visit.id), visit: visit, now: now);
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: WfSpace.lg, bottom: WfSpace.sm),
        child: Text(
          label,
          style: theme.textTheme.labelLarge
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _VisitRow extends StatelessWidget {
  const _VisitRow({super.key, required this.visit, required this.now});

  final Visit visit;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ago = _ago(visit.at, now);
    final time = '${_clock(visit.at)}${ago == null ? '' : ' · $ago'}';
    final showIcon = visit.name.isEmpty || visit.name == AppStrings.guest;
    // Newest navigation first.
    final navs = visit.navigations.reversed.toList();
    final extra = navs.length - 3;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: WfSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: scheme.surfaceContainerHighest,
            foregroundColor: scheme.onSurface,
            child: showIcon
                ? const Icon(Icons.person_outline_rounded)
                : Text(
                    String.fromCharCode(visit.name.runes.first).toUpperCase(),
                    style: theme.textTheme.titleMedium,
                  ),
          ),
          const SizedBox(width: WfSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  time,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontFeatures: _tabular),
                ),
                if (navs.isNotEmpty) ...[
                  const SizedBox(height: WfSpace.sm),
                  Wrap(
                    spacing: WfSpace.sm,
                    runSpacing: WfSpace.sm,
                    children: [
                      for (final n in navs.take(3))
                        _Pill(n.locationName, icon: Icons.navigation_rounded),
                      if (extra > 0) _Pill('+$extra'),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WfSpace.sm,
        vertical: WfSpace.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(WfRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: WfSize.iconSm, color: scheme.onSurfaceVariant),
            const SizedBox(width: WfSpace.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

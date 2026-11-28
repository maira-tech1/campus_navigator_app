import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campusnav/core/core.dart';

import 'search_bar_shell.dart';
import 'search_providers.dart';

// TODO(strings): move to AppStrings.
const _helper = 'Search by room, teacher, lab or building';
const _tryLabel = 'Try searching for';
const _suggestions = ['Lab', 'Exam hall', 'Dr.', 'Block A'];
const _clearSearch = 'Clear search';
const _browseSections = 'Browse sections';
String _resultsCount(int n) => n == 1 ? '1 result' : '$n results';

/// `/visitor/search`: live search across every location.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 0,
        title: const Padding(
          padding: EdgeInsets.only(right: WfSpace.gutter),
          child: _SearchField(),
        ),
      ),
      body: const SafeArea(
        top: false,
        child: Column(
          children: [
            OfflineBanner(),
            Expanded(child: _SearchBody()),
          ],
        ),
      ),
    );
  }
}

/// Owns the text controller. Never rebuilds on typing: the query lives in
/// [searchQueryProvider] and the clear button listens to the controller.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  late final TextEditingController _controller =
      TextEditingController(text: ref.read(searchQueryProvider));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Chips and the clear button change the query; mirror it into the field.
    ref.listen(searchQueryProvider, (_, next) {
      if (next != _controller.text) {
        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notifier = ref.read(searchQueryProvider.notifier);
    final radius = BorderRadius.circular(WfRadius.md);

    return Hero(
      tag: searchHeroTag,
      flightShuttleBuilder: searchHeroShuttle,
      child: Material(
        type: MaterialType.transparency,
        child: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: theme.textTheme.bodyLarge,
          onChanged: notifier.set,
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          decoration: InputDecoration(
            hintText: AppStrings.searchHint,
            fillColor: scheme.surface,
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: scheme.outline),
            ),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: _clearSearch,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: notifier.clear,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBody extends ConsumerWidget {
  const _SearchBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEmpty = ref.watch(searchQueryProvider.select((q) => normalizeSearch(q).isEmpty));
    return isEmpty ? const _Suggestions() : const _Results();
  }
}

class _Suggestions extends ConsumerWidget {
  const _Suggestions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(WfSpace.gutter, WfSpace.sm, WfSpace.gutter, WfSpace.xl),
      children: [
        Text(_helper, style: text.bodyMedium),
        const SizedBox(height: WfSpace.xl),
        Text(_tryLabel, style: text.titleMedium),
        const SizedBox(height: WfSpace.sm),
        Wrap(
          spacing: WfSpace.sm,
          runSpacing: WfSpace.xs,
          children: [
            for (final s in _suggestions)
              ActionChip(
                key: ValueKey(s),
                avatar: const Icon(Icons.search_rounded, size: WfSize.iconSm),
                label: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis),
                onPressed: () => ref.read(searchQueryProvider.notifier).set(s),
              ),
          ],
        ),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchResultsProvider);
    return results.when(
      loading: () => const SkeletonList(6),
      error: (_, _) => ErrorView(
        AppStrings.somethingWentWrong,
        () => ref.invalidate(locationsProvider),
      ),
      data: (hits) {
        if (hits.isEmpty) {
          final q = ref.read(searchQueryProvider).trim();
          return EmptyState(
            Icons.search_off_rounded,
            AppStrings.noResultsFor(q),
            AppStrings.noResultsMessage,
            actionLabel: _browseSections,
            actionIcon: Icons.grid_view_rounded,
            onAction: () => context.canPop() ? context.pop() : context.go('/visitor'),
          );
        }
        return _ResultList(hits: hits);
      },
    );
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList({required this.hits});

  final List<SearchHit> hits;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(WfSpace.gutter, WfSpace.xs, WfSpace.gutter, WfSpace.xs),
          child: Semantics(
            liveRegion: true,
            child: Text(
              _resultsCount(hits.length),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: WfSpace.xl),
            itemCount: hits.length,
            separatorBuilder: (_, _) => const Divider(indent: _dividerIndent),
            itemBuilder: (context, i) {
              final hit = hits[i];
              return LocationTile(
                hit.location,
                hit.section,
                key: ValueKey(hit.location.id),
                showSection: true,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  context.push('/visitor/locations/${hit.location.id}');
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Aligns list dividers with the tile text (gutter + thumb + gap).
const _dividerIndent = WfSpace.gutter + WfSize.thumb + WfSpace.md;

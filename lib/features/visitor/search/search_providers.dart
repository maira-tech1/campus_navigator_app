import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:campusnav/core/core.dart';

/// One search result: the location and its section (null if the section is
/// missing or still loading).
typedef SearchHit = ({CampusLocation location, Section? section});

/// Raw text typed in the search field. Auto-disposed, so leaving the search
/// screen resets the query.
class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;

  void clear() => state = '';
}

final searchQueryProvider =
    NotifierProvider.autoDispose<SearchQueryNotifier, String>(SearchQueryNotifier.new);

final _spaces = RegExp(r'\s+');
final _nonAlphaNum = RegExp(r'[^a-z0-9]');

/// Lowercase, trim and collapse inner whitespace.
String normalizeSearch(String s) => s.toLowerCase().trim().replaceAll(_spaces, ' ');

/// Normalised text without punctuation or spaces, so "a101" finds "A-101".
String _compact(String normalized) => normalized.replaceAll(_nonAlphaNum, '');

/// Pre-normalised fields for one location, rebuilt only when data changes
/// (not on every keystroke).
class _Entry {
  _Entry(this.hit)
      : name = normalizeSearch(hit.location.name),
        personRoom = normalizeSearch(
          '${hit.location.personName ?? ''} ${hit.location.room ?? ''}',
        ),
        haystack = normalizeSearch([
          hit.location.name,
          hit.location.room,
          hit.location.personName,
          hit.location.building,
          hit.location.floor,
          hit.location.description,
          hit.section?.name,
        ].whereType<String>().join(' ')) {
    compactName = _compact(name);
    compactHaystack = _compact(haystack);
  }

  final SearchHit hit;
  final String name;
  final String personRoom;
  final String haystack;
  late final String compactName;
  late final String compactHaystack;

  bool matchesAll(List<String> words) {
    for (final w in words) {
      if (haystack.contains(w)) continue;
      final cw = _compact(w);
      if (cw.isNotEmpty && compactHaystack.contains(cw)) continue;
      return false;
    }
    return true;
  }

  /// 0 name starts with query, 1 name contains, 2 person/room contains, 3 other.
  int rank(String q, String cq) {
    if (name.startsWith(q) || (cq.isNotEmpty && compactName.startsWith(cq))) return 0;
    if (name.contains(q) || (cq.isNotEmpty && compactName.contains(cq))) return 1;
    if (personRoom.contains(q)) return 2;
    return 3;
  }
}

final _searchIndexProvider = Provider.autoDispose<AsyncValue<List<_Entry>>>((ref) {
  final sections = ref.watch(sectionsProvider).value ?? const <Section>[];
  final byId = {for (final s in sections) s.id: s};
  return ref.watch(locationsProvider).whenData(
        (locations) => [
          for (final l in locations) _Entry((location: l, section: byId[l.sectionId])),
        ],
      );
});

/// Live, ranked results for the current query. Every query word must appear
/// in name, room, person, building, floor, description or section name.
final searchResultsProvider = Provider.autoDispose<AsyncValue<List<SearchHit>>>((ref) {
  final q = ref.watch(searchQueryProvider.select(normalizeSearch));
  final index = ref.watch(_searchIndexProvider);
  if (q.isEmpty) return const AsyncData(<SearchHit>[]);
  final words = q.split(' ');
  final cq = _compact(q);
  return index.whenData((entries) {
    final ranked = [
      for (final e in entries)
        if (e.matchesAll(words)) (rank: e.rank(q, cq), entry: e),
    ]..sort((a, b) {
        final byRank = a.rank.compareTo(b.rank);
        return byRank != 0 ? byRank : a.entry.name.compareTo(b.entry.name);
      });
    return [for (final r in ranked) r.entry.hit];
  });
});

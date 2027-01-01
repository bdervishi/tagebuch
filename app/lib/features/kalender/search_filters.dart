import '../../data/entry_view.dart';

/// Sprachfilter der Suche (D33): alle, Deutsch (de-*) oder Englisch.
enum LanguageFilter { all, german, english }

/// Filter über Suchtreffer (D33, docs/03 Abschnitt 7): nur mit Audio, nur
/// bearbeitete Texte (D29), nur dieses Jahr, Sprache des Transkripts. Die
/// Filter wirken auf die geladenen Treffer; Bücher (D21) bleiben nur ohne
/// Audio-, Bearbeitet- und Sprachfilter in der Liste.
class SearchFilters {
  const SearchFilters({
    this.withAudio = false,
    this.edited = false,
    this.thisYear = false,
    this.language = LanguageFilter.all,
  });

  final bool withAudio;
  final bool edited;
  final bool thisYear;
  final LanguageFilter language;

  bool get isActive =>
      withAudio || edited || thisYear || language != LanguageFilter.all;

  SearchFilters copyWith({
    bool? withAudio,
    bool? edited,
    bool? thisYear,
    LanguageFilter? language,
  }) => SearchFilters(
    withAudio: withAudio ?? this.withAudio,
    edited: edited ?? this.edited,
    thisYear: thisYear ?? this.thisYear,
    language: language ?? this.language,
  );

  List<SearchResult> apply(
    List<SearchResult> results, {
    required int currentYear,
  }) => [
    for (final r in results)
      if (_keeps(r, currentYear)) r,
  ];

  bool _keeps(SearchResult r, int currentYear) {
    switch (r) {
      case BookSearchResult():
        return !withAudio && !edited && language == LanguageFilter.all;
      case EntrySearchResult(:final view):
        if (withAudio && !view.hasAudio) return false;
        if (edited && !_isEdited(view)) return false;
        if (thisYear && view.entry.day.year != currentYear) return false;
        if (!_matchesLanguage(view.language)) return false;
        return true;
    }
  }

  static bool _isEdited(EntryView view) =>
      view.transcripts.values.any((t) => t?.editedByUser ?? false);

  bool _matchesLanguage(String? tag) => switch (language) {
    LanguageFilter.all => true,
    LanguageFilter.german => tag != null && tag.toLowerCase().startsWith('de'),
    LanguageFilter.english => tag != null && tag.toLowerCase().startsWith('en'),
  };
}

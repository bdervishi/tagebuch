import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../data/day.dart';
import '../../data/entry_view.dart';
import '../../services/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/entry_tile.dart';
import '../lesebuch/book_search_tile.dart';
import 'month_grid.dart';
import 'search_filters.dart';

/// Key des Suchfelds (für Tests).
const Key searchFieldKey = Key('calendar-search');

/// Key der Schaltfläche "Woche" (Wochenrückblick, D17).
const Key weekButtonKey = Key('calendar-week');

/// Key der Schaltfläche "Monat" (Monatsrückblick, D30).
const Key monthButtonKey = Key('calendar-month');

/// Key der Schaltfläche "Zufällig" (zufälliger Eintrag, D32).
const Key randomEntryKey = Key('calendar-random');

/// Keys der Suchfilter (D33).
const Key searchFilterAudioKey = Key('search-filter-audio');
const Key searchFilterEditedKey = Key('search-filter-edited');
const Key searchFilterYearKey = Key('search-filter-year');
Key searchFilterLanguageKey(LanguageFilter f) =>
    Key('search-filter-language-${f.name}');

/// Kalender und Suche: Monatsraster mit markierten Tagen, darunter die
/// Einträge des Monats oder des gewählten Tags; ein Suchtext fragt das
/// `SearchRepository` (Web: Index im Speicher, nativ später FTS5).
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.initialMonth});

  /// Anfangs angezeigter Monat (für Tests); sonst der aktuelle.
  final DateTime? initialMonth;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month = monthOf(widget.initialMonth ?? DateTime.now());
  DateTime? _selectedDay;
  final TextEditingController _searchController = TextEditingController();
  SearchFilters _filters = const SearchFilters();

  String get _query => _searchController.text;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
      _selectedDay = null;
    });
  }

  /// Öffnet einen zufälligen Eintrag (D32): ein Wiedersehen mit einem
  /// beliebigen Tag, ohne Auswahl oder Wertung.
  Future<void> _openRandomEntry() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final services = await ref.read(appServicesProvider.future);
    final entries = await services.entries.listAll(services.journalId);
    if (!mounted) return;
    if (entries.isEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.randomEntryNone)));
      return;
    }
    final pick = entries[Random().nextInt(entries.length)];
    await AppRoutes.openEntry(context, pick.id);
  }

  void _selectDay(DateTime day) {
    setState(() {
      _selectedDay = _selectedDay != null && isSameDay(_selectedDay!, day)
          ? null
          : day;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final searching = _query.trim().isNotEmpty;
    final monthViews = ref.watch(
      monthViewsProvider((_month.year, _month.month)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.calendarTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              key: searchFieldKey,
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searching
                    ? IconButton(
                        tooltip: l10n.searchClear,
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (searching) ...[
              _buildFilterChips(context),
              const SizedBox(height: 12),
              ..._buildSearchResults(context),
            ] else ...[
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      key: weekButtonKey,
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.week),
                      icon: const Icon(Icons.view_week_outlined),
                      label: Text(l10n.weekButton),
                    ),
                    TextButton.icon(
                      key: monthButtonKey,
                      onPressed: () =>
                          AppRoutes.openMonth(context, month: _month),
                      icon: const Icon(Icons.calendar_view_month_outlined),
                      label: Text(l10n.monthButton),
                    ),
                    TextButton.icon(
                      key: randomEntryKey,
                      onPressed: _openRandomEntry,
                      icon: const Icon(Icons.shuffle),
                      label: Text(l10n.randomEntryButton),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: l10n.previousMonth,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _shiftMonth(-1),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        materialL10n.formatMonthYear(_month),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.nextMonth,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _shiftMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              MonthGrid(
                month: _month,
                markedDays: {
                  for (final v in monthViews.value ?? const <EntryView>[])
                    v.entry.day.day,
                },
                selectedDay: _selectedDay,
                onDaySelected: _selectDay,
              ),
              const SizedBox(height: 24),
              ..._buildMonthList(context, monthViews),
            ],
          ],
        ),
      ),
    );
  }

  /// Filter über die Treffer (D33): mit Audio, bearbeitet, dieses Jahr,
  /// Sprache. Wirken sofort auf die geladene Liste.
  Widget _buildFilterChips(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void set(SearchFilters next) => setState(() => _filters = next);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        FilterChip(
          key: searchFilterAudioKey,
          label: Text(l10n.searchFilterAudio),
          selected: _filters.withAudio,
          onSelected: (v) => set(_filters.copyWith(withAudio: v)),
        ),
        FilterChip(
          key: searchFilterEditedKey,
          label: Text(l10n.searchFilterEdited),
          selected: _filters.edited,
          onSelected: (v) => set(_filters.copyWith(edited: v)),
        ),
        FilterChip(
          key: searchFilterYearKey,
          label: Text(l10n.searchFilterThisYear),
          selected: _filters.thisYear,
          onSelected: (v) => set(_filters.copyWith(thisYear: v)),
        ),
        for (final f in LanguageFilter.values)
          if (f != LanguageFilter.all)
            FilterChip(
              key: searchFilterLanguageKey(f),
              label: Text(switch (f) {
                LanguageFilter.german => l10n.searchFilterGerman,
                LanguageFilter.english => l10n.searchFilterEnglish,
                LanguageFilter.all => '',
              }),
              selected: _filters.language == f,
              onSelected: (v) =>
                  set(_filters.copyWith(language: v ? f : LanguageFilter.all)),
            ),
      ],
    );
  }

  List<Widget> _buildSearchResults(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final results = ref.watch(searchViewsProvider(_query.trim()));
    final year = DateTime.now().year;
    return switch (results) {
      AsyncData(value: final raw)
          when _filters.apply(raw, currentYear: year).isEmpty =>
        [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              _filters.isActive && raw.isNotEmpty
                  ? l10n.noSearchResultsFiltered
                  : l10n.noSearchResults,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      AsyncData(value: final raw) => [
        for (final list in [_filters.apply(raw, currentYear: year)]) ...[
          Text(
            l10n.searchResultCount(list.length),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (final result in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: switch (result) {
                EntrySearchResult() => EntryTile(
                  view: result.view,
                  showDate: true,
                  snippet: result.snippet,
                  jumpTo: result.jumpTo,
                ),
                BookSearchResult() => BookSearchTile(
                  book: result.book,
                  snippet: result.snippet,
                ),
              },
            ),
        ],
      ],
      AsyncError() => [Text(l10n.startError)],
      _ => [
        Center(
          child: Semantics(
            label: l10n.loadingLabel,
            child: const CircularProgressIndicator(),
          ),
        ),
      ],
    };
  }

  List<Widget> _buildMonthList(
    BuildContext context,
    AsyncValue<List<EntryView>> monthViews,
  ) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final selected = _selectedDay;
    final all = monthViews.value ?? const <EntryView>[];
    final list = selected == null
        ? all
        : all.where((v) => isSameDay(v.day, selected)).toList();
    final heading = selected == null
        ? materialL10n.formatMonthYear(_month)
        : materialL10n.formatFullDate(selected);
    return [
      Row(
        children: [
          Expanded(child: Text(heading, style: theme.textTheme.titleSmall)),
          if (selected != null)
            TextButton(
              onPressed: () => setState(() => _selectedDay = null),
              child: Text(l10n.showWholeMonth),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (monthViews.isLoading && !monthViews.hasValue)
        Center(
          child: Semantics(
            label: l10n.loadingLabel,
            child: const CircularProgressIndicator(),
          ),
        )
      else if (list.isEmpty)
        Text(
          selected == null ? l10n.noEntriesThisMonth : l10n.noEntriesThisDay,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        )
      else
        for (final view in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: EntryTile(view: view, showDate: selected == null),
          ),
    ];
  }
}

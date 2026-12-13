import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../models/disease_info.dart';
import '../models/scan_record.dart';
import '../repositories/scan_repository.dart';
import '../widgets/app_buttons.dart';
import '../widgets/scan_record_card.dart';
import 'results_screen.dart';

/// Available category filters for saved scan history.
enum _HistoryFilter {
  all('All'),
  bookmarked('Bookmarked'),
  activeIssues('Active Issues'),
  healthy('Healthy'),
  resolved('Resolved');

  final String label;

  /// Creates a filter option with its display label.
  const _HistoryFilter(this.label);
}

/// Displays all locally saved leaf scans with instant search, Material 3
/// filter chips, swipe-to-delete, and detail inspection.
class HistoryScreen extends StatefulWidget {
  final ScanRepository? repository;
  final VoidCallback? onStartScan;

  /// Creates history with optional repository and scan-launch callback.
  const HistoryScreen({
    super.key,
    this.repository,
    this.onStartScan,
  });

  /// Creates state for search and history filtering.
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

/// Owns the history search field and applies the selected filter.
class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _HistoryFilter _filter = _HistoryFilter.all;

  /// The supplied repository or the app-wide scan repository.
  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;

  /// Releases the text controller used by the search field.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Filters scans by category and by searchable disease/plant/notes text.
  List<ScanRecord> _applyFilters(List<ScanRecord> records) {
    final normalizedQuery = _query.trim().toLowerCase();

    return records.where((record) {
      final info = DiseaseCatalog.byLabel(record.topLabel);

      final matchesFilter = switch (_filter) {
        _HistoryFilter.all => true,
        _HistoryFilter.bookmarked => record.isBookmarked,
        _HistoryFilter.activeIssues =>
          !info.isHealthy && !info.isUnknown && !record.isResolved,
        _HistoryFilter.healthy => info.isHealthy,
        _HistoryFilter.resolved => record.isResolved,
      };
      if (!matchesFilter) return false;

      if (normalizedQuery.isEmpty) return true;
      final haystack = [
        info.displayName,
        record.topLabel,
        record.plantName ?? '',
        record.notes ?? '',
      ].join(' ').toLowerCase();

      return haystack.contains(normalizedQuery);
    }).toList();
  }

  /// Builds search, filter chips, and the matching scan list.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
      ),
      body: ListenableBuilder(
        listenable: _repo,
        builder: (context, _) {
          final allScans = _repo.scans;
          final filtered = _applyFilters(allScans);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spaceLg,
                  AppConstants.spaceXs,
                  AppConstants.spaceLg,
                  AppConstants.spaceSm,
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search disease, plant, or notes...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _HistoryFilter.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final filter = _HistoryFilter.values[index];
                          return FilterChip(
                            label: Text(
                              filter.label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: _filter == filter
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                            selected: _filter == filter,
                            onSelected: (_) => setState(() => _filter = filter),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: allScans.isEmpty
                    ? _EmptyHistoryState(onStartScan: widget.onStartScan)
                    : filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding:
                                  const EdgeInsets.all(AppConstants.spaceXl),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.filter_list_off_rounded,
                                    size: 44,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'No matching scans',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Try adjusting your search or filter chip.',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppConstants.spaceLg,
                              AppConstants.spaceSm,
                              AppConstants.spaceLg,
                              AppConstants.spaceLg,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final record = filtered[index];
                              return Dismissible(
                                key: ValueKey(record.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: scheme.errorContainer,
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.radiusMd,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                                onDismissed: (_) async {
                                  await _repo.deleteScan(record.id);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Deleted ${record.diseaseInfo.displayName}',
                                      ),
                                    ),
                                  );
                                },
                                child: ScanRecordCard(
                                  record: record,
                                  onBookmarkToggle: () =>
                                      _repo.toggleBookmark(record.id),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ResultsScreen.fromRecord(
                                          record: record,
                                          repository: _repo,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Empty-state panel shown when no scans match the current history view.
class _EmptyHistoryState extends StatelessWidget {
  final VoidCallback? onStartScan;

  /// Creates the empty state with an optional scan action.
  const _EmptyHistoryState({this.onStartScan});

  /// Builds the empty-state message and optional action.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_toggle_off_rounded,
                size: 40,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Text(
              'No saved scans yet',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Scan a tomato leaf to save diagnoses, notes, and recovery status locally on your device.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (onStartScan != null) ...[
              const SizedBox(height: AppConstants.spaceLg),
              SizedBox(
                width: 220,
                child: PrimaryButton(
                  label: 'Scan First Leaf',
                  icon: Icons.camera_alt_rounded,
                  onPressed: onStartScan,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

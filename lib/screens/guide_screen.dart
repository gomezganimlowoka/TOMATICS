import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../models/disease_info.dart';
import '../widgets/status_badge.dart';

/// Material 3 Disease Guide powered directly by [DiseaseCatalog] so all 11
/// detectable tomato conditions stay in sync with the ML model.
class GuideScreen extends StatefulWidget {
  /// Creates the searchable catalog of tomato conditions.
  const GuideScreen({super.key});

  /// Creates state for the guide's text and category filters.
  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

/// Filters catalog entries and owns the guide search controller.
class _GuideScreenState extends State<GuideScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DiseaseCategory? _selectedCategory;

  /// Releases the search controller owned by this screen.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Applies the current category and text filters to the disease catalog.
  List<DiseaseInfo> get _filteredDiseases {
    final query = _searchQuery.trim().toLowerCase();
    return DiseaseCatalog.guideItems.where((d) {
      if (_selectedCategory != null && d.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return d.displayName.toLowerCase().contains(query) ||
          d.pathogen.toLowerCase().contains(query) ||
          d.symptoms.toLowerCase().contains(query);
    }).toList();
  }

  /// Builds the search controls and expandable disease list.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories = DiseaseCategory.values
        .where((c) => c != DiseaseCategory.unknown)
        .toList();
    final diseases = _filteredDiseases;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disease Guide'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceLg,
              AppConstants.spaceXs,
              AppConstants.spaceLg,
              AppConstants.spaceSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Explore all ${DiseaseCatalog.guideItems.length} tomato leaf conditions supported by the on-device AI model.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Search condition or pathogen...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            'All',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: _selectedCategory == null
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                      ),
                      ...categories.map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(
                              category.label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: _selectedCategory == category
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                            selected: _selectedCategory == category,
                            onSelected: (_) => setState(() {
                              _selectedCategory = _selectedCategory == category
                                  ? null
                                  : category;
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: diseases.isEmpty
                ? Center(
                    child: Text(
                      'No matching conditions found',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceLg,
                      AppConstants.spaceSm,
                      AppConstants.spaceLg,
                      AppConstants.spaceLg,
                    ),
                    itemCount: diseases.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _DiseaseCard(disease: diseases[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Expandable summary card for one disease guide entry.
class _DiseaseCard extends StatefulWidget {
  final DiseaseInfo disease;

  /// Creates a card for [disease].
  const _DiseaseCard({required this.disease});

  /// Creates state that tracks whether the disease details are expanded.
  @override
  State<_DiseaseCard> createState() => _DiseaseCardState();
}

/// Tracks and renders the expanded details of a disease card.
class _DiseaseCardState extends State<_DiseaseCard> {
  bool _expanded = false;

  /// Builds the summary row and optional care information.
  @override
  Widget build(BuildContext context) {
    final d = widget.disease;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: d.isHealthy
                          ? scheme.primaryContainer
                          : scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      d.icon,
                      size: 22,
                      color: d.isHealthy
                          ? scheme.onPrimaryContainer
                          : scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.displayName,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${d.category.label} • ${d.pathogen}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge.severity(d.severity),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: _expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  _infoBlock(context, 'Symptoms', d.symptoms),
                  const SizedBox(height: 12),
                  _infoBlock(context, 'Cause', d.cause),
                  const SizedBox(height: 12),
                  _infoBlock(context, 'Management', d.management),
                  const SizedBox(height: 12),
                  _infoBlock(context, 'Prevention', d.prevention),
                ],
              ),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  /// Builds one labeled paragraph in the expanded disease details.
  Widget _infoBlock(BuildContext context, String label, String text) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.primary,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 4),
        Text(text, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

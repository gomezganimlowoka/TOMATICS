import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../models/disease_info.dart';
import '../models/prediction_result.dart';
import '../models/scan_record.dart';
import '../repositories/scan_repository.dart';
import '../widgets/app_buttons.dart';
import '../widgets/section_card.dart';
import '../widgets/status_badge.dart';

/// Displays the AI diagnosis, confidence breakdown, disease guidance, and
/// locally saved plant tag / notes for either a persisted [ScanRecord] or a
/// fresh unsaved scan.
class ResultsScreen extends StatefulWidget {
  final ScanRecord? record;
  final File? image;
  final List<PredictionResult>? results;
  final String? initialPlantName;
  final ScanRepository? repository;

  /// Creates results for a scan that has already been saved locally.
  const ResultsScreen.fromRecord({
    super.key,
    required ScanRecord this.record,
    this.repository,
  })  : image = null,
        results = null,
        initialPlantName = null;

  /// Creates results for a temporary scan that can be saved later.
  const ResultsScreen.unsaved({
    super.key,
    required File this.image,
    required List<PredictionResult> this.results,
    this.initialPlantName,
    this.repository,
  }) : record = null;

  /// Creates state for the scan's editable and saved details.
  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

/// Handles scan actions and renders diagnosis details for saved or new scans.
class _ResultsScreenState extends State<ResultsScreen> {
  ScanRecord? _savedRecord;
  bool _saving = false;

  /// The supplied scan repository or its app-wide instance.
  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;

  /// Initializes the local copy of any saved scan record.
  @override
  void initState() {
    super.initState();
    _savedRecord = widget.record;
  }

  /// Returns predictions from the saved record or the temporary scan.
  List<PredictionResult> get _predictions =>
      _savedRecord?.predictions ?? widget.results ?? const [];

  /// Returns the stored image path or the selected temporary image path.
  String? get _imagePath => _savedRecord?.imagePath ?? widget.image?.path;

  /// Persists an unsaved scan and updates the result view to saved state.
  Future<void> _saveCurrentScan() async {
    if (_savedRecord != null || widget.image == null || _saving) return;
    setState(() => _saving = true);
    try {
      final saved = await _repo.saveScan(
        imageFile: widget.image!,
        predictions: _predictions,
        plantName: widget.initialPlantName,
      );
      if (!mounted) return;
      setState(() => _savedRecord = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scan saved to local history')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Toggles the saved scan's bookmark status.
  Future<void> _toggleBookmark() async {
    final record = _savedRecord;
    if (record == null) return;
    final updated = await _repo.updateScanDetails(
      id: record.id,
      isBookmarked: !record.isBookmarked,
    );
    if (mounted) setState(() => _savedRecord = updated);
  }

  /// Toggles whether the grower has resolved the scan's issue.
  Future<void> _toggleResolved() async {
    final record = _savedRecord;
    if (record == null) return;
    final updated = await _repo.updateScanDetails(
      id: record.id,
      isResolved: !record.isResolved,
    );
    if (mounted) setState(() => _savedRecord = updated);
  }

  /// Edits plant and field notes for a saved scan.
  Future<void> _editMetadata() async {
    final record = _savedRecord;
    if (record == null) return;

    final plantController = TextEditingController(text: record.plantName ?? '');
    final notesController = TextEditingController(text: record.notes ?? '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottomInset + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit Scan Details',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: plantController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Plant / Plot label',
                  hintText: 'e.g. Greenhouse Row 2',
                  prefixIcon: Icon(Icons.yard_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Field notes & treatments',
                  hintText: 'e.g. Pruned lower leaves and applied copper spray',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Save Changes',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
            ],
          ),
        );
      },
    );

    if (saved == true && mounted) {
      final updated = await _repo.updateScanDetails(
        id: record.id,
        plantName: plantController.text,
        notes: notesController.text,
      );
      if (mounted) {
        setState(() => _savedRecord = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Scan notes updated')),
        );
      }
    }

    plantController.dispose();
    notesController.dispose();
  }

  /// Confirms deletion and removes the scan and its local image.
  Future<void> _confirmDelete() async {
    final record = _savedRecord;
    if (record == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete scan?'),
        content: const Text(
          'This removes the diagnosis record and its saved photo from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _repo.deleteScan(record.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scan deleted from history')),
      );
    }
  }

  /// Builds the diagnosis, care guidance, metadata, and scan actions.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final predictions = _predictions;
    final top = predictions.isNotEmpty
        ? predictions.first
        : const PredictionResult(label: 'Unknown', confidence: 0.0);
    final info = DiseaseCatalog.byLabel(top.label);
    final isLowConfidence =
        info.isUnknown || top.confidence < AppConstants.confidenceThreshold;
    final warningColor =
        AppColors.statusColor(AppColors.warning, theme.brightness);
    final successColor =
        AppColors.statusColor(AppColors.success, theme.brightness);

    final saved = _savedRecord;
    final plantLabel = saved?.plantName ?? widget.initialPlantName;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnosis'),
        actions: [
          if (saved != null) ...[
            IconButton(
              tooltip: saved.isBookmarked ? 'Remove bookmark' : 'Bookmark scan',
              onPressed: _toggleBookmark,
              icon: Icon(
                saved.isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: saved.isBookmarked ? scheme.secondary : null,
              ),
            ),
            IconButton(
              tooltip: 'Edit plant label & notes',
              onPressed: _editMetadata,
              icon: const Icon(Icons.edit_note_rounded),
            ),
            IconButton(
              tooltip: 'Delete scan',
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ] else
            TextButton.icon(
              onPressed: _saving ? null : _saveCurrentScan,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Save'),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceSm,
            AppConstants.spaceLg,
            AppConstants.spaceXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroLeafImage(imagePath: _imagePath, icon: info.icon),
              const SizedBox(height: AppConstants.spaceMd),
              if (saved != null ||
                  (plantLabel != null && plantLabel.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (saved != null)
                        Chip(
                          backgroundColor: scheme.primaryContainer,
                          avatar: Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: scheme.onPrimaryContainer,
                          ),
                          label: Text(
                            DateFormat('MMM d, y • HH:mm')
                                .format(saved.createdAt),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (plantLabel != null && plantLabel.isNotEmpty)
                        Chip(
                          avatar: const Icon(Icons.yard_outlined, size: 16),
                          label: Text(plantLabel),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(info.displayName,
                            style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 2),
                        Text(
                          '${info.category.label} • ${info.pathogen}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge.confidence(top.confidence),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 36,
                    child: StatusBadge.severity(info.severity),
                  ),
                  if (saved != null && !info.isHealthy && !info.isUnknown) ...[
                    const Spacer(),
                    SizedBox(
                      height: 36,
                      child: FilterChip(
                        selected: saved.isResolved,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(
                          saved.isResolved
                              ? 'Marked Resolved'
                              : 'Mark Resolved',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: saved.isResolved
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        avatar: Icon(
                          saved.isResolved
                              ? Icons.task_alt_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 16,
                          color: saved.isResolved
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                        onSelected: (_) => _toggleResolved(),
                      ),
                    ),
                  ],
                ],
              ),
              if (isLowConfidence) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: warningColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                    border: Border.all(
                      color: warningColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: warningColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          info.isUnknown
                              ? 'The model could not confidently recognize a tomato leaf condition. Try retaking the photo in bright daylight.'
                              : 'Confidence is below ${(AppConstants.confidenceThreshold * 100).toInt()}%. Try a closer, sharper photo for higher certainty.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (saved != null) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Card(
                  color: scheme.surfaceContainerLow,
                  child: ListTile(
                    leading: Icon(Icons.notes_rounded, color: scheme.primary),
                    title: Text(
                      saved.notes != null && saved.notes!.isNotEmpty
                          ? saved.notes!
                          : 'Add field notes or treatment log',
                      style: saved.notes != null && saved.notes!.isNotEmpty
                          ? theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurface,
                            )
                          : theme.textTheme.bodyMedium,
                    ),
                    trailing: TextButton(
                      onPressed: _editMetadata,
                      child: Text(
                        saved.notes != null && saved.notes!.isNotEmpty
                            ? 'Edit'
                            : 'Add',
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spaceLg),
              if (!info.isHealthy) ...[
                SectionCard(
                  title: 'Symptoms',
                  icon: Icons.visibility_rounded,
                  content: info.symptoms,
                ),
                SectionCard(
                  title: 'Cause',
                  icon: Icons.biotech_rounded,
                  content: info.cause,
                ),
                SectionCard(
                  title: 'Management',
                  icon: Icons.medical_services_rounded,
                  content: info.management,
                ),
                SectionCard(
                  title: 'Prevention',
                  icon: Icons.shield_outlined,
                  content: info.prevention,
                ),
              ] else ...[
                SectionCard(
                  title: 'Leaf Observation',
                  icon: Icons.check_circle_rounded,
                  accentColor: successColor,
                  content: info.symptoms,
                ),
                SectionCard(
                  title: 'Recommended Upkeep',
                  icon: Icons.eco_rounded,
                  accentColor: successColor,
                  content: info.management,
                ),
                SectionCard(
                  title: 'Prevention',
                  icon: Icons.shield_outlined,
                  accentColor: successColor,
                  content: info.prevention,
                ),
              ],
              if (predictions.length > 1) ...[
                const SizedBox(height: AppConstants.spaceSm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MODEL CONFIDENCE BREAKDOWN',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.primary,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...predictions.take(4).map((p) {
                          final altInfo = DiseaseCatalog.byLabel(p.label);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        altInfo.displayName,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(color: scheme.onSurface),
                                      ),
                                    ),
                                    Text(
                                      '${(p.confidence * 100).toStringAsFixed(1)}%',
                                      style: theme.textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: p.confidence.clamp(0.0, 1.0),
                                    minHeight: 6,
                                    backgroundColor:
                                        scheme.surfaceContainerHigh,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spaceLg),
              if (saved == null) ...[
                PrimaryButton(
                  label: 'Save to Local History',
                  icon: Icons.bookmark_add_rounded,
                  loading: _saving,
                  onPressed: _saveCurrentScan,
                ),
                const SizedBox(height: 12),
              ],
              SecondaryButton(
                label: 'Back',
                icon: Icons.arrow_back_rounded,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Displays the leaf photo at the top of the diagnosis result.
class _HeroLeafImage extends StatelessWidget {
  final String? imagePath;
  final IconData icon;

  /// Creates an image preview with a disease icon fallback.
  const _HeroLeafImage({required this.imagePath, required this.icon});

  /// Builds the saved image or placeholder preview.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final path = imagePath;
    final file = path != null && path.isNotEmpty ? File(path) : null;
    final exists = file != null && file.existsSync();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      child: Container(
        width: double.infinity,
        height: 220,
        color: scheme.surfaceContainer,
        child: exists
            ? Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _MissingImagePlaceholder(icon: icon),
              )
            : _MissingImagePlaceholder(icon: icon),
      ),
    );
  }
}

/// Fallback shown when the scan image is missing or cannot be decoded.
class _MissingImagePlaceholder extends StatelessWidget {
  final IconData icon;

  /// Creates the fallback with the icon for the diagnosed condition.
  const _MissingImagePlaceholder({required this.icon});

  /// Builds the unavailable-image message.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: scheme.primary),
          const SizedBox(height: 6),
          Text(
            'Image preview unavailable',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

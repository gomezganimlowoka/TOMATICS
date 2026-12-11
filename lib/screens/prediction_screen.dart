import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants/app_constants.dart';
import '../models/prediction_result.dart';
import '../repositories/scan_repository.dart';
import '../services/tflite_service.dart';
import '../widgets/app_buttons.dart';
import 'results_screen.dart';

/// Lets the user capture a leaf photo with the camera or pick one from the
/// gallery, optionally tag a plant/plot, and run on-device TFLite inference.
class PredictionScreen extends StatefulWidget {
  final ScanRepository? repository;
  final VoidCallback? onNavigateToHistory;

  /// Creates the scanner with optional repository and history navigation.
  const PredictionScreen({
    super.key,
    this.repository,
    this.onNavigateToHistory,
  });

  /// Creates state for image selection and inference.
  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

/// Coordinates photo selection, model inference, and result navigation.
class _PredictionScreenState extends State<PredictionScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _plantController = TextEditingController();

  File? _selectedImage;
  bool _isAnalyzing = false;
  String? _error;

  /// The supplied scan repository or its app-wide instance.
  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;

  /// Releases the plant-name controller when leaving the scanner.
  @override
  void dispose() {
    _plantController.dispose();
    super.dispose();
  }

  /// Requests a photo from [source] and records any access error for the UI.
  Future<void> _pickImage(ImageSource source) async {
    setState(() => _error = null);
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 90,
      );
      if (picked != null && mounted) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Could not access ${source == ImageSource.camera ? 'camera' : 'gallery'}. '
            'Check app permissions in your device settings.';
      });
    }
  }

  /// Shows the camera/gallery chooser unless analysis is already running.
  Future<void> _showSourceSheet() async {
    if (_isAnalyzing) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded),
                  title: const Text('Take a photo'),
                  subtitle: const Text('Use camera to scan a tomato leaf'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded),
                  title: const Text('Choose from gallery'),
                  subtitle: const Text('Pick an existing photo from device'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Runs on-device inference and opens a saved or temporary result view.
  Future<void> _analyze() async {
    final image = _selectedImage;
    if (image == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isAnalyzing = true;
      _error = null;
    });

    try {
      final List<PredictionResult> results =
          await TfliteService.instance.classifyImage(image);

      if (!mounted) return;

      if (results.isEmpty) {
        setState(() {
          _isAnalyzing = false;
          _error =
              'No result returned. Try a clearer, well-lit photo of a single leaf.';
        });
        return;
      }

      final plantName = _plantController.text.trim();

      if (_repo.autoSaveScans) {
        final saved = await _repo.saveScan(
          imageFile: image,
          predictions: results,
          plantName: plantName.isEmpty ? null : plantName,
        );
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ResultsScreen.fromRecord(
              record: saved,
              repository: _repo,
            ),
          ),
        );
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ResultsScreen.unsaved(
              image: image,
              results: results,
              initialPlantName: plantName.isEmpty ? null : plantName,
              repository: _repo,
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Something went wrong while analyzing the image. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  /// Builds photo controls, plant metadata, and the analysis action.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Leaf'),
        actions: [
          if (_selectedImage != null && !_isAnalyzing)
            IconButton(
              tooltip: 'Clear selected photo',
              onPressed: () => setState(() {
                _selectedImage = null;
                _error = null;
              }),
              icon: const Icon(Icons.close_rounded),
            ),
          if (widget.onNavigateToHistory != null)
            IconButton(
              tooltip: 'Scan history',
              onPressed: widget.onNavigateToHistory,
              icon: const Icon(Icons.history_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppConstants.spaceLg * 2)
                      .clamp(0, double.infinity),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Semantics(
                          button: _selectedImage == null,
                          label: _selectedImage == null
                              ? 'Select tomato leaf image'
                              : 'Selected tomato leaf preview',
                          child: InkWell(
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusLg),
                            onTap: _selectedImage == null
                                ? _showSourceSheet
                                : null,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 240),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusLg,
                                ),
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _selectedImage != null
                                  ? Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Image.file(
                                          _selectedImage!,
                                          fit: BoxFit.cover,
                                        ),
                                        Positioned(
                                          right: 12,
                                          bottom: 12,
                                          child: FilledButton.tonalIcon(
                                            onPressed: _isAnalyzing
                                                ? null
                                                : _showSourceSheet,
                                            icon: const Icon(
                                              Icons.swap_horiz_rounded,
                                              size: 18,
                                            ),
                                            label: const Text('Change'),
                                          ),
                                        ),
                                      ],
                                    )
                                  : const _EmptyImageState(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextField(
                        controller: _plantController,
                        enabled: !_isAnalyzing,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Plant or plot label (optional)',
                          hintText: 'e.g. Greenhouse Row 2, Bed A',
                          prefixIcon: Icon(Icons.yard_outlined),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppConstants.spaceMd),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          decoration: BoxDecoration(
                            color: scheme.errorContainer,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusMd),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: scheme.onErrorContainer,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: 'Take leaf photo with camera',
                              child: SecondaryButton(
                                label: 'Camera',
                                icon: Icons.camera_alt_rounded,
                                onPressed: _isAnalyzing
                                    ? null
                                    : () => _pickImage(ImageSource.camera),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceMd),
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: 'Choose leaf photo from gallery',
                              child: SecondaryButton(
                                label: 'Gallery',
                                icon: Icons.photo_library_rounded,
                                onPressed: _isAnalyzing
                                    ? null
                                    : () => _pickImage(ImageSource.gallery),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      PrimaryButton(
                        label: _isAnalyzing ? 'Analyzing...' : 'Analyze Leaf',
                        icon: Icons.biotech_rounded,
                        loading: _isAnalyzing,
                        onPressed: _selectedImage == null ? null : _analyze,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Placeholder shown until the user chooses or captures a leaf photo.
class _EmptyImageState extends StatelessWidget {
  /// Creates the scanner's unselected-image placeholder.
  const _EmptyImageState();

  /// Builds the prompt to select a photo.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add_a_photo_rounded,
                size: 36,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Text(
              'No leaf photo selected',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Tap here or choose Camera / Gallery below',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

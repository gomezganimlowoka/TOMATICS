import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_text_styles.dart';
import '../models/prediction_result.dart';
import '../services/tflite_service.dart';
import '../widgets/app_buttons.dart';
import 'results_screen.dart';

/// Lets the user capture a photo with the camera or pick one from the
/// gallery, preview it, then run it through the on-device TFLite model.
class PredictionScreen extends StatefulWidget {
  const PredictionScreen({super.key});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  bool _isAnalyzing = false;
  String? _error;

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _error = null);
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 90,
      );
      if (picked != null) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      setState(() => _error = 'Could not access ${source == ImageSource.camera ? 'camera' : 'gallery'}. '
          'Check app permissions in your device settings.');
    }
  }

  Future<void> _analyze() async {
    if (_selectedImage == null) return;
    setState(() {
      _isAnalyzing = true;
      _error = null;
    });

    try {
      final List<PredictionResult> results =
          await TfliteService.instance.classifyImage(_selectedImage!);

      if (!mounted) return;

      if (results.isEmpty) {
        setState(() {
          _isAnalyzing = false;
          _error = 'No result returned. Try a clearer, well-lit photo of a single leaf.';
        });
        return;
      }

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultsScreen(image: _selectedImage!, results: results),
        ),
      );
    } catch (e) {
      setState(() => _error = 'Something went wrong while analyzing the image. Please try again.');
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prediction')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.divider),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _selectedImage != null
                      ? Image.file(_selectedImage!, fit: BoxFit.cover, width: double.infinity)
                      : _EmptyImageState(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  ),
                  child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error)),
                ),
              ],
              const SizedBox(height: AppConstants.spaceLg),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Camera',
                      icon: Icons.camera_alt_rounded,
                      onPressed: _isAnalyzing ? null : () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Gallery',
                      icon: Icons.photo_library_rounded,
                      onPressed: _isAnalyzing ? null : () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceMd),
              PrimaryButton(
                label: 'Analyze Leaf',
                icon: Icons.search_rounded,
                loading: _isAnalyzing,
                onPressed: _selectedImage == null ? null : _analyze,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyImageState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.image_search_rounded, size: 56, color: AppColors.textSecondary),
          const SizedBox(height: AppConstants.spaceSm),
          Text('No image selected', style: AppTextStyles.bodyMedium),
          const SizedBox(height: 4),
          Text('Take a photo or choose one below', style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

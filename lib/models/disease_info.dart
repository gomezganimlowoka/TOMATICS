import 'package:flutter/material.dart';

/// Broad pathogen or health classification used for Guide filtering and badges.
enum DiseaseCategory {
  fungal('Fungal'),
  bacterial('Bacterial'),
  viral('Viral'),
  pest('Pest'),
  healthy('Healthy'),
  unknown('Unclassified');

  final String label;

  /// Creates a disease category with its user-facing label.
  const DiseaseCategory(this.label);
}

/// Action urgency shown on diagnosis and guide cards.
enum DiseaseSeverity {
  none('No risk'),
  low('Low risk'),
  moderate('Moderate'),
  high('High risk');

  final String label;

  /// Creates a severity level with its display label.
  const DiseaseSeverity(this.label);
}

/// Structured info shown on the Results, Guide, and History screens for each
/// model output class.
class DiseaseInfo {
  final String label; // must match a line in assets/models/labels.txt
  final List<String> aliases;
  final String displayName;
  final String pathogen;
  final DiseaseCategory category;
  final DiseaseSeverity severity;
  final IconData icon;
  final bool isHealthy;
  final bool isUnknown;
  final String symptoms;
  final String cause;
  final String management;
  final String prevention;

  /// Creates the information shown for one model classification.
  const DiseaseInfo({
    required this.label,
    this.aliases = const [],
    required this.displayName,
    required this.pathogen,
    required this.category,
    required this.severity,
    required this.icon,
    required this.symptoms,
    required this.cause,
    required this.management,
    required this.prevention,
    this.isHealthy = false,
    this.isUnknown = false,
  });
}

/// Reference data for all 12 classes in `assets/models/labels.txt`.
class DiseaseCatalog {
  DiseaseCatalog._();

  static const List<DiseaseInfo> all = [
    DiseaseInfo(
      label: 'Bacterial spot',
      aliases: ['Tomato___Bacterial_spot'],
      displayName: 'Bacterial Spot',
      pathogen: 'Xanthomonas spp.',
      category: DiseaseCategory.bacterial,
      severity: DiseaseSeverity.moderate,
      icon: Icons.scatter_plot_outlined,
      symptoms:
          'Small, water-soaked spots on leaves that turn dark brown with a yellow halo. '
          'Spots may also appear on stems and fruit, sometimes turning scabby.',
      cause:
          'Caused by Xanthomonas bacteria, spread by splashing rain, overhead irrigation, '
          'and contaminated tools or seed.',
      management:
          'Remove and destroy infected leaves, avoid overhead watering, and apply a '
          'copper-based bactericide early in the season.',
      prevention:
          'Use certified disease-free seed, disinfect pruning tools between plants, '
          'and rotate away from solanaceous crops for 2–3 years.',
    ),
    DiseaseInfo(
      label: 'Early blight',
      aliases: ['Tomato___Early_blight'],
      displayName: 'Early Blight',
      pathogen: 'Alternaria solani',
      category: DiseaseCategory.fungal,
      severity: DiseaseSeverity.moderate,
      icon: Icons.spa_outlined,
      symptoms:
          'Dark brown spots with concentric rings (target-like) on older, lower leaves first, '
          'often surrounded by yellowing tissue.',
      cause:
          'Caused by the fungus Alternaria solani, favored by warm, humid weather and '
          'stressed or nutrient-poor plants.',
      management:
          'Prune lower infected leaves for airflow, mulch to stop soil splash, and apply '
          'a labeled fungicide such as chlorothalonil or copper at first spotting.',
      prevention:
          'Space plants generously, water at the base in the morning, maintain steady '
          'potassium and nitrogen nutrition, and rotate crops yearly.',
    ),
    DiseaseInfo(
      label: 'Late blight',
      aliases: ['Tomato___Late_blight'],
      displayName: 'Late Blight',
      pathogen: 'Phytophthora infestans',
      category: DiseaseCategory.fungal,
      severity: DiseaseSeverity.high,
      icon: Icons.water_drop_outlined,
      symptoms:
          'Large, irregular greasy-looking gray-green patches on leaves that quickly turn brown; '
          'white fuzzy growth may appear on the underside in humid conditions.',
      cause:
          'Caused by the oomycete Phytophthora infestans; spreads rapidly in cool, wet weather '
          'and can destroy plants within days.',
      management:
          'Remove and bag heavily infected plants immediately, keep foliage dry, and apply '
          'a protectant or systemic oomycete fungicide promptly.',
      prevention:
          'Plant resistant cultivars, avoid overhead watering, ensure wide spacing for '
          'rapid drying, and eliminate volunteer tomato or potato plants.',
    ),
    DiseaseInfo(
      label: 'Leaf Mold',
      aliases: ['Tomato___Leaf_Mold'],
      displayName: 'Leaf Mold',
      pathogen: 'Passalora fulva',
      category: DiseaseCategory.fungal,
      severity: DiseaseSeverity.moderate,
      icon: Icons.grain_outlined,
      symptoms:
          'Pale green or yellow patches on the upper leaf surface with olive-green to grayish '
          'velvety mold visible on the underside.',
      cause:
          'Caused by the fungus Passalora fulva, thriving in high humidity (>85%) and poor '
          'ventilation, especially in greenhouses.',
      management:
          'Increase airflow, reduce greenhouse humidity, remove affected lower leaves, and '
          'apply a fungicide labeled for leaf mold if conditions persist.',
      prevention:
          'Ventilate tunnels early in the day, avoid crowding plants, water at soil level, '
          'and choose resistant varieties.',
    ),
    DiseaseInfo(
      label: 'Septoria leaf spot',
      aliases: ['Tomato___Septoria_leaf_spot'],
      displayName: 'Septoria Leaf Spot',
      pathogen: 'Septoria lycopersici',
      category: DiseaseCategory.fungal,
      severity: DiseaseSeverity.moderate,
      icon: Icons.blur_circular_outlined,
      symptoms:
          'Numerous small, circular spots with dark borders and light gray or tan centers, '
          'usually starting on lower leaves and progressing upward.',
      cause:
          'Caused by the fungus Septoria lycopersici, spread by splashing water and surviving '
          'on infected crop debris.',
      management:
          'Strip infected lower foliage, mulch soil to block splash, water only at the base, '
          'and use a protectant fungicide rotation if spread continues.',
      prevention:
          'Remove all tomato debris after harvest, control nightshade weeds, stake plants '
          'off the ground, and rotate beds annually.',
    ),
    DiseaseInfo(
      label: 'Spider_mites Two-spotted_spider_mite',
      aliases: [
        'Tomato___Spider_mites Two-spotted_spider_mite',
        'Spider mites'
      ],
      displayName: 'Two-Spotted Spider Mite',
      pathogen: 'Tetranychus urticae',
      category: DiseaseCategory.pest,
      severity: DiseaseSeverity.moderate,
      icon: Icons.pest_control_outlined,
      symptoms:
          'Fine yellow stippling or speckling on leaves, fine silk webbing on undersides, '
          'and bronzed, dry leaves under heavy infestation.',
      cause:
          'Caused by Tetranychus urticae mites, which multiply rapidly in hot, dry, dusty '
          'conditions.',
      management:
          'Rinse undersides of leaves with a firm water spray, apply insecticidal soap or '
          'horticultural oil, or release predatory mites.',
      prevention:
          'Keep plants well hydrated to avoid drought stress, reduce dust near beds, and '
          'inspect leaf undersides weekly during hot weather.',
    ),
    DiseaseInfo(
      label: 'Target Spot',
      aliases: ['Tomato___Target_Spot'],
      displayName: 'Target Spot',
      pathogen: 'Corynespora cassiicola',
      category: DiseaseCategory.fungal,
      severity: DiseaseSeverity.moderate,
      icon: Icons.gps_fixed_outlined,
      symptoms:
          'Brown lesions with concentric target rings appearing on leaves, stems, and fruit, '
          'often beginning on older shaded foliage.',
      cause:
          'Caused by the fungus Corynespora cassiicola, favored by warm temperatures and '
          'prolonged leaf wetness.',
      management:
          'Prune crowded suckers for airflow, avoid overhead irrigation, remove fallen '
          'leaves, and apply a labeled fungicide at early symptom onset.',
      prevention:
          'Maintain wide plant spacing, water early so leaves dry quickly, and clear '
          'post-harvest debris thoroughly.',
    ),
    DiseaseInfo(
      label: 'Yellow Leaf Curl Virus',
      aliases: ['Tomato___Tomato_Yellow_Leaf_Curl_Virus'],
      displayName: 'Yellow Leaf Curl Virus',
      pathogen: 'TYLCV (Begomovirus)',
      category: DiseaseCategory.viral,
      severity: DiseaseSeverity.high,
      icon: Icons.energy_savings_leaf_outlined,
      symptoms:
          'Upward cupping and yellowing of leaf edges, stunted bush-like growth, and reduced '
          'flower and fruit set; new leaves appear small and crumpled.',
      cause:
          'A begomovirus transmitted primarily by the silverleaf whitefly (Bemisia tabaci).',
      management:
          'No chemical cure exists for infected plants — rogue and bag severely infected '
          'plants early and suppress whiteflies with yellow sticky traps or insecticidal soap.',
      prevention:
          'Plant TYLCV-resistant varieties, use fine insect netting on nurseries, and '
          'control weed hosts around the plot.',
    ),
    DiseaseInfo(
      label: 'mosaic virus',
      aliases: ['Tomato___Tomato_mosaic_virus', 'Tomato mosaic virus'],
      displayName: 'Tomato Mosaic Virus',
      pathogen: 'ToMV (Tobamovirus)',
      category: DiseaseCategory.viral,
      severity: DiseaseSeverity.high,
      icon: Icons.grid_view_outlined,
      symptoms:
          'Mottled light and dark green mosaic patterns on leaves, fern-like narrowing or '
          'distortion, and reduced plant vigor.',
      cause:
          'Caused by Tomato mosaic virus, spread easily by hands, tools, clothing, and '
          'infected seed.',
      management:
          'Remove and destroy infected plants without composting, wash hands with soap, and '
          'disinfect tools using 10% skim-milk or diluted bleach solution.',
      prevention:
          'Source virus-indexed seed, sanitize stakes and trellises, and avoid tobacco '
          'products before handling tomato foliage.',
    ),
    DiseaseInfo(
      label: 'powdery mildew',
      aliases: ['Tomato___Powdery_mildew', 'Powdery Mildew'],
      displayName: 'Powdery Mildew',
      pathogen: 'Oidium neolycopersici / Leveillula taurica',
      category: DiseaseCategory.fungal,
      severity: DiseaseSeverity.moderate,
      icon: Icons.blur_on_outlined,
      symptoms:
          'White, powdery, flour-like patches on upper leaf surfaces that gradually spread '
          'across the canopy and cause leaves to yellow and drop.',
      cause:
          'Caused by powdery mildew fungi favored by moderate temperatures, high relative '
          'humidity, and shaded dense canopies.',
      management:
          'Remove heavily coated leaves, improve light penetration and airflow, and apply '
          'wettable sulfur, potassium bicarbonate, or a labeled fungicide.',
      prevention:
          'Avoid excess nitrogen fertilization, prune suckers to keep canopies open, and '
          'monitor greenhouse humidity.',
    ),
    DiseaseInfo(
      label: 'healthy',
      aliases: ['Tomato___healthy', 'Healthy Leaf', 'Healthy Plant'],
      displayName: 'Healthy Leaf',
      pathogen: 'None detected',
      category: DiseaseCategory.healthy,
      severity: DiseaseSeverity.none,
      icon: Icons.check_circle_outline_rounded,
      isHealthy: true,
      symptoms:
          'Uniform vibrant green color with no visible spots, lesions, curling, webbing, '
          'or powdery coating.',
      cause: 'No disease or pest damage detected on the scanned leaf.',
      management:
          'Continue steady root-zone watering and inspect lower leaves weekly to catch early '
          'changes promptly.',
      prevention:
          'Maintain balanced fertilization, mulch beds to prevent soil splash, and keep '
          'good airflow between plants.',
    ),
    DiseaseInfo(
      label: 'Unknown',
      aliases: [],
      displayName: 'Unrecognized Leaf / Image',
      pathogen: 'Uncertain',
      category: DiseaseCategory.unknown,
      severity: DiseaseSeverity.low,
      icon: Icons.help_outline_rounded,
      isUnknown: true,
      symptoms:
          'The image does not closely match any of the known tomato leaf classes in the '
          'model (blurry photo, non-leaf background, or unfamiliar condition).',
      cause:
          'Low visual match to trained tomato leaf patterns — often caused by shadows, '
          'cluttered backgrounds, or out-of-focus shots.',
      management:
          'Retake the photo in bright natural daylight against a plain background with a '
          'single tomato leaf filling most of the frame.',
      prevention:
          'If symptoms persist on the plant, capture a sharp close-up and consult a local '
          'agricultural extension officer.',
    ),
  ];

  /// Diseases shown in the educational Disease Guide (excludes the `Unknown` fallback class).
  /// Returns catalog entries suitable for the educational guide.
  static List<DiseaseInfo> get guideItems =>
      all.where((d) => !d.isUnknown).toList(growable: false);

  /// Normalizes labels so spaces and underscores compare consistently.
  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'[\s_]+'), ' ');

  /// Looks up disease info by raw model label or known alias.
  static DiseaseInfo byLabel(String label) {
    final normalized = _normalize(label);
    for (final info in all) {
      if (_normalize(info.label) == normalized) return info;
      for (final alias in info.aliases) {
        if (_normalize(alias) == normalized) return info;
      }
    }
    return DiseaseInfo(
      label: label,
      displayName: label.replaceAll('_', ' ').replaceAll('Tomato___', ''),
      pathogen: 'Unknown',
      category: DiseaseCategory.unknown,
      severity: DiseaseSeverity.low,
      icon: Icons.help_outline_rounded,
      isUnknown: true,
      symptoms: 'No detailed information available for this class yet.',
      cause: 'Unknown.',
      management:
          'Consider retaking the photo or consulting a local agricultural extension officer.',
      prevention:
          'Monitor plant health regularly and keep foliage clean and dry.',
    );
  }
}

/// Structured info shown on the Results screen for a predicted class.
class DiseaseInfo {
  final String label; // must match a line in assets/models/labels.txt
  final String displayName;
  final bool isHealthy;
  final String symptoms;
  final String cause;
  final String management;

  const DiseaseInfo({
    required this.label,
    required this.displayName,
    required this.symptoms,
    required this.cause,
    required this.management,
    this.isHealthy = false,
  });
}

/// Reference data for the 10 classes the MobileNetV2 model is trained on.
///
/// IMPORTANT: `label` values must exactly match the strings in
/// assets/models/labels.txt, in whatever order your model was trained with.
/// Edit this list to match your actual class set/order.
class DiseaseCatalog {
  DiseaseCatalog._();

  static const List<DiseaseInfo> all = [
    DiseaseInfo(
      label: 'Tomato___Bacterial_spot',
      displayName: 'Bacterial Spot',
      symptoms:
          'Small, water-soaked spots on leaves that turn dark brown with a yellow halo. '
          'Spots may also appear on stems and fruit, sometimes merging into larger lesions.',
      cause:
          'Caused by Xanthomonas bacteria, spread by splashing rain, overhead irrigation, '
          'and contaminated tools or seed.',
      management:
          'Remove and destroy infected leaves, avoid overhead watering, rotate crops yearly, '
          'and apply a copper-based bactericide early in the season.',
    ),
    DiseaseInfo(
      label: 'Tomato___Early_blight',
      displayName: 'Early Blight',
      symptoms:
          'Dark brown spots with concentric rings (target-like) on older, lower leaves first, '
          'often surrounded by yellowing tissue.',
      cause:
          'Caused by the fungus Alternaria solani, favored by warm, humid weather and '
          'stressed or nutrient-poor plants.',
      management:
          'Prune lower leaves for airflow, mulch to prevent soil splash, rotate crops, and '
          'apply a fungicide such as chlorothalonil or copper at first sign of spotting.',
    ),
    DiseaseInfo(
      label: 'Tomato___Late_blight',
      displayName: 'Late Blight',
      symptoms:
          'Large, irregular greasy-looking gray-green patches on leaves that quickly turn brown; '
          'white fuzzy growth may appear on the underside in humid conditions.',
      cause:
          'Caused by the oomycete Phytophthora infestans, spreads rapidly in cool, wet weather.',
      management:
          'Remove infected plants immediately, avoid overhead irrigation, increase spacing '
          'for airflow, and apply a protectant fungicide before wet weather arrives.',
    ),
    DiseaseInfo(
      label: 'Tomato___Leaf_Mold',
      displayName: 'Leaf Mold',
      symptoms:
          'Pale green or yellow patches on the upper leaf surface with olive-green to grayish '
          'velvety mold visible on the underside.',
      cause:
          'Caused by the fungus Passalora fulva (formerly Fulvia fulva), thrives in high '
          'humidity and poor ventilation, common in greenhouses.',
      management:
          'Improve ventilation, reduce humidity, space plants well, remove affected leaves, '
          'and apply a fungicide labeled for leaf mold if conditions stay humid.',
    ),
    DiseaseInfo(
      label: 'Tomato___Septoria_leaf_spot',
      displayName: 'Septoria Leaf Spot',
      symptoms:
          'Numerous small, circular spots with dark borders and light gray centers, usually '
          'starting on lower leaves and spreading upward.',
      cause:
          'Caused by the fungus Septoria lycopersici, spread by splashing water and favored '
          'by warm, wet conditions.',
      management:
          'Remove infected foliage, mulch soil to reduce splash, water at the base, and use '
          'a fungicide rotation if spread continues.',
    ),
    DiseaseInfo(
      label: 'Tomato___Spider_mites Two-spotted_spider_mite',
      displayName: 'Spider Mite Damage',
      symptoms:
          'Fine yellow stippling or speckling on leaves, sometimes fine webbing on the '
          'underside, leaves may bronze and dry out in heavy infestations.',
      cause:
          'Caused by Tetranychus urticae (two-spotted spider mite), thrives in hot, dry, '
          'dusty conditions.',
      management:
          'Rinse plants with a strong water spray, introduce predatory mites, avoid drought '
          'stress, and use insecticidal soap or miticide if infestation is severe.',
    ),
    DiseaseInfo(
      label: 'Tomato___Target_Spot',
      displayName: 'Target Spot',
      symptoms:
          'Brown lesions with concentric rings similar to early blight, appearing on leaves, '
          'stems and fruit, often starting on older foliage.',
      cause:
          'Caused by the fungus Corynespora cassiicola, favored by warm temperatures and '
          'extended leaf wetness.',
      management:
          'Improve air circulation, avoid overhead watering, remove crop debris after harvest, '
          'and apply a labeled fungicide at early symptom onset.',
    ),
    DiseaseInfo(
      label: 'Tomato___Tomato_Yellow_Leaf_Curl_Virus',
      displayName: 'Yellow Leaf Curl Virus',
      symptoms:
          'Upward curling and yellowing of leaf edges, stunted growth, and reduced fruit set; '
          'younger leaves are often smaller and distorted.',
      cause:
          'A begomovirus transmitted primarily by the silverleaf whitefly (Bemisia tabaci).',
      management:
          'Control whitefly populations with sticky traps or insecticide, remove infected '
          'plants promptly, and use virus-resistant tomato varieties where available.',
    ),
    DiseaseInfo(
      label: 'Tomato___Tomato_mosaic_virus',
      displayName: 'Tomato Mosaic Virus',
      symptoms:
          'Mottled light and dark green patterns on leaves, leaf distortion or fern-like '
          'narrowing, and stunted plant growth.',
      cause:
          'Caused by Tobacco mosaic virus / Tomato mosaic virus, spread by contact, tools, '
          'hands, and infected seed.',
      management:
          'Remove and destroy infected plants, disinfect tools between plants, wash hands '
          'before handling plants, and avoid tobacco product contact with plants.',
    ),
    DiseaseInfo(
      label: 'Tomato___healthy',
      displayName: 'Healthy Plant',
      isHealthy: true,
      symptoms: 'No visible spots, discoloration, curling, or lesions on the leaf.',
      cause: 'N/A — the plant shows no signs of disease or pest damage.',
      management:
          'Keep up consistent watering at the base, monitor weekly for early signs of '
          'stress, and maintain good spacing and airflow to prevent future issues.',
    ),
  ];

  /// Looks up disease info by the raw label returned from the model.
  /// Falls back to an "unknown" placeholder if no match is found so the
  /// Results screen never crashes on an unexpected label.
  static DiseaseInfo byLabel(String label) {
    return all.firstWhere(
      (d) => d.label.toLowerCase() == label.toLowerCase(),
      orElse: () => DiseaseInfo(
        label: label,
        displayName: label.replaceAll('_', ' ').replaceAll('Tomato___', ''),
        symptoms: 'No detailed information available for this class yet.',
        cause: 'Unknown.',
        management:
            'Consider consulting a local agricultural extension officer for a confirmed diagnosis.',
      ),
    );
  }
}

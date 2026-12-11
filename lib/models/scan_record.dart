import '../core/constants/app_constants.dart';
import 'disease_info.dart';
import 'prediction_result.dart';

/// A locally persisted tomato leaf scan with predictions, image path, and
/// grower metadata (plant/plot label, field notes, bookmark, and resolution state).
class ScanRecord {
  final String id;
  final String imagePath;
  final String topLabel;
  final double topConfidence;
  final List<PredictionResult> predictions;
  final String? plantName;
  final String? notes;
  final bool isBookmarked;
  final bool isResolved;
  final String modelVersion;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Creates a saved scan with its prediction, image, and field metadata.
  const ScanRecord({
    required this.id,
    required this.imagePath,
    required this.topLabel,
    required this.topConfidence,
    required this.predictions,
    this.plantName,
    this.notes,
    this.isBookmarked = false,
    this.isResolved = false,
    required this.modelVersion,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Resolves the model's top label to its display and care information.
  DiseaseInfo get diseaseInfo => DiseaseCatalog.byLabel(topLabel);

  /// Indicates whether the top prediction represents a healthy leaf.
  bool get isHealthy => diseaseInfo.isHealthy;

  /// Flags unknown or below-threshold predictions as needing review.
  bool get isUncertain =>
      diseaseInfo.isUnknown || topConfidence < AppConstants.confidenceThreshold;

  /// Copies this record while allowing optional metadata to be cleared.
  ScanRecord copyWith({
    String? id,
    String? imagePath,
    String? topLabel,
    double? topConfidence,
    List<PredictionResult>? predictions,
    String? plantName,
    bool clearPlantName = false,
    String? notes,
    bool clearNotes = false,
    bool? isBookmarked,
    bool? isResolved,
    String? modelVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ScanRecord(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      topLabel: topLabel ?? this.topLabel,
      topConfidence: topConfidence ?? this.topConfidence,
      predictions: predictions ?? this.predictions,
      plantName: clearPlantName ? null : (plantName ?? this.plantName),
      notes: clearNotes ? null : (notes ?? this.notes),
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isResolved: isResolved ?? this.isResolved,
      modelVersion: modelVersion ?? this.modelVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the record into SQLite column values for persistence.
  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'image_path': imagePath,
      'top_label': topLabel,
      'top_confidence': topConfidence,
      'predictions_json': PredictionResult.listToJsonString(predictions),
      'plant_name': plantName,
      'notes': notes,
      'is_bookmarked': isBookmarked ? 1 : 0,
      'is_resolved': isResolved ? 1 : 0,
      'model_version': modelVersion,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Rebuilds a scan record from SQLite values, including legacy defaults.
  factory ScanRecord.fromDbMap(Map<String, Object?> map) {
    final predictionsJson = (map['predictions_json'] as String?) ?? '[]';
    final topLabel = (map['top_label'] as String?) ?? 'Unknown';
    final topConfidence = ((map['top_confidence'] as num?) ?? 0.0).toDouble();
    final parsedPredictions =
        PredictionResult.listFromJsonString(predictionsJson);

    return ScanRecord(
      id: map['id'] as String,
      imagePath: (map['image_path'] as String?) ?? '',
      topLabel: topLabel,
      topConfidence: topConfidence,
      predictions: parsedPredictions.isNotEmpty
          ? parsedPredictions
          : [PredictionResult(label: topLabel, confidence: topConfidence)],
      plantName: map['plant_name'] as String?,
      notes: map['notes'] as String?,
      isBookmarked: ((map['is_bookmarked'] as int?) ?? 0) == 1,
      isResolved: ((map['is_resolved'] as int?) ?? 0) == 1,
      modelVersion:
          (map['model_version'] as String?) ?? AppConstants.modelVersion,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as int?) ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as int?) ?? 0,
      ),
    );
  }
}

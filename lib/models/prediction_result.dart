import 'dart:convert';

/// A single top-N prediction returned by the TFLite model, normalized into
/// a shape the UI can consume and persist locally.
class PredictionResult {
  final String label;
  final double confidence; // 0.0 - 1.0

  /// Creates a normalized prediction label and confidence value.
  const PredictionResult({required this.label, required this.confidence});

  /// Normalizes one result map returned by the on-device model.
  factory PredictionResult.fromMap(Map<dynamic, dynamic> map) {
    final rawLabel = (map['label'] ?? map['Label'] ?? '').toString();
    final rawConfidence = map['confidence'] ?? map['Confidence'] ?? 0.0;
    return PredictionResult(
      label: _cleanLabel(rawLabel),
      confidence: (rawConfidence is num) ? rawConfidence.toDouble() : 0.0,
    );
  }

  /// Encodes this prediction for storage inside a scan record.
  Map<String, dynamic> toJson() => {
        'label': label,
        'confidence': confidence,
      };

  /// Decodes a stored prediction list, returning an empty list if malformed.
  static List<PredictionResult> listFromJsonString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map(PredictionResult.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Serializes prediction results as a JSON list.
  static String listToJsonString(List<PredictionResult> results) {
    return jsonEncode(results.map((r) => r.toJson()).toList());
  }

  /// Some TFLite plugins prefix labels with an index, e.g. "0 healthy".
  static String _cleanLabel(String raw) {
    final match = RegExp(r'^\d+\s+(.*)$').firstMatch(raw.trim());
    return match != null ? match.group(1)! : raw.trim();
  }

  /// Compares predictions by their label and confidence.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PredictionResult &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          confidence == other.confidence;

  /// Combines the label and confidence into a stable value hash.
  @override
  int get hashCode => Object.hash(label, confidence);
}

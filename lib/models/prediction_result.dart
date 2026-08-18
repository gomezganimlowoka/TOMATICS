/// A single top-N prediction returned by the TFLite model, normalized into
/// a shape the UI can consume regardless of the raw plugin output format.
class PredictionResult {
  final String label;
  final double confidence; // 0.0 - 1.0

  const PredictionResult({required this.label, required this.confidence});

  factory PredictionResult.fromMap(Map<dynamic, dynamic> map) {
    final rawLabel = (map['label'] ?? map['Label'] ?? '').toString();
    final rawConfidence = map['confidence'] ?? map['Confidence'] ?? 0.0;
    return PredictionResult(
      label: _cleanLabel(rawLabel),
      confidence: (rawConfidence is num) ? rawConfidence.toDouble() : 0.0,
    );
  }

  /// Some TFLite plugins prefix labels with an index, e.g. "0 Tomato___healthy".
  static String _cleanLabel(String raw) {
    final match = RegExp(r'^\d+\s+(.*)$').firstMatch(raw.trim());
    return match != null ? match.group(1)! : raw.trim();
  }
}

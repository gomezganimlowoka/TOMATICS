import 'dart:convert';

/// A single top-N prediction returned by the TFLite model, normalized into
/// a shape the UI can consume and persist locally.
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

  Map<String, dynamic> toJson() => {
        'label': label,
        'confidence': confidence,
      };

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

  static String listToJsonString(List<PredictionResult> results) {
    return jsonEncode(results.map((r) => r.toJson()).toList());
  }

  /// Some TFLite plugins prefix labels with an index, e.g. "0 healthy".
  static String _cleanLabel(String raw) {
    final match = RegExp(r'^\d+\s+(.*)$').firstMatch(raw.trim());
    return match != null ? match.group(1)! : raw.trim();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PredictionResult &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          confidence == other.confidence;

  @override
  int get hashCode => Object.hash(label, confidence);
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tomatic/models/disease_info.dart';
import 'package:tomatic/models/prediction_result.dart';

/// Verifies model labels, aliases, guide filtering, and prediction JSON.
void main() {
  group('DiseaseCatalog', () {
    test('covers every class defined in assets/models/labels.txt', () {
      final labelsFile = File('assets/models/labels.txt');
      expect(labelsFile.existsSync(), isTrue);

      final labels = labelsFile
          .readAsLinesSync()
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      expect(labels.length, equals(12));

      for (final label in labels) {
        final info = DiseaseCatalog.byLabel(label);
        expect(
          info.label.toLowerCase(),
          equals(label.toLowerCase()),
          reason:
              'Expected DiseaseCatalog.byLabel("$label") to match exact catalog entry',
        );
      }
    });

    test('resolves legacy Tomato___ prefixed labels via aliases', () {
      expect(
        DiseaseCatalog.byLabel('Tomato___Early_blight').displayName,
        equals('Early Blight'),
      );
      expect(
        DiseaseCatalog.byLabel('Tomato___healthy').isHealthy,
        isTrue,
      );
    });

    test('guideItems excludes Unknown fallback class', () {
      expect(DiseaseCatalog.guideItems.length, equals(11));
      expect(DiseaseCatalog.guideItems.any((d) => d.isUnknown), isFalse);
    });
  });

  group('PredictionResult', () {
    test('strips numeric index prefixes and round-trips JSON', () {
      final result = PredictionResult.fromMap({
        'label': '2 Late blight',
        'confidence': 0.91,
      });

      expect(result.label, equals('Late blight'));
      expect(result.confidence, closeTo(0.91, 1e-6));

      final encoded = PredictionResult.listToJsonString([result]);
      final decoded = PredictionResult.listFromJsonString(encoded);
      expect(decoded, equals([result]));
    });
  });
}

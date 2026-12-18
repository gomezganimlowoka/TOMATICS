/// Non-color, non-text constants shared across the app: model config,
/// spacing scale, and copy that appears in more than one screen.
class AppConstants {
  AppConstants._();

  static const String appName = 'Tomatic';
  static const String appVersion = '1.1.0';
  static const String appTagline = 'Know your crop. Protect your harvest.';

  // TFLite model config — keep in sync with the trained MobileNetV2 export.
  static const String modelPath = 'assets/models/Tomatic_model.tflite';
  static const String labelsPath = 'assets/models/labels.txt';
  static const String modelVersion = 'MobileNetV2-12c-v1';
  static const int inputSize = 256;
  static const int numThreads = 2;
  static const double confidenceThreshold = 0.60; // below this -> "uncertain"
  static const int numResults = 5; // top-N predictions returned by the model

  // Local database
  static const String databaseName = 'tomatic_local.db';
  static const int databaseVersion = 3;

  // Spacing scale (8dp grid)
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;
  static const double spaceXxl = 48;

  static const double radiusSm = 8;
  static const double radiusMd = 16;
  static const double radiusLg = 24;
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/prediction_result.dart';

/// Thin wrapper around tflite_flutter so the rest of the app never talks to
/// the interpreter directly. Keeping this isolated makes it easy to swap in a
/// different inference package later without touching UI code.
class TfliteService {
  TfliteService._internal();
  static final TfliteService instance = TfliteService._internal();

  Interpreter? _interpreter;
  List<String> _labels = [];
  late Tensor _inputTensor;
  late Tensor _outputTensor;

  bool _isModelLoaded = false;
  bool get isModelLoaded => _isModelLoaded;

  /// Loads the bundled MobileNetV2 model + labels. Call once, e.g. from the
  /// splash screen, before the Prediction screen tries to run inference.
  Future<bool> loadModel() async {
    if (_isModelLoaded) return true;
    try {
      final options = InterpreterOptions()
        ..threads = AppConstants.numThreads;

      if (Platform.isAndroid) {
        options.addDelegate(XNNPackDelegate());
      } else if (Platform.isIOS) {
        options.addDelegate(GpuDelegate());
      }

      _interpreter =
          await Interpreter.fromAsset(AppConstants.modelPath, options: options);
      _inputTensor = _interpreter!.getInputTensors().first;
      _outputTensor = _interpreter!.getOutputTensors().first;

      final labelTxt = await rootBundle.loadString(AppConstants.labelsPath);
      _labels = labelTxt
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();

      _isModelLoaded = true;
      return true;
    } catch (_) {
      _isModelLoaded = false;
      return false;
    }
  }

  /// Runs inference on [imageFile] and returns predictions sorted by
  /// confidence, highest first. Returns an empty list if the model failed
  /// to produce a result.
  Future<List<PredictionResult>> classifyImage(File imageFile) async {
    if (!_isModelLoaded) {
      final loaded = await loadModel();
      if (!loaded) return [];
    }

    final bytes = await imageFile.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return [];

    final inputHeight = _inputTensor.shape[1];
    final inputWidth = _inputTensor.shape[2];
    final resized = img.copyResize(
      decoded,
      width: inputWidth,
      height: inputHeight,
    );

    final imageMatrix = List.generate(
      resized.height,
      (y) => List.generate(
        resized.width,
        (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        },
      ),
    );

    final outputSize = _outputTensor.shape.last;
    final output = [List<double>.filled(outputSize, 0.0)];

    _interpreter!.run([imageMatrix], output);

    final scores = output.first;
    final labelCount = _labels.length < scores.length ? _labels.length : scores.length;

    final results = List<PredictionResult>.generate(
      labelCount,
      (index) => PredictionResult(
        label: _labels[index],
        confidence: scores[index],
      ),
    );

    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results.take(AppConstants.numResults).toList();
  }

  Future<void> close() async {
    if (_isModelLoaded) {
      _interpreter?.close();
      _interpreter = null;
      _labels = [];
      _isModelLoaded = false;
    }
  }
}

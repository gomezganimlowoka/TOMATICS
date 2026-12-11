import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/prediction_result.dart';

/// Isolate message containing the bytes and dimensions needed for resizing.
class _PreprocessRequest {
  final Uint8List bytes;
  final int width;
  final int height;
  final bool isQuantizedUint8;

  /// Packages image bytes and model input dimensions for isolate processing.
  const _PreprocessRequest({
    required this.bytes,
    required this.width,
    required this.height,
    required this.isQuantizedUint8,
  });
}

/// Runs image decoding and resizing in a background isolate so UI animations
/// stay smooth while preparing the input tensor.
/// Decodes, orients, resizes, and normalizes bytes into a model input tensor.
Object? _preprocessImage(_PreprocessRequest request) {
  final decoded = img.decodeImage(request.bytes);
  if (decoded == null) return null;

  final baked = img.bakeOrientation(decoded);
  final resized = img.copyResize(
    baked,
    width: request.width,
    height: request.height,
    interpolation: img.Interpolation.linear,
  );

  if (request.isQuantizedUint8) {
    return List.generate(
      resized.height,
      (y) => List.generate(
        resized.width,
        (x) {
          final pixel = resized.getPixel(x, y);
          return [
            pixel.r.toInt().clamp(0, 255),
            pixel.g.toInt().clamp(0, 255),
            pixel.b.toInt().clamp(0, 255),
          ];
        },
      ),
    );
  }

  return List.generate(
    resized.height,
    (y) => List.generate(
      resized.width,
      (x) {
        final pixel = resized.getPixel(x, y);
        return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
      },
    ),
  );
}

/// Thin wrapper around `tflite_flutter` so the rest of the app never talks to
/// the interpreter directly.
class TfliteService {
  /// Creates the singleton interpreter wrapper.
  TfliteService._internal();
  static final TfliteService instance = TfliteService._internal();

  Interpreter? _interpreter;
  List<String> _labels = [];
  late Tensor _inputTensor;
  late Tensor _outputTensor;

  bool _isModelLoaded = false;

  /// Whether the interpreter and model labels are ready for inference.
  bool get isModelLoaded => _isModelLoaded;

  /// Read-only model labels in the order expected by the output tensor.
  List<String> get labels => List.unmodifiable(_labels);

  /// Loads the bundled MobileNetV2 model and class labels. Safe to call
  /// multiple times; returns `true` when ready.
  Future<bool> loadModel() async {
    if (_isModelLoaded) return true;
    try {
      _interpreter = await _createInterpreterWithFallback();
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
    } catch (e) {
      debugPrint('TfliteService.loadModel error: $e');
      _isModelLoaded = false;
      return false;
    }
  }

  /// Prefers a platform delegate, then falls back to the CPU interpreter.
  Future<Interpreter> _createInterpreterWithFallback() async {
    final options = InterpreterOptions()..threads = AppConstants.numThreads;
    try {
      if (Platform.isAndroid) {
        options.addDelegate(XNNPackDelegate());
      } else if (Platform.isIOS) {
        options.addDelegate(GpuDelegate());
      }
      return await Interpreter.fromAsset(
        AppConstants.modelPath,
        options: options,
      );
    } catch (_) {
      // Fall back to standard CPU interpreter if a hardware delegate fails.
      final fallbackOptions = InterpreterOptions()
        ..threads = AppConstants.numThreads;
      return Interpreter.fromAsset(
        AppConstants.modelPath,
        options: fallbackOptions,
      );
    }
  }

  /// Runs inference on [imageFile] and returns top-N predictions sorted by
  /// descending confidence. Returns an empty list if inference fails.
  Future<List<PredictionResult>> classifyImage(File imageFile) async {
    if (!_isModelLoaded) {
      final loaded = await loadModel();
      if (!loaded) return const [];
    }

    final bytes = await imageFile.readAsBytes();
    final inputShape = _inputTensor.shape;
    final inputHeight =
        inputShape.length >= 3 ? inputShape[1] : AppConstants.inputSize;
    final inputWidth =
        inputShape.length >= 3 ? inputShape[2] : AppConstants.inputSize;
    final isUint8 = _inputTensor.type == TensorType.uint8;

    final imageMatrix = await compute(
      _preprocessImage,
      _PreprocessRequest(
        bytes: bytes,
        width: inputWidth,
        height: inputHeight,
        isQuantizedUint8: isUint8,
      ),
    );
    if (imageMatrix == null) return const [];

    final outputSize = _outputTensor.shape.last;
    final isOutputUint8 = _outputTensor.type == TensorType.uint8;

    final List<double> scores;
    if (isOutputUint8) {
      final output = [List<int>.filled(outputSize, 0)];
      _interpreter!.run([imageMatrix], output);
      scores = output.first.map((v) => v / 255.0).toList();
    } else {
      final output = [List<double>.filled(outputSize, 0.0)];
      _interpreter!.run([imageMatrix], output);
      scores = output.first;
    }

    final labelCount =
        _labels.length < scores.length ? _labels.length : scores.length;

    final results = List<PredictionResult>.generate(
      labelCount,
      (index) => PredictionResult(
        label: _labels[index],
        confidence: scores[index].clamp(0.0, 1.0).toDouble(),
      ),
    );

    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results.take(AppConstants.numResults).toList();
  }

  /// Releases the interpreter and resets model state.
  Future<void> close() async {
    if (_isModelLoaded) {
      _interpreter?.close();
      _interpreter = null;
      _labels = [];
      _isModelLoaded = false;
    }
  }
}

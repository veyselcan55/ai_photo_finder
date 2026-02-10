import 'dart:io';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AIService {
  late final ImageLabeler _imageLabeler;

  AIService() {
    final ImageLabelerOptions options = ImageLabelerOptions(confidenceThreshold: 0.6);
    _imageLabeler = ImageLabeler(options: options);
  }

  Future<List<String>> processImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    try {
      final labels = await _imageLabeler.processImage(inputImage);
      return labels.map((l) => l.label.toLowerCase()).toList();
    } catch (e) {
      print('Error labeling image: $e');
      return [];
    }
  }

  void dispose() {
    _imageLabeler.close();
  }
}

final aiServiceProvider = Provider((ref) {
  final service = AIService();
  ref.onDispose(() => service.dispose());
  return service;
});

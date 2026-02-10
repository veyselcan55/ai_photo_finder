import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TranslationService {
  late final OnDeviceTranslator _translator;
  final _modelManager = OnDeviceTranslatorModelManager();
  bool _isModelDownloaded = false;

  TranslationService() {
    _translator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.english,
      targetLanguage: TranslateLanguage.turkish,
    );
  }

  Future<void> init() async {
    // Check if model is downloaded
    _isModelDownloaded = await _modelManager.isModelDownloaded(TranslateLanguage.turkish.bcpCode);
    
    if (!_isModelDownloaded) {
      // Trigger download
      await _modelManager.downloadModel(TranslateLanguage.turkish.bcpCode);
      _isModelDownloaded = true;
    }
  }

  Future<String> translate(String text) async {
    try {
      // Simple cache or direct translation
      return await _translator.translateText(text);
    } catch (e) {
      print('Translation error: $e');
      return text; // Fallback to original
    }
  }

  Future<List<String>> translateList(List<String> texts) async {
    if (texts.isEmpty) return [];
    
    // Process concurrently for speed
    final futures = texts.map((t) => translate(t));
    final results = await Future.wait(futures);
    return results;
  }

  void dispose() {
    _translator.close();
  }
}

final translationServiceProvider = Provider((ref) {
  final service = TranslationService();
  ref.onDispose(() => service.dispose());
  return service;
});

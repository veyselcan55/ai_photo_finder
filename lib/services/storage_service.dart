import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StorageService {
  static const String boxName = 'image_labels';
  late Box<List<String>> _box;
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    await Hive.initFlutter();
    _box = await Hive.openBox<List<String>>(boxName);
    _isInitialized = true;
  }

  List<String>? getLabels(String imageId) {
    if (!_isInitialized) return null;
    return _box.get(imageId);
  }

  Future<void> saveLabels(String imageId, List<String> labels) async {
    if (!_isInitialized) return;
    await _box.put(imageId, labels);
  }
  
  bool hasLabels(String imageId) {
    if (!_isInitialized) return false;
    return _box.containsKey(imageId);
  }
}

final storageServiceProvider = Provider((ref) => StorageService());

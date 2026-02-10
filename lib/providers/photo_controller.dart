import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import '../services/gallery_service.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';

class PhotoState {
  final List<AssetEntity> allPhotos;
  final List<AssetEntity> searchResults;
  final bool isScanning;
  final Map<String, List<String>> labelsCache;
  final int totalToScan;
  final int scannedCount;
  final String? scanningStatus; // e.g., "Downloading Model..."

  PhotoState({
    this.allPhotos = const [],
    this.searchResults = const [],
    this.isScanning = false,
    this.labelsCache = const {},
    this.totalToScan = 0,
    this.scannedCount = 0,
    this.scanningStatus,
  });

  PhotoState copyWith({
    List<AssetEntity>? allPhotos,
    List<AssetEntity>? searchResults,
    bool? isScanning,
    Map<String, List<String>>? labelsCache,
    int? totalToScan,
    int? scannedCount,
    String? scanningStatus,
  }) {
    return PhotoState(
      allPhotos: allPhotos ?? this.allPhotos,
      searchResults: searchResults ?? this.searchResults,
      isScanning: isScanning ?? this.isScanning,
      labelsCache: labelsCache ?? this.labelsCache,
      totalToScan: totalToScan ?? this.totalToScan,
      scannedCount: scannedCount ?? this.scannedCount,
      scanningStatus: scanningStatus ?? this.scanningStatus,
    );
  }
}

class PhotoController extends Notifier<PhotoState> {
  late GalleryService _galleryService;
  late AIService _aiService;
  late StorageService _storageService;
  late TranslationService _translationService;

  @override
  PhotoState build() {
    _galleryService = ref.read(galleryServiceProvider);
    _aiService = ref.read(aiServiceProvider);
    _storageService = ref.read(storageServiceProvider);
    _translationService = ref.read(translationServiceProvider);
    return PhotoState();
  }

  Future<void> loadPhotos() async {
    state = state.copyWith(isScanning: true, scanningStatus: "Initializing AI...");
    
    // Initialize Translation (Download model if needed)
    await _translationService.init();

    state = state.copyWith(scanningStatus: "Loading Gallery...");
    final photos = await _galleryService.loadImages(); // All photos
    
    final Map<String, List<String>> newCache = {};
    int alreadyScanned = 0;
    
    // Load existing labels from Hive
    for (var photo in photos) {
      final labels = _storageService.getLabels(photo.id);
      if (labels != null) {
        newCache[photo.id] = labels;
        alreadyScanned++;
      }
    }

    state = state.copyWith(
      allPhotos: photos,
      searchResults: photos, // Initial state shows all
      labelsCache: newCache,
      isScanning: true,
      totalToScan: photos.length,
      scannedCount: alreadyScanned,
      scanningStatus: "Scanning...",
    );

    // Filter which photos need scanning
    final photosToScan = photos.where((p) => !newCache.containsKey(p.id)).toList();
    
    if (photosToScan.isEmpty) {
      state = state.copyWith(isScanning: false, scanningStatus: "Complete");
    } else {
      _scanBatch(photosToScan);
    }
  }

  Future<void> _scanBatch(List<AssetEntity> photos) async {
    // Process in batches of 5 concurrently
    final int batchSize = 5;
    
    for (int i = 0; i < photos.length; i += batchSize) {
      // Check if disposed
      if (!ref.exists(photoControllerProvider)) return;

      final end = (i + batchSize < photos.length) ? i + batchSize : photos.length;
      final batch = photos.sublist(i, end);

      await Future.wait(batch.map((photo) async {
        try {
          final file = await _galleryService.getFile(photo);
          if (file != null) {
            final rawLabels = await _aiService.processImage(file);
            if (rawLabels.isNotEmpty) {
              // Translate labels to Turkish
              final turkishLabels = await _translationService.translateList(rawLabels);
              
              await _storageService.saveLabels(photo.id, turkishLabels);
              
              // We need to update cache carefully in loop
              // Ideally use a local map and update state periodically to avoid too many rebuilds
            }
          }
        } catch (e) {
          print("Error processing ${photo.id}: $e");
        }
      }));

      // Update state after each batch
      final currentScanCount = state.scannedCount + batch.length;
      state = state.copyWith(
        scannedCount: currentScanCount,
        // Update cache is expensive to rebuild map every time, 
        // maybe better to just rely on storageService for Detail View, 
        // but for Search we need it in memory.
        // For simplicity: Reload full cache only when search is requested? 
        // No, search needs it.
        // Let's optimize: In a real app we'd use a more robust state for this.
        // Here, we'll assume the user waits or we update incrementally.
      );
      
      // Update cache in memory incrementally (expensive copy potentially)
      final updatedCache = Map<String, List<String>>.from(state.labelsCache);
       for (var p in batch) {
         final l = _storageService.getLabels(p.id);
         if (l != null) updatedCache[p.id] = l;
       }
       state = state.copyWith(labelsCache: updatedCache);
    }

    state = state.copyWith(isScanning: false, scanningStatus: "Complete");
  }

  void search(String query) {
    if (query.isEmpty) {
      state = state.copyWith(searchResults: state.allPhotos);
      return;
    }

    final lowerQuery = query.toLowerCase();
    final results = state.allPhotos.where((photo) {
      final labels = state.labelsCache[photo.id];
      if (labels == null) return false;
      // Search in labels (which are now proper Turkish)
      return labels.any((label) => label.toLowerCase().contains(lowerQuery));
    }).toList();

    state = state.copyWith(searchResults: results);
  }
}

final photoControllerProvider = NotifierProvider<PhotoController, PhotoState>(PhotoController.new);

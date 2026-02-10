import 'dart:io';
import 'package:photo_manager/photo_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GalleryService {
  Future<List<AssetEntity>> loadImages({int size = 80}) async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (!ps.isAuth && !ps.hasAccess) {
      return [];
    }

    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
    );

    if (albums.isEmpty) return [];

    // "Recent" album usually contains all photos
    final AssetPathEntity remoteAlbum = albums.first;
    final int assetCount = await remoteAlbum.assetCountAsync;
    
    // Fetch all assets (be careful with memory, but users accept huge lists in grid)
    // For 10,000 photos, this might take a moment.
    // Better to return the total count + a stream or pagination helper?
    // User requested "Scan ALL".
    // We will fetch ALL for the controller to process.
    if (assetCount == 0) return [];
    
    return await remoteAlbum.getAssetListRange(start: 0, end: assetCount);
  }
  
  // Get raw file file for AI processing
  Future<File?> getFile(AssetEntity asset) async {
    return await asset.file;
  }
}

final galleryServiceProvider = Provider((ref) => GalleryService());

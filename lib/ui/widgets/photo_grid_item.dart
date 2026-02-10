import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
// If photo_manager_image_provider is not a separate package, it's usually part of photo_manager or we use AssetEntityImage from photo_manager itself.
// Creating a safe wrapper.

class PhotoGridItem extends StatelessWidget {
  final AssetEntity asset;
  final VoidCallback onTap;

  const PhotoGridItem({
    super.key,
    required this.asset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Note: older versions use AssetEntityImageProvider, newer might default to AssetEntityImage widget.
    // Using simple approach with FutureBuilder for thumbnail/file if widget not found, 
    // but photo_manager usually has AssetEntityImage widget.
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AssetEntityImage(
              asset,
              isOriginal: false, // Thumbnail
              thumbnailSize: const ThumbnailSize.square(200),
              fit: BoxFit.cover,
            ),
            // Gradient overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.9, 0.9)),
    );
  }
}

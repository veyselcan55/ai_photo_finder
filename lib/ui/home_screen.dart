import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:gap/gap.dart';
import '../../providers/photo_controller.dart';
import 'widgets/photo_grid_item.dart';
import 'photo_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(photoControllerProvider.notifier).loadPhotos();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photoState = ref.watch(photoControllerProvider);
    
    // Calculate progress (0.0 to 1.0)
    final double? progress = (photoState.totalToScan > 0)
        ? (photoState.scannedCount / photoState.totalToScan).clamp(0.0, 1.0)
        : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Gradient (subtle)
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          
          // Content
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Gap(10),
                // Header & Search
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "AI Photo Finder",
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                      ).animate().slideX(begin: -0.2).fadeIn(),
                      const Gap(16),
                      // Search Bar with Glassmorphism
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            color: Colors.white.withOpacity(0.1),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: TextField(
                              controller: _searchController,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                hintText: "Ara (ör: kedi, deniz, gökyüzü)...",
                                hintStyle: TextStyle(color: Colors.white54),
                                border: InputBorder.none,
                                icon: Icon(Icons.search, color: Colors.white70),
                              ),
                              onChanged: (value) {
                                ref.read(photoControllerProvider.notifier).search(value);
                              },
                            ),
                          ),
                        ),
                      ).animate().slideY(begin: -0.5).fadeIn(),
                    ],
                  ),
                ),
                const Gap(10),

                // Status & Progress Bar
                if (photoState.isScanning || (progress != null && progress < 1.0))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              photoState.scanningStatus ?? "Taranıyor...",
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            Text(
                              "${(progress! * 100).toStringAsFixed(0)}% (${photoState.scannedCount}/${photoState.totalToScan})",
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                        const Gap(5),
                        LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.white10,
                          color: Colors.purpleAccent,
                          borderRadius: BorderRadius.circular(4),
                        ).animate().fadeIn(),
                      ],
                    ),
                  ),

                const Gap(10),

                // Grid
                Expanded(
                  child: photoState.allPhotos.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              CircularProgressIndicator(),
                              Gap(10),
                              Text("Galeriye erişiliyor...", style: TextStyle(color: Colors.white54)),
                            ],
                          ),
                        )
                      : photoState.searchResults.isEmpty
                          ? const Center(
                              child: Text(
                                "Sonuç bulunamadı",
                                style: TextStyle(color: Colors.white54),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 1.0,
                              ),
                              itemCount: photoState.searchResults.length,
                              itemBuilder: (context, index) {
                                final asset = photoState.searchResults[index];
                                return PhotoGridItem(
                                  asset: asset,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PhotoDetailScreen(asset: asset),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

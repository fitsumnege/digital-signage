import 'dart:async';
import 'package:flutter/material.dart';

class AdZone extends StatefulWidget {
  final List<String> adImageUrls;

  const AdZone({super.key, required this.adImageUrls});

  @override
  State<AdZone> createState() => _AdZoneState();
}

class _AdZoneState extends State<AdZone> {
  late final PageController _pageController;
  Timer? _adRotateTimer;
  int _activeAdIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);

    // Rotate internal promotion graphics every 7 seconds if multiple exist
    _adRotateTimer = Timer.periodic(const Duration(seconds: 7), (timer) {
      if (!mounted || widget.adImageUrls.length <= 1) return;
      setState(() {
        _activeAdIndex = (_activeAdIndex + 1) % widget.adImageUrls.length;
        _pageController.animateToPage(
          _activeAdIndex,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      });
    });
  }

  @override
  void dispose() {
    _adRotateTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          // 📺 Image Slider Layer
          PageView.builder(
            controller: _pageController,
            physics:
                const NeverScrollableScrollPhysics(), // Controlled programmatically
            itemCount: widget.adImageUrls.length,
            itemBuilder: (context, index) {
              return Image.network(
                widget.adImageUrls[index],
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.amber),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFF151515),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image,
                            size: 48,
                            color: Colors.grey[800],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "MEDIA STREAM OFFLINE",
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),

          // 🌘 Bottom Premium Edge Gradient Overlay (Blends beautifully into the ticker tape)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 120,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.9),
                    Colors.black.withOpacity(0.4),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

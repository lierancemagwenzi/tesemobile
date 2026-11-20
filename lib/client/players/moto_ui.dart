import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() => runApp(const MaterialApp(home: TeseMotoUI()));
class TeseMotoUI extends StatelessWidget {
  const TeseMotoUI({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. BACKGROUND IMAGE/VIDEO
          Positioned.fill(
            child: Image.network(
              'https://images.unsplash.com/photo-1501386761578-eac5c94b800a?auto=format&fit=crop&w=1200&q=80',
              fit: BoxFit.cover,
            ),
          ),

          // 2. GRADIENT OVERLAY (For readability)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.4),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withOpacity(0.8),
                  ],
                  stops: const [0.0, 0.2, 0.7, 1.0],
                ),
              ),
            ),
          ),

          // 3. TOP BAR (Logo, Tabs, Search)
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _buildGlassCircle(const Icon(LucideIcons.flame, color: Colors.red, size: 18)),
                          const SizedBox(width: 8),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                              children: [
                                TextSpan(text: 'Tese'),
                                TextSpan(text: 'Moto', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _buildGlassCircle(const Icon(LucideIcons.search, color: Colors.white, size: 18)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildTab("For You", active: true),
                    const SizedBox(width: 8),
                    _buildTab("Following", active: false),
                  ],
                ),
              ],
            ),
          ),

          // 4. RIGHT ACTIONS (Side Menu)
          Positioned(
            right: 12,
            bottom: 120,
            child: Column(
              children: [
                _buildActionButton(LucideIcons.heart, "24.8k"),
                _buildActionButton(LucideIcons.messageCircle, "1.2k"),
                _buildActionButton(LucideIcons.share2, "Share"),
                _buildActionButton(LucideIcons.dollarSign, "Earn"),
              ],
            ),
          ),

          // 5. CREATOR INFO (Bottom Left)
          Positioned(
            left: 16,
            bottom: 100,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [Colors.green, Colors.yellow, Colors.red]),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('@afrovibe.creates', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        Text('Johannesburg • Live', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(colors: [Colors.green, Colors.yellow, Colors.red]),
                      ),
                      child: const Text('Follow', style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Street fashion, amapiano vibes and instant shopping. Tap earn to support or buy.',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('🎵 Tese Original Sound', style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ],
            ),
          ),

          // 6. BOTTOM NAVIGATION
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(top: 10, bottom: 20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                border: const Border(top: BorderSide(color: Colors.white10)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Icon(LucideIcons.home, color: Colors.white),
                  Icon(LucideIcons.flame, color: Colors.red),
                  Icon(LucideIcons.plusSquare, color: Colors.white, size: 30),
                  Icon(LucideIcons.shoppingCart, color: Colors.white),
                  Icon(LucideIcons.user, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widgets
  Widget _buildGlassCircle(Widget child) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
      ),
      child: Center(child: child),
    );
  }

  Widget _buildTab(String label, {required bool active}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          _buildGlassCircle(Icon(icon, color: Colors.white, size: 22)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
}
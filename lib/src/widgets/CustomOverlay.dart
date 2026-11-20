import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class CustomOverlay extends StatefulWidget {
  final Widget child;
  final String? text;
  final bool loading;
  const CustomOverlay(
      {super.key, required this.child, required this.loading, this.text});

  @override
  State<CustomOverlay> createState() => _CustomOverlayState();
}

class _CustomOverlayState extends State<CustomOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.loading) ...[
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
            child: Container(color: Colors.black.withOpacity(0.35)),
          ),
          Center(
            child: Material(
              type: MaterialType.transparency,
              child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _EqualizerBars(controller: _controller),
                  const SizedBox(height: 14),
                  Text(
                    widget.text ?? 'Loading...',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),
        ],
      ],
    );
  }
}

class _EqualizerBars extends StatelessWidget {
  final AnimationController controller;
  static const Color _green = Color(0xFF00D285);

  const _EqualizerBars({required this.controller});

  @override
  Widget build(BuildContext context) {
    // Each bar has a different phase so they move out of sync
    final offsets = [0.0, 0.3, 0.6, 0.15, 0.45];
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(offsets.length, (i) {
            final phase = (controller.value + offsets[i]) % 1.0;
            final height = 8 + 24 * math.sin(phase * math.pi).abs();
            return Container(
              width: 5,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: i == 2 ? _green : _green.withOpacity(0.6),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        );
      },
    );
  }
}

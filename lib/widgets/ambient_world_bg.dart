import 'package:flutter/material.dart';
import '../models/world_theme.dart';

class AmbientWorldBackground extends StatelessWidget {
  final WorldTheme world;
  final Widget child;

  const AmbientWorldBackground({
    super.key,
    required this.world,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      color: world.bgBase,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            right: -90,
            child: _AmbientOrb(color: world.orb1, size: 360),
          ),
          Positioned(
            bottom: -110,
            left: -90,
            child: _AmbientOrb(color: world.orb2, size: 340),
          ),
          Positioned(
            top: 220,
            left: 80,
            child: _AmbientOrb(color: world.orb3, size: 280),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  final Color color;
  final double size;

  const _AmbientOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
          stops: const [0.0, 0.72],
        ),
      ),
    );
  }
}

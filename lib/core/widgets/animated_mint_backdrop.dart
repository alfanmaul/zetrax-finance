import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/zetrax_tokens.dart';

/// Animated diagonal green gradient + three slow radial green mesh orbs
/// matching PRD v1.1 section 5.2. Pauses when Reduce Motion is enabled.
class AnimatedMintBackdrop extends StatefulWidget {
  const AnimatedMintBackdrop({
    super.key,
    required this.child,
    this.reduceMotion = false,
  });

  final Widget child;
  final bool reduceMotion;

  @override
  State<AnimatedMintBackdrop> createState() => _AnimatedMintBackdropState();
}

class _AnimatedMintBackdropState extends State<AnimatedMintBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    );
    if (!widget.reduceMotion) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedMintBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!widget.reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final disableAnimations =
        widget.reduceMotion || MediaQuery.of(context).disableAnimations;
    final isDark = zc.isDark;

    if (disableAnimations && _controller.isAnimating) {
      _controller.stop();
    }

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  zc.gradientTop,
                  zc.gradientMid.withValues(alpha: isDark ? 0.55 : 0.42),
                  zc.background,
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = disableAnimations ? 0.0 : _controller.value * math.pi * 2;
                return CustomPaint(
                  painter: _MeshBlobPainter(
                    phase: t,
                    orbA: zc.primary.withValues(alpha: isDark ? 0.16 : 0.13),
                    orbB: zc.income.withValues(alpha: isDark ? 0.12 : 0.09),
                    orbC: zc.primaryText.withValues(alpha: isDark ? 0.10 : 0.07),
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _MeshBlobPainter extends CustomPainter {
  _MeshBlobPainter({
    required this.phase,
    required this.orbA,
    required this.orbB,
    required this.orbC,
  });

  final double phase;
  final Color orbA;
  final Color orbB;
  final Color orbC;

  @override
  void paint(Canvas canvas, Size size) {
    _drawOrb(
      canvas,
      Offset(
        size.width * (0.82 + 0.08 * math.cos(phase)),
        size.height * (0.14 + 0.05 * math.sin(phase)),
      ),
      size.shortestSide * 0.52,
      orbA,
    );
    _drawOrb(
      canvas,
      Offset(
        size.width * (0.16 + 0.09 * math.sin(phase * 0.85)),
        size.height * (0.52 + 0.07 * math.cos(phase * 0.85)),
      ),
      size.shortestSide * 0.46,
      orbB,
    );
    _drawOrb(
      canvas,
      Offset(
        size.width * (0.72 + 0.07 * math.cos(phase * 1.15 + 1.4)),
        size.height * (0.86 + 0.05 * math.sin(phase * 1.15 + 1.4)),
      ),
      size.shortestSide * 0.48,
      orbC,
    );
  }

  void _drawOrb(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _MeshBlobPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.orbA != orbA ||
        oldDelegate.orbB != orbB ||
        oldDelegate.orbC != orbC;
  }
}

import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/zetrax_tokens.dart';

/// Liquid-glass surface used only on floating navigation, sheets, secondary iOS
/// buttons, and hero cards — falling back to solid surface when Reduce
/// Transparency is active.
class ZetraxGlassSurface extends StatelessWidget {
  const ZetraxGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(ZetraxRadius.card)),
    this.padding,
    this.gradient,
    this.borderColor,
    this.blurSigma = 18,
    this.reduceTransparency = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Gradient? gradient;
  final Color? borderColor;
  final double blurSigma;
  final bool reduceTransparency;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final highContrast =
        reduceTransparency || MediaQuery.of(context).highContrast;

    final decoration = BoxDecoration(
      borderRadius: borderRadius,
      color: highContrast
          ? zc.surface
          : (gradient == null ? zc.glass : null),
      gradient: highContrast ? null : gradient,
      border: Border.all(
        color: highContrast ? zc.border : (borderColor ?? zc.glassBorder),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(
            alpha: zc.isDark ? 0.25 : 0.05,
          ),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );

    if (highContrast || kIsWeb) {
      return Container(
        decoration: decoration.copyWith(
          color: highContrast
              ? zc.surface
              : (gradient == null
                  ? zc.surface.withValues(alpha: 0.88)
                  : null),
        ),
        padding: padding,
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          decoration: decoration,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

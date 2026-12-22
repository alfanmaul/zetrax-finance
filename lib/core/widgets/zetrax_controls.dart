import 'dart:math' as math;
import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/zetrax_tokens.dart';
import '../utils/formatters.dart';
import 'zetrax_glass.dart';

/// Custom painted Zetrax green Z-ribbon mark matching Figma `zetrax-ribbon`.
class ZetraxLogoMark extends StatelessWidget {
  const ZetraxLogoMark({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ZetraxRibbonPainter(
          topColor: zc.primary,
          midColor: zc.incomeText,
          bottomColor: const Color(0xFF4ADE80),
        ),
      ),
    );
  }
}

class _ZetraxRibbonPainter extends CustomPainter {
  _ZetraxRibbonPainter({
    required this.topColor,
    required this.midColor,
    required this.bottomColor,
  });

  final Color topColor;
  final Color midColor;
  final Color bottomColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.165;
    final p1 = Offset(size.width * 0.22, size.height * 0.24);
    final p2 = Offset(size.width * 0.78, size.height * 0.24);
    final p3 = Offset(size.width * 0.22, size.height * 0.76);
    final p4 = Offset(size.width * 0.78, size.height * 0.76);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bottomColor, topColor, midColor],
      ).createShader(Offset.zero & size);

    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..lineTo(p4.dx, p4.dy);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ZetraxRibbonPainter oldDelegate) =>
      oldDelegate.topColor != topColor || oldDelegate.midColor != midColor;
}

enum ZetraxButtonEmphasis { primary, secondary, destructive }

/// 48pt target button honoring Figma design tokens & `adaptive_platform_ui`
/// native iOS 26 / Cupertino / Material 3 behavior.
class ZetraxButton extends StatelessWidget {
  const ZetraxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.emphasis = ZetraxButtonEmphasis.primary,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final ZetraxButtonEmphasis emphasis;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final enabled = onPressed != null && !isLoading;

    final Color bg;
    final Color fg;
    switch (emphasis) {
      case ZetraxButtonEmphasis.primary:
        bg = enabled ? zc.primary : zc.raised;
        fg = enabled ? zc.onPrimary : zc.muted;
      case ZetraxButtonEmphasis.secondary:
        bg = enabled ? zc.surface : zc.raised;
        fg = enabled ? zc.text : zc.muted;
      case ZetraxButtonEmphasis.destructive:
        bg = enabled ? zc.expense : zc.raised;
        fg = enabled ? Colors.white : zc.muted;
    }

    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation(fg),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              height: 24 / 16,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ],
    );

    final widget = SizedBox(
      width: expand ? double.infinity : null,
      height: 48,
      child: emphasis == ZetraxButtonEmphasis.secondary && enabled
          ? ZetraxGlassSurface(
              borderRadius: BorderRadius.circular(ZetraxRadius.button),
              borderColor: zc.border,
              child: AdaptiveButton.child(
                onPressed: enabled
                    ? () {
                        HapticFeedback.lightImpact();
                        onPressed?.call();
                      }
                    : null,
                style: AdaptiveButtonStyle.plain,
                borderRadius: BorderRadius.circular(ZetraxRadius.button),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minSize: const Size(48, 48),
                child: child,
              ),
            )
          : AdaptiveButton.child(
              onPressed: enabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onPressed?.call();
                    }
                  : null,
              enabled: enabled,
              color: bg,
              style: emphasis == ZetraxButtonEmphasis.primary
                  ? AdaptiveButtonStyle.filled
                  : AdaptiveButtonStyle.gray,
              borderRadius: BorderRadius.circular(ZetraxRadius.button),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              minSize: const Size(48, 48),
              child: child,
            ),
    );

    return widget;
  }
}

/// Flat surface labeled text field matching `Zetrax / Input` Figma spec.
class ZetraxInput extends StatelessWidget {
  const ZetraxInput({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.errorText,
    this.helperText,
    this.prefix,
    this.suffix,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.readOnly = false,
    this.onTap,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final String? errorText;
  final String? helperText;
  final Widget? prefix;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool readOnly;
  final VoidCallback? onTap;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            height: 16 / 13,
            fontWeight: FontWeight.w600,
            color: zc.text,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          style: TextStyle(
            fontSize: 16,
            height: 24 / 16,
            fontWeight: FontWeight.w400,
            color: zc.text,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: zc.surface,
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 16,
              color: zc.muted,
            ),
            prefixIcon: prefix,
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ZetraxRadius.button),
              borderSide: BorderSide(color: zc.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ZetraxRadius.button),
              borderSide: BorderSide(
                color: hasError ? zc.expense : zc.border,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ZetraxRadius.button),
              borderSide: BorderSide(
                color: hasError ? zc.expense : zc.primary,
                width: 2,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 14, color: zc.expenseText),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  errorText!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 16 / 13,
                    color: zc.expenseText,
                  ),
                ),
              ),
            ],
          ),
        ] else if (helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            helperText!,
            style: TextStyle(
              fontSize: 13,
              height: 16 / 13,
              color: zc.muted,
            ),
          ),
        ],
      ],
    );
  }
}

/// 48pt minimum touch target filter/choice chip matching `Zetrax / Chip`.
class ZetraxChip extends StatelessWidget {
  const ZetraxChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap?.call();
              }
            : null,
        borderRadius: BorderRadius.circular(ZetraxRadius.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 48, minWidth: 88),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: !enabled
                ? zc.raised
                : selected
                    ? zc.tint
                    : zc.surface,
            borderRadius: BorderRadius.circular(ZetraxRadius.pill),
            border: Border.all(
              color: !enabled
                  ? zc.border
                  : selected
                      ? zc.primary
                      : zc.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 15, color: zc.primaryText),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  height: 16 / 13,
                  fontWeight: FontWeight.w600,
                  color: !enabled
                      ? zc.muted
                      : selected
                          ? zc.primaryText
                          : zc.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flat content card (radius 20, padding 24 default) matching `Zetrax / Card`.
class ZetraxCard extends StatelessWidget {
  const ZetraxCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(ZetraxSpace.s24),
    this.onTap,
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? zc.surface,
        borderRadius: BorderRadius.circular(ZetraxRadius.card),
        border: border ??
            Border.all(
              color: zc.border.withValues(alpha: 0.55),
              width: 0.75,
            ),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(ZetraxRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZetraxRadius.card),
        child: box,
      ),
    );
  }
}

/// Animated count-up Rupiah text using tabular figures (`FontFeature.tabularFigures`).
class CountUpRupiahText extends StatelessWidget {
  const CountUpRupiahText({
    super.key,
    required this.amount,
    required this.style,
    this.hidden = false,
    this.duration = const Duration(milliseconds: 600),
  });

  final int amount;
  final TextStyle style;
  final bool hidden;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final tabularStyle = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (hidden) {
      return Text('Rp ••••••••', style: tabularStyle);
    }

    if (MediaQuery.of(context).disableAnimations) {
      return Text(ZetraxFormat.rupiah(amount), style: tabularStyle);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: amount * 0.75, end: amount.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(ZetraxFormat.rupiah(value.round()), style: tabularStyle);
      },
    );
  }
}

/// Shimmer-like pulsing skeleton placeholder matching `Skeleton / iOS / List`.
class ZetraxSkeletonBox extends StatefulWidget {
  const ZetraxSkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = ZetraxRadius.card,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<ZetraxSkeletonBox> createState() => _ZetraxSkeletonBoxState();
}

class _ZetraxSkeletonBoxState extends State<ZetraxSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            color: Color.lerp(zc.raised, zc.border, _ctrl.value * 0.65),
          ),
        );
      },
    );
  }
}

/// Friendly empty state card used across Dashboard, Transactions, Goals, and Chat.
class ZetraxEmptyState extends StatelessWidget {
  const ZetraxEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return ZetraxCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: zc.tint,
              borderRadius: BorderRadius.circular(ZetraxRadius.button),
            ),
            child: Icon(icon, size: 28, color: zc.primaryText),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              color: zc.muted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            ZetraxButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

/// Green confetti celebration overlay for Saving Goals 100% completion.
class ZetraxConfettiOverlay extends StatefulWidget {
  const ZetraxConfettiOverlay({super.key, this.active = false});
  final bool active;

  @override
  State<ZetraxConfettiOverlay> createState() => _ZetraxConfettiOverlayState();
}

class _ZetraxConfettiOverlayState extends State<ZetraxConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final _rng = math.Random(42);
  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _pieces = List.generate(36, (i) {
      return _ConfettiPiece(
        x: _rng.nextDouble(),
        speed: 0.6 + _rng.nextDouble() * 0.8,
        size: 6 + _rng.nextDouble() * 7,
        sway: (_rng.nextDouble() - 0.5) * 0.14,
        colorIndex: i % 4,
      );
    });
    if (widget.active) _ctrl.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant ZetraxConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    final zc = context.zc;
    final palette = [
      zc.primary,
      const Color(0xFF4ADE80),
      const Color(0xFF2DD4BF),
      zc.warning,
    ];
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          if (_ctrl.isCompleted) return const SizedBox.shrink();
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              progress: _ctrl.value,
              pieces: _pieces,
              palette: palette,
            ),
          );
        },
      ),
    );
  }
}

class _ConfettiPiece {
  const _ConfettiPiece({
    required this.x,
    required this.speed,
    required this.size,
    required this.sway,
    required this.colorIndex,
  });
  final double x;
  final double speed;
  final double size;
  final double sway;
  final int colorIndex;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.progress,
    required this.pieces,
    required this.palette,
  });

  final double progress;
  final List<_ConfettiPiece> pieces;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    for (final p in pieces) {
      final dx = (p.x + math.sin(progress * 8) * p.sway) * size.width;
      final dy = (-0.1 + progress * 1.25 * p.speed) * size.height;
      final paint = Paint()..color = palette[p.colorIndex].withValues(alpha: fade);
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(progress * 6 * p.speed);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

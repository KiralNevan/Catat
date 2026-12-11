import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/glass.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = GlassTokens.cardRadius,
    this.strong = false,
    this.blur = true,
    this.tint,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final bool strong;

  /// Matikan blur untuk daftar panjang; tetap memakai warna kaca tipis.
  final bool blur;
  final Color? tint;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final dark = GlassTokens.isDark(context);
    final effects = blur && GlassEffectsScope.of(context);
    final shape = borderRadius ?? BorderRadius.circular(radius);
    final fill =
        tint ??
        (effects
            ? GlassTokens.fill(context)
            : Colors.white.withValues(alpha: dark ? 0.08 : 0.72));

    final inner = Material(
      type: MaterialType.transparency,
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
    final content = Container(
      decoration: BoxDecoration(
        color: strong && effects
            ? Colors.white.withValues(alpha: dark ? 0.12 : 0.62)
            : fill,
        borderRadius: shape,
        border: Border.all(color: GlassTokens.border(context), width: 1),
        boxShadow: [
          BoxShadow(
            color: GlassTokens.shadow(context),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: inner,
    );

    final clipped = ClipRRect(borderRadius: shape, child: content);
    if (!effects) return clipped;
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: GlassTokens.blur,
          sigmaY: GlassTokens.blur,
        ),
        child: clipped,
      ),
    );
  }
}

/// Pembungkus modal bottom sheet agar tetap memakai kaca.
class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: GlassTokens.sheetRadius,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(GlassTokens.sheetRadius),
      ),
      strong: true,
      child: child,
    );
  }
}

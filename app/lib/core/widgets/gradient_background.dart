import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/glass.dart';

/// Latar gradien pastel dengan blob warna di belakang kaca.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final effects = GlassEffectsScope.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [
                      AppColors.nightTop,
                      AppColors.nightMid,
                      AppColors.nightBottom,
                    ]
                  : const [
                      AppColors.sky,
                      AppColors.lilacMist,
                      AppColors.peachMist,
                    ],
            ),
          ),
        ),
        if (effects) RepaintBoundary(child: _Blobs(dark: dark)),
        child,
      ],
    );
  }
}

class _Blobs extends StatelessWidget {
  const _Blobs({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _blob(
          alignment: const Alignment(0.95, -0.55),
          size: 330,
          color: AppColors.lilac.withValues(alpha: dark ? 0.22 : 0.34),
        ),
        _blob(
          alignment: const Alignment(-1.0, -0.1),
          size: 250,
          color: AppColors.coin.withValues(alpha: dark ? 0.12 : 0.28),
        ),
        _blob(
          alignment: const Alignment(0.85, 0.85),
          size: 280,
          color: AppColors.mint.withValues(alpha: dark ? 0.12 : 0.22),
        ),
      ],
    );
  }

  Widget _blob({
    required Alignment alignment,
    required double size,
    required Color color,
  }) {
    return Align(
      alignment: alignment,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 72, sigmaY: 72),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

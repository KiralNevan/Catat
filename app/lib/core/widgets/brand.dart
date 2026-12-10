import 'package:flutter/material.dart';

import '../config/branding.dart';
import '../theme/colors.dart';
import '../theme/glass.dart';

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.fontSize = 22,
    this.color,
    this.showDomain = true,
  });

  final double fontSize;
  final Color? color;
  final bool showDomain;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? GlassTokens.text(context);
    final style = TextStyle(
      fontFamily: 'Nunito',
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.7,
      height: 1,
      color: ink,
    );
    return Semantics(
      label: Branding.appName,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('bilangaja', style: style),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: fontSize * 0.05),
            child: _CoinMark(size: fontSize * 0.5),
          ),
          if (showDomain)
            Text(
              'com',
              style: style.copyWith(color: ink.withValues(alpha: 0.78)),
            ),
        ],
      ),
    );
  }
}

class _CoinMark extends StatelessWidget {
  const _CoinMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CoinPainter()),
    );
  }
}

class _CoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.coin;
    final circle = Offset(size.width * 0.5, size.height * 0.42);
    final radius = size.width * 0.40;
    canvas.drawCircle(circle, radius, paint);
    final tail = Path()
      ..moveTo(circle.dx - radius * 0.35, circle.dy + radius * 0.55)
      ..lineTo(circle.dx + radius * 0.20, circle.dy + radius * 0.55)
      ..lineTo(circle.dx - radius * 0.30, size.height * 0.98)
      ..close();
    canvas.drawPath(tail, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum AjaPose { wave, happy, thinking, sleepy, star }

class AjaMascot extends StatelessWidget {
  const AjaMascot({
    super.key,
    this.pose = AjaPose.wave,
    this.height = 180,
    this.semanticLabel,
  });

  final AjaPose pose;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cacheWidth = (height * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(120, 720);
    return Image.asset(
      'assets/branding/aja_${pose.name}.png',
      height: height,
      fit: BoxFit.contain,
      cacheWidth: cacheWidth,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

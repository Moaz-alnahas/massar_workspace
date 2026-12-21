import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_colors.dart';

/// The app's ornament, drawn in thin gold lines: a pointed Damascene arcade
/// with an eight-pointed star over it. Used behind banners and in place of a
/// missing photo.
class HeritageArt extends StatelessWidget {
  /// Drawn in the middle of the arch (a place without a photo).
  final IconData? icon;
  final double? width;
  final double? height;

  const HeritageArt({super.key, this.icon, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final gold = context.appColors.accent;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.appColors.card,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [gold.withValues(alpha: 0.22), gold.withValues(alpha: 0.05)],
        ),
      ),
      child: CustomPaint(
        painter: HeritagePainter(gold.withValues(alpha: 0.32)),
        child: icon == null
            ? null
            : LayoutBuilder(
                builder: (context, box) => Center(
                  child: Icon(
                    icon,
                    color: gold,
                    size: (box.biggest.shortestSide * 0.3).clamp(18.0, 48.0),
                  ),
                ),
              ),
      ),
    );
  }
}

class HeritagePainter extends CustomPainter {
  final Color color;

  const HeritagePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final center = size.width / 2;
    final arch = math.min(size.width * 0.8, size.height * 1.1);
    for (final offset in [-1, 0, 1]) {
      for (final scale in [1.0, 0.86]) {
        _arch(canvas, line, center + offset * arch, size.height, arch * scale,
            size.height * 0.86 * scale);
      }
    }
    _star(canvas, line, Offset(center, size.height * 0.07), arch * 0.07);
  }

  /// Two columns and a pointed top.
  void _arch(Canvas canvas, Paint paint, double x, double bottom, double width,
      double height) {
    final half = width / 2;
    final spring = bottom - height * 0.5;
    canvas.drawPath(
      Path()
        ..moveTo(x - half, bottom)
        ..lineTo(x - half, spring)
        ..quadraticBezierTo(
            x - half, bottom - height * 0.85, x, bottom - height)
        ..quadraticBezierTo(x + half, bottom - height * 0.85, x + half, spring)
        ..lineTo(x + half, bottom),
      paint,
    );
  }

  void _star(Canvas canvas, Paint paint, Offset center, double radius) {
    for (final turn in [0.0, math.pi / 4]) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(turn)
        ..drawRect(
          Rect.fromCircle(center: Offset.zero, radius: radius * 0.7),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(HeritagePainter oldDelegate) =>
      oldDelegate.color != color;
}

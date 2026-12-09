import 'package:flutter/material.dart';

/// Computed path and proportional dimensions for a bottle silhouette.
class BottleShapeSpec {
  final Path path;
  final double lipWidth;
  final double lipHeight;
  final double neckWidth;
  final double neckHeight;
  final double bodyTop;

  const BottleShapeSpec({
    required this.path,
    required this.lipWidth,
    required this.lipHeight,
    required this.neckWidth,
    required this.neckHeight,
    required this.bodyTop,
  });
}

/// Shared silhouette builder for [BottlePainter] and [BottleCompletionPainter]
/// so bottle shapes, liquid clipping, borders, and completion caps align accurately.
class BottleShapeGeometry {
  BottleShapeGeometry._();

  static BottleShapeSpec build({
    required Size size,
    required String shapeType,
    required bool isTallMulticolor,
  }) {
    final w = size.width;
    final h = size.height;
    final lipHeight = isTallMulticolor ? 6.0 : h * 0.035;
    final neckHeight = isTallMulticolor ? 20.0 : h * 0.12;
    final bodyTop = isTallMulticolor ? 34.0 : (neckHeight + h * 0.06);
    final bodyH = (h - bodyTop).clamp(1.0, double.infinity);

    switch (shapeType) {
      case 'potion':
        final neckWidth = w * 0.34;
        final lipWidth = w * 0.48;
        final nl = (w - neckWidth) / 2;
        final nr = (w + neckWidth) / 2;
        final ll = (w - lipWidth) / 2;
        final lr = (w + lipWidth) / 2;
        final bulbPeakY = bodyTop + bodyH * 0.48;
        final baseInset = w * 0.22;

        final path = Path()
          ..moveTo(ll, lipHeight)
          ..lineTo(nl, neckHeight)
          ..cubicTo(
            nl,
            bodyTop + bodyH * 0.04,
            0,
            bodyTop + bodyH * 0.18,
            0,
            bulbPeakY,
          )
          ..cubicTo(
            0,
            bodyTop + bodyH * 0.78,
            baseInset * 0.45,
            h,
            baseInset,
            h,
          )
          ..lineTo(w - baseInset, h)
          ..cubicTo(
            w - baseInset * 0.45,
            h,
            w,
            bodyTop + bodyH * 0.78,
            w,
            bulbPeakY,
          )
          ..cubicTo(
            w,
            bodyTop + bodyH * 0.18,
            nr,
            bodyTop + bodyH * 0.04,
            nr,
            neckHeight,
          )
          ..lineTo(lr, lipHeight)
          ..close();

        return BottleShapeSpec(
          path: path,
          lipWidth: lipWidth,
          lipHeight: lipHeight,
          neckWidth: neckWidth,
          neckHeight: neckHeight,
          bodyTop: bodyTop,
        );

      case 'diamond':
        final neckWidth = w * 0.38;
        final lipWidth = w * 0.52;
        final nl = (w - neckWidth) / 2;
        final nr = (w + neckWidth) / 2;
        final ll = (w - lipWidth) / 2;
        final lr = (w + lipWidth) / 2;
        final shoulderY = bodyTop + bodyH * 0.16;
        final waistY = bodyTop + bodyH * 0.48;
        final lowerCornerY = bodyTop + bodyH * 0.80;
        final baseInset = w * 0.24;

        final path = Path()
          ..moveTo(ll, lipHeight)
          ..lineTo(nl, neckHeight)
          ..lineTo(w * 0.02, shoulderY)
          ..lineTo(0, waistY)
          ..lineTo(w * 0.05, lowerCornerY)
          ..lineTo(baseInset, h)
          ..lineTo(w - baseInset, h)
          ..lineTo(w * 0.95, lowerCornerY)
          ..lineTo(w, waistY)
          ..lineTo(w * 0.98, shoulderY)
          ..lineTo(nr, neckHeight)
          ..lineTo(lr, lipHeight)
          ..close();

        return BottleShapeSpec(
          path: path,
          lipWidth: lipWidth,
          lipHeight: lipHeight,
          neckWidth: neckWidth,
          neckHeight: neckHeight,
          bodyTop: bodyTop,
        );

      case 'amphora':
        final neckWidth = w * 0.40;
        final lipWidth = w * 0.54;
        final nl = (w - neckWidth) / 2;
        final nr = (w + neckWidth) / 2;
        final ll = (w - lipWidth) / 2;
        final lr = (w + lipWidth) / 2;
        final upperBulgeY = bodyTop + bodyH * 0.17;
        final waistY = bodyTop + bodyH * 0.49;
        final lowerBulgeY = bodyTop + bodyH * 0.79;
        final waistInset = w * 0.14;
        final baseInset = w * 0.20;

        final path = Path()
          ..moveTo(ll, lipHeight)
          ..lineTo(nl, neckHeight)
          ..quadraticBezierTo(
            0,
            neckHeight + (upperBulgeY - neckHeight) * 0.55,
            0,
            upperBulgeY,
          )
          ..cubicTo(
            0,
            upperBulgeY + bodyH * 0.12,
            waistInset,
            waistY - bodyH * 0.12,
            waistInset,
            waistY,
          )
          ..cubicTo(
            waistInset,
            waistY + bodyH * 0.12,
            0,
            lowerBulgeY - bodyH * 0.12,
            0,
            lowerBulgeY,
          )
          ..quadraticBezierTo(0, h, baseInset, h)
          ..lineTo(w - baseInset, h)
          ..quadraticBezierTo(w, h, w, lowerBulgeY)
          ..cubicTo(
            w,
            lowerBulgeY - bodyH * 0.12,
            w - waistInset,
            waistY + bodyH * 0.12,
            w - waistInset,
            waistY,
          )
          ..cubicTo(
            w - waistInset,
            waistY - bodyH * 0.12,
            w,
            upperBulgeY + bodyH * 0.12,
            w,
            upperBulgeY,
          )
          ..quadraticBezierTo(
            w,
            neckHeight + (upperBulgeY - neckHeight) * 0.55,
            nr,
            neckHeight,
          )
          ..lineTo(lr, lipHeight)
          ..close();

        return BottleShapeSpec(
          path: path,
          lipWidth: lipWidth,
          lipHeight: lipHeight,
          neckWidth: neckWidth,
          neckHeight: neckHeight,
          bodyTop: bodyTop,
        );

      case 'teardrop':
        final neckWidth = w * 0.32;
        final lipWidth = w * 0.46;
        final nl = (w - neckWidth) / 2;
        final nr = (w + neckWidth) / 2;
        final ll = (w - lipWidth) / 2;
        final lr = (w + lipWidth) / 2;
        final widestY = bodyTop + bodyH * 0.66;
        final baseInset = w * 0.24;

        final path = Path()
          ..moveTo(ll, lipHeight)
          ..lineTo(nl, neckHeight)
          ..cubicTo(
            nl * 0.85,
            bodyTop + bodyH * 0.20,
            0,
            bodyTop + bodyH * 0.40,
            0,
            widestY,
          )
          ..cubicTo(
            0,
            bodyTop + bodyH * 0.90,
            baseInset * 0.45,
            h,
            baseInset,
            h,
          )
          ..lineTo(w - baseInset, h)
          ..cubicTo(
            w - baseInset * 0.45,
            h,
            w,
            bodyTop + bodyH * 0.90,
            w,
            widestY,
          )
          ..cubicTo(
            w,
            bodyTop + bodyH * 0.40,
            w - nl * 0.85,
            bodyTop + bodyH * 0.20,
            nr,
            neckHeight,
          )
          ..lineTo(lr, lipHeight)
          ..close();

        return BottleShapeSpec(
          path: path,
          lipWidth: lipWidth,
          lipHeight: lipHeight,
          neckWidth: neckWidth,
          neckHeight: neckHeight,
          bodyTop: bodyTop,
        );

      case 'hexagon':
        final neckWidth = w * 0.42;
        final lipWidth = w * 0.54;
        final nl = (w - neckWidth) / 2;
        final nr = (w + neckWidth) / 2;
        final ll = (w - lipWidth) / 2;
        final lr = (w + lipWidth) / 2;
        final topCornerY = bodyTop + bodyH * 0.10;
        final bottomCornerY = bodyTop + bodyH * 0.86;
        final baseInset = w * 0.18;

        final path = Path()
          ..moveTo(ll, lipHeight)
          ..lineTo(nl, neckHeight)
          ..lineTo(w * 0.02, topCornerY)
          ..lineTo(w * 0.02, bottomCornerY)
          ..lineTo(baseInset, h)
          ..lineTo(w - baseInset, h)
          ..lineTo(w * 0.98, bottomCornerY)
          ..lineTo(w * 0.98, topCornerY)
          ..lineTo(nr, neckHeight)
          ..lineTo(lr, lipHeight)
          ..close();

        return BottleShapeSpec(
          path: path,
          lipWidth: lipWidth,
          lipHeight: lipHeight,
          neckWidth: neckWidth,
          neckHeight: neckHeight,
          bodyTop: bodyTop,
        );

      case 'classic':
      default:
        final neckWidth = w * 0.44;
        final lipWidth = w * 0.56;
        final cornerRadius = isTallMulticolor ? w * 0.24 : w * 0.28;

        final path = Path()
          ..moveTo((w - lipWidth) / 2, lipHeight)
          ..lineTo((w - neckWidth) / 2, neckHeight)
          ..quadraticBezierTo(
            0,
            neckHeight + (bodyTop - neckHeight) * 0.5,
            0,
            bodyTop,
          )
          ..lineTo(0, h - cornerRadius)
          ..quadraticBezierTo(0, h, cornerRadius, h)
          ..lineTo(w - cornerRadius, h)
          ..quadraticBezierTo(w, h, w, h - cornerRadius)
          ..lineTo(w, bodyTop)
          ..quadraticBezierTo(
            w,
            neckHeight + (bodyTop - neckHeight) * 0.5,
            (w + neckWidth) / 2,
            neckHeight,
          )
          ..lineTo((w + lipWidth) / 2, lipHeight)
          ..close();

        return BottleShapeSpec(
          path: path,
          lipWidth: lipWidth,
          lipHeight: lipHeight,
          neckWidth: neckWidth,
          neckHeight: neckHeight,
          bodyTop: bodyTop,
        );
    }
  }
}

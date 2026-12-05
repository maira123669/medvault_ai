
import 'package:flutter/material.dart';

class MedVaultLogo extends StatelessWidget {
  final double size;
  final Color logoColor;
  final bool showFrame;
  final Color? frameColor;

  const MedVaultLogo({
    super.key,
    this.size = 80.0,
    this.logoColor = Colors.white,
    this.showFrame = true,
    this.frameColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: MedVaultLogoPainter(
          logoColor: logoColor,
          showFrame: showFrame,
          frameColor: frameColor ?? logoColor.withValues(alpha: 0.25),
        ),
      ),
    );
  }
}

class MedVaultLogoPainter extends CustomPainter {
  final Color logoColor;
  final bool showFrame;
  final Color frameColor;

  MedVaultLogoPainter({
    required this.logoColor,
    required this.showFrame,
    required this.frameColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Draw frame corner brackets.
    if (showFrame) {
      final framePaint = Paint()
        ..color = frameColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round;

      final bracketLen = w * 0.18;
      final cornerRadius = w * 0.18;
      final inset = w * 0.05;

      // Top-left corner.
      final pathTL = Path()
        ..moveTo(inset, inset + bracketLen)
        ..lineTo(inset, inset + cornerRadius)
        ..arcToPoint(
          Offset(inset + cornerRadius, inset),
          radius: Radius.circular(cornerRadius),
        )
        ..lineTo(inset + bracketLen, inset);

      canvas.drawPath(pathTL, framePaint);

      // Top-right corner.
      final pathTR = Path()
        ..moveTo(w - inset - bracketLen, inset)
        ..lineTo(w - inset - cornerRadius, inset)
        ..arcToPoint(
          Offset(w - inset, inset + cornerRadius),
          radius: Radius.circular(cornerRadius),
        )
        ..lineTo(w - inset, inset + bracketLen);

      canvas.drawPath(pathTR, framePaint);

      // Bottom-left corner.
      final pathBL = Path()
        ..moveTo(inset, h - inset - bracketLen)
        ..lineTo(inset, h - inset - cornerRadius)
        ..arcToPoint(
          Offset(inset + cornerRadius, h - inset),
          radius: Radius.circular(cornerRadius),
          clockwise: false,
        )
        ..lineTo(inset + bracketLen, h - inset);

      canvas.drawPath(pathBL, framePaint);

      // Bottom-right corner.
      final pathBR = Path()
        ..moveTo(w - inset - bracketLen, h - inset)
        ..lineTo(w - inset - cornerRadius, h - inset)
        ..arcToPoint(
          Offset(w - inset, h - inset - cornerRadius),
          radius: Radius.circular(cornerRadius),
          clockwise: false,
        )
        ..lineTo(w - inset, h - inset - bracketLen);

      canvas.drawPath(pathBR, framePaint);
    }

    // Draw the stylized MedVault M logo.
    final logoPaint = Paint()
      ..color = logoColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final logoPath = Path();

    final startX = w * 0.28;
    final endX = w * 0.72;
    final topY = h * 0.32;
    final bottomY = h * 0.68;
    final midY = h * 0.50;
    final midX = w * 0.50;

    logoPath
      ..moveTo(startX, bottomY)
      ..lineTo(startX, topY)
      ..lineTo(midX, midY)
      ..lineTo(endX, topY)
      ..lineTo(endX, bottomY);

    canvas.drawPath(logoPath, logoPaint);
  }

  @override
  bool shouldRepaint(covariant MedVaultLogoPainter oldDelegate) {
    return oldDelegate.logoColor != logoColor ||
        oldDelegate.showFrame != showFrame ||
        oldDelegate.frameColor != frameColor;
  }
}

import 'package:flutter/material.dart';
import '../../core/theme.dart';

class FrameXLogo extends StatelessWidget {
  final double size;
  final bool? isDark;
  final bool useGradient;
  final Color? color;

  const FrameXLogo({
    super.key,
    this.size = 24.0,
    this.isDark,
    this.useGradient = true,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bool effectiveIsDark = isDark ?? context.isDarkMode;

    return CustomPaint(
      size: Size(size, size),
      painter: _FrameXLogoPainter(
        isDark: effectiveIsDark,
        useGradient: useGradient,
        color: color ?? context.colors.primary,
      ),
    );
  }
}

class _FrameXLogoPainter extends CustomPainter {
  final bool isDark;
  final bool useGradient;
  final Color color;

  _FrameXLogoPainter({
    required this.isDark,
    required this.useGradient,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / 100.0;
    final double scaleY = size.height / 100.0;

    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * scaleX
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Color faceColorLeft = isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5);
    final Color faceColorRight = isDark ? const Color(0xFF18181B) : const Color(0xFFE4E4E7);
    final Color strokeColor = isDark ? const Color(0xFFF4F4F5) : const Color(0xFF09090B);

    linePaint.color = strokeColor;

    final Offset pLeft = Offset(15 * scaleX, 45 * scaleY);
    final Offset pRight = Offset(85 * scaleX, 45 * scaleY);
    final Offset pCenter = Offset(50 * scaleX, 63 * scaleY);
    final Offset pBottom = Offset(50 * scaleX, 93 * scaleY);
    final Offset pLeftBottom = Offset(15 * scaleX, 75 * scaleY);
    final Offset pRightBottom = Offset(85 * scaleX, 75 * scaleY);

    final Offset pInnerTop = Offset(50 * scaleX, 27 * scaleY);
    final Path innerTop = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..lineTo(pInnerTop.dx, pInnerTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pCenter.dx, pCenter.dy)
      ..close();

    final Gradient innerGradient = LinearGradient(
      colors: isDark
          ? [
              const Color(0xFF818CF8),
              const Color(0xFF6366F1),
            ]
          : [
              const Color(0xFF6366F1),
              const Color(0xFF818CF8),
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    fillPaint.shader = innerGradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(innerTop, fillPaint);
    fillPaint.shader = null;

    final Path leftFace = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..lineTo(pCenter.dx, pCenter.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeftBottom.dx, pLeftBottom.dy)
      ..close();
    fillPaint.color = faceColorLeft;
    canvas.drawPath(leftFace, fillPaint);

    final Path rightFace = Path()
      ..moveTo(pCenter.dx, pCenter.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pRightBottom.dx, pRightBottom.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..close();
    fillPaint.color = faceColorRight;
    canvas.drawPath(rightFace, fillPaint);

    canvas.drawPath(leftFace, linePaint);
    canvas.drawPath(rightFace, linePaint);

    final double shift = 20 * scaleY;
    final Offset fLeft = Offset(15 * scaleX, pLeft.dy - shift);
    final Offset fRight = Offset(85 * scaleX, pRight.dy - shift);
    final Offset fCenter = Offset(50 * scaleX, pCenter.dy - shift);
    final Offset fTop = Offset(50 * scaleX, pInnerTop.dy - shift);

    final double thickness = 4 * scaleY;
    final Path capLeft = Path()
      ..moveTo(fLeft.dx, fLeft.dy)
      ..lineTo(fCenter.dx, fCenter.dy)
      ..lineTo(fCenter.dx, fCenter.dy + thickness)
      ..lineTo(fLeft.dx, fLeft.dy + thickness)
      ..close();

    final Path capRight = Path()
      ..moveTo(fCenter.dx, fCenter.dy)
      ..lineTo(fRight.dx, fRight.dy)
      ..lineTo(fRight.dx, fRight.dy + thickness)
      ..lineTo(fCenter.dx, fCenter.dy + thickness)
      ..close();

    fillPaint.color = isDark ? const Color(0xFF4338CA) : const Color(0xFF3730A3);
    canvas.drawPath(capLeft, fillPaint);
    fillPaint.color = isDark ? const Color(0xFF3730A3) : const Color(0xFF312E81);
    canvas.drawPath(capRight, fillPaint);

    final Path capTop = Path()
      ..moveTo(fLeft.dx, fLeft.dy)
      ..lineTo(fTop.dx, fTop.dy)
      ..lineTo(fRight.dx, fRight.dy)
      ..lineTo(fCenter.dx, fCenter.dy)
      ..close();

    const Gradient capGradient = LinearGradient(
      colors: <Color>[
        Color(0xFF6366F1),
        Color(0xFF818CF8),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    fillPaint.shader = capGradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(capTop, fillPaint);
    fillPaint.shader = null;

    final Path capOutline = Path()
      ..moveTo(fLeft.dx, fLeft.dy)
      ..lineTo(fTop.dx, fTop.dy)
      ..lineTo(fRight.dx, fRight.dy)
      ..lineTo(fRight.dx, fRight.dy + thickness)
      ..lineTo(fCenter.dx, fCenter.dy + thickness)
      ..lineTo(fLeft.dx, fLeft.dy + thickness)
      ..close();
    canvas.drawPath(capOutline, linePaint);
    canvas.drawLine(fLeft, fCenter, linePaint);
    canvas.drawLine(fRight, fCenter, linePaint);
    canvas.drawLine(fCenter, Offset(fCenter.dx, fCenter.dy + thickness), linePaint);
  }

  @override
  bool shouldRepaint(covariant _FrameXLogoPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.useGradient != useGradient ||
        oldDelegate.color != color;
  }
}

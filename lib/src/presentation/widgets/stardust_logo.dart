import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;
import '../../core/theme.dart';

class StardustLogo extends StatelessWidget {

  final double size;

  final bool? isDark;
  

  final bool useGradient;

  final Color? color;

  const StardustLogo({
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
      painter: _StardustLogoPainter(
        isDark: effectiveIsDark,
        useGradient: useGradient,
        color: color ?? Theme.of(context).iconTheme.color ?? Colors.black,
      ),
    );
  }
}

class _StardustLogoPainter extends CustomPainter {
  final bool isDark;
  final bool useGradient;
  final Color color;

  _StardustLogoPainter({
    required this.isDark,
    required this.useGradient,
    required this.color,
  });

  Path _buildStarPath(Size size) {
    final double scaleX = size.width / 100.0;
    final double scaleY = size.height / 100.0;

    final path = Path();
    path.moveTo(48 * scaleX, 3 * scaleY);
    path.quadraticBezierTo(50 * scaleX, 0 * scaleY, 52 * scaleX, 3 * scaleY);
    path.cubicTo(
      60 * scaleX, 20 * scaleY,
      80 * scaleX, 42 * scaleY,
      97 * scaleX, 48 * scaleY,
    );
    path.quadraticBezierTo(100 * scaleX, 50 * scaleY, 97 * scaleX, 52 * scaleY);
    path.cubicTo(
      80 * scaleX, 60 * scaleY,
      60 * scaleX, 80 * scaleY,
      52 * scaleX, 97 * scaleY,
    );
    path.quadraticBezierTo(50 * scaleX, 100 * scaleY, 48 * scaleX, 97 * scaleY);
    path.cubicTo(
      40 * scaleX, 80 * scaleY,
      20 * scaleX, 60 * scaleY,
      3 * scaleX, 52 * scaleY,
    );
    path.quadraticBezierTo(0 * scaleX, 50 * scaleY, 3 * scaleX, 48 * scaleY);
    path.cubicTo(
      20 * scaleX, 40 * scaleY,
      40 * scaleX, 20 * scaleY,
      48 * scaleX, 3 * scaleY,
    );
    path.close();

    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path mainPath = _buildStarPath(size);

    final double cx = size.width / 2;
    final double cy = size.height / 2;

    final Matrix4 transformMatrix = Matrix4.identity()
      ..translateByVector3(Vector3(cx, cy, 0.0))
      ..rotateZ(45 * math.pi / 180)
      ..scaleByVector3(Vector3(0.42, 0.42, 1.0))
      ..translateByVector3(Vector3(-cx, -cy, 0.0));

    final Path innerPath = mainPath.transform(transformMatrix.storage);

    final Path finalShapePath = Path.combine(
      PathOperation.difference,
      mainPath,
      innerPath,
    );

    final Paint paint = Paint()..style = PaintingStyle.fill;

    if (useGradient) {
      if (isDark) {

        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF4F4F5),
            Color(0xFFD4D4D8),
            Color(0xFFA1A1AA),
            Color(0xFFD4D4D8),
            Color(0xFFF4F4F5),
          ],
          stops: [0.0, 0.35, 0.50, 0.65, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      } else {

        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF09090B),
            Color(0xFF27272A),
            Color(0xFF52525B),
            Color(0xFF27272A),
            Color(0xFF09090B),
          ],
          stops: [0.0, 0.35, 0.50, 0.65, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      }
    } else {
      paint.color = color;
    }

    canvas.drawPath(finalShapePath, paint);
  }

  @override
  bool shouldRepaint(covariant _StardustLogoPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.useGradient != useGradient ||
        oldDelegate.color != color;
  }
}

class StardustBranding extends StatelessWidget {
  final double logoSize;
  final double textSize;
  final double spacing;
  final bool? isDark;

  final Color? color;

  const StardustBranding({
    super.key,
    this.logoSize = 24.0,
    this.textSize = 24.0,
    this.spacing = 8.0,
    this.isDark,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        StardustLogo(
          size: logoSize,
          isDark: isDark,
          useGradient: color == null,
          color: color,
        ),
        SizedBox(width: spacing),
        StardustText(fontSize: textSize, isDark: isDark, color: color),
      ],
    );
  }
}

class StardustText extends StatelessWidget {

  final double fontSize;

  final bool? isDark;

  final Color? color;

  const StardustText({super.key, this.fontSize = 24.0, this.isDark, this.color});

  @override
  Widget build(BuildContext context) {
    final bool effectiveIsDark = isDark ?? context.isDarkMode;

    final Gradient gradient = effectiveIsDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF4F4F5),
              Color(0xFFD4D4D8),
              Color(0xFFA1A1AA),
              Color(0xFFD4D4D8),
              Color(0xFFF4F4F5),
            ],
            stops: [0.0, 0.35, 0.50, 0.65, 1.0],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF09090B),
              Color(0xFF27272A),
              Color(0xFF52525B),
              Color(0xFF27272A),
              Color(0xFF09090B),
            ],
            stops: [0.0, 0.35, 0.50, 0.65, 1.0],
          );

    if (color != null) {
      return Text(
        'Stardust',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.01 * fontSize,
          color: color,
        ),
      );
    }

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        'Stardust',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.01 * fontSize,
          color: Colors.white,
        ),
      ),
    );
  }
}

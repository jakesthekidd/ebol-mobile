import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../domain/signature_model.dart';

class SignatureRenderer extends StatelessWidget {
  const SignatureRenderer({
    super.key,
    required this.signature,
    this.color = Colors.black,
  });

  final SignatureData signature;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (signature.type == SignatureType.typed && signature.typedName != null) {
      return FittedBox(
        fit: BoxFit.contain,
        child: Text(
          signature.typedName!,
          style: GoogleFonts.dancingScript(
            fontSize: 48,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      );
    }

    if (signature.type == SignatureType.typedValue &&
        signature.typedValue != null) {
      return FittedBox(
        fit: BoxFit.contain,
        child: Text(
          signature.typedValue!,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: color,
            letterSpacing: -0.3,
          ),
        ),
      );
    }

    return CustomPaint(
      painter: _StrokePainter(strokes: signature.strokes, color: color),
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter({required this.strokes, required this.color});

  final List<List<Offset>> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (strokes.isEmpty) return;

    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final stroke in strokes) {
      for (final p in stroke) {
        if (p.dx < minX) minX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy > maxY) maxY = p.dy;
      }
    }

    final strokeW = maxX - minX;
    final strokeH = maxY - minY;
    if (strokeW <= 0 || strokeH <= 0) return;

    final scaleX = size.width / (strokeW + 10);
    final scaleY = size.height / (strokeH + 10);
    final s = scaleX < scaleY ? scaleX : scaleY;

    final offsetX = (size.width - strokeW * s) / 2 - minX * s;
    final offsetY = (size.height - strokeH * s) / 2 - minY * s;

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(s);

    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0 / s;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length - 1; i++) {
        final p0 = stroke[i];
        final p1 = stroke[i + 1];
        path.quadraticBezierTo(p0.dx, p0.dy, (p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      }
      path.lineTo(stroke.last.dx, stroke.last.dy);
      canvas.drawPath(path, paint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) =>
      strokes != oldDelegate.strokes || color != oldDelegate.color;
}

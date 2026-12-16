// Lana, la oveja detective, vestida como Sherlock Holmes (dibujada con código).
import 'dart:math';
import 'package:flutter/material.dart';

class LanaDetective extends StatelessWidget {
  final double size;
  const LanaDetective({super.key, this.size = 120});
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: CustomPaint(painter: _LanaPainter()));
}

class _LanaPainter extends CustomPainter {
  @override
  void paint(Canvas cv, Size sz) {
    cv.scale(sz.width / 200, sz.height / 200);
    Paint f(Color c) => Paint()..color = c;
    Paint st(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    // Lana (cuerpo esponjoso)
    final wool = f(const Color(0xFFFAFAFA));
    final woolEdge = st(const Color(0xFFCFD8DC), 1.5);
    for (var i = 0; i < 10; i++) {
      final a = i * 2 * pi / 10;
      final c = Offset(100 + 50 * cos(a), 142 + 38 * sin(a));
      cv.drawCircle(c, 24, wool);
      cv.drawCircle(c, 24, woolEdge);
    }
    cv.drawOval(Rect.fromCenter(center: const Offset(100, 142), width: 104, height: 80), wool);

    // Capa a cuadros (estilo Sherlock)
    final cape = Path()
      ..moveTo(62, 118)
      ..quadraticBezierTo(100, 134, 138, 118)
      ..lineTo(152, 186)
      ..quadraticBezierTo(100, 196, 48, 186)
      ..close();
    cv.drawPath(cape, f(const Color(0xFF9C7A54)));
    cv.save();
    cv.clipPath(cape);
    final grid = st(const Color(0xFF6D4C2F), 2);
    for (var x = 40.0; x < 170; x += 14) {
      cv.drawLine(Offset(x, 110), Offset(x + 6, 200), grid);
    }
    for (var y = 120.0; y < 200; y += 14) {
      cv.drawLine(Offset(40, y), Offset(170, y + 4), grid);
    }
    cv.restore();
    cv.drawPath(cape, st(const Color(0xFF5D4037), 2.5));
    cv.drawCircle(const Offset(100, 132), 3.5, f(const Color(0xFF3E2723)));

    // Orejas
    for (final dx in [-1.0, 1.0]) {
      cv.save();
      cv.translate(100 + dx * 38, 84);
      cv.rotate(dx * 0.5);
      cv.drawOval(Rect.fromCenter(center: Offset.zero, width: 26, height: 14), f(const Color(0xFF4A4443)));
      cv.drawOval(Rect.fromCenter(center: Offset.zero, width: 15, height: 7), f(const Color(0xFFF4B6B6)));
      cv.restore();
    }
    // Cara
    cv.drawOval(Rect.fromCenter(center: const Offset(100, 88), width: 60, height: 68), f(const Color(0xFF4A4443)));
    // Ojos
    for (final x in [88.0, 112.0]) {
      cv.drawCircle(Offset(x, 86), 8, f(Colors.white));
      cv.drawCircle(Offset(x + 2.5, 87), 4, f(Colors.black));
      cv.drawCircle(Offset(x + 3.5, 85.5), 1.3, f(Colors.white));
    }
    // Nariz y boca
    cv.drawOval(Rect.fromCenter(center: const Offset(100, 104), width: 12, height: 8), f(const Color(0xFF2B2626)));
    cv.drawArc(Rect.fromCenter(center: const Offset(100, 110), width: 22, height: 12), 0.2, 2.7, false,
        st(const Color(0xFF2B2626), 2));

    // Gorra "deerstalker"
    final dome = Path()
      ..moveTo(66, 70)
      ..quadraticBezierTo(70, 26, 100, 26)
      ..quadraticBezierTo(130, 26, 134, 70)
      ..close();
    cv.drawPath(dome, f(const Color(0xFFB08D57)));
    cv.save();
    cv.clipPath(dome);
    final chk = st(const Color(0xFF8A6A3A), 2);
    for (var x = 60.0; x < 140; x += 9) {
      cv.drawLine(Offset(x, 20), Offset(x, 76), chk);
    }
    for (var y = 28.0; y < 76; y += 9) {
      cv.drawLine(Offset(60, y), Offset(140, y), chk);
    }
    cv.restore();
    cv.drawPath(dome, st(const Color(0xFF5D4037), 2.5));
    // visera y orejeras
    cv.drawOval(Rect.fromCenter(center: const Offset(100, 72), width: 74, height: 13), f(const Color(0xFF7B5B35)));
    for (final dx in [-1.0, 1.0]) {
      cv.drawOval(
          Rect.fromCenter(center: Offset(100 + dx * 35, 62), width: 12, height: 22), f(const Color(0xFFB08D57)));
      cv.drawOval(Rect.fromCenter(center: Offset(100 + dx * 35, 62), width: 12, height: 22),
          st(const Color(0xFF5D4037), 1.8));
    }
    cv.drawCircle(const Offset(100, 25), 4.5, f(const Color(0xFF7B5B35)));

    // Pipa
    cv.drawLine(const Offset(106, 112), const Offset(128, 120), st(const Color(0xFF5D4037), 4));
    final bowl = Path()
      ..moveTo(126, 112)
      ..lineTo(142, 112)
      ..lineTo(140, 126)
      ..quadraticBezierTo(134, 130, 128, 126)
      ..close();
    cv.drawPath(bowl, f(const Color(0xFF6D4C41)));
    cv.drawArc(Rect.fromCenter(center: const Offset(140, 100), width: 12, height: 14), 0, 3.5, false,
        st(const Color(0x88B0BEC5), 2.5));

    // Lupa
    cv.drawLine(const Offset(146, 156), const Offset(126, 178), st(const Color(0xFF5D4037), 7));
    cv.drawCircle(const Offset(160, 140), 21, f(const Color(0x6690CAF9)));
    cv.drawCircle(const Offset(160, 140), 21, st(const Color(0xFFC9A227), 5));
    cv.drawArc(Rect.fromCenter(center: const Offset(160, 140), width: 24, height: 24), 3.4, 1.2, false,
        st(Colors.white70, 3));
    cv.drawCircle(const Offset(125, 179), 7.5, f(const Color(0xFF4A4443)));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// Dibujo de la cocina y de los recipientes (todo con formas, sin imágenes).
import 'dart:math';
import 'package:flutter/material.dart' hide Step;

const double kSW = 960;
const double kSH = 320;
const double kBase = 240; // línea de la encimera
const List<double> kBurnerX = [628, 680, 732, 784];
const List<double> kMesaX = [410, 462, 514, 566];

void drawText(Canvas c, String s, Offset o, double size, Color col,
    {bool center = true, FontWeight w = FontWeight.w600}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontSize: size, color: col, fontWeight: w)),
    textDirection: TextDirection.ltr,
  )..layout();
  c.drawParagraphLike(tp, o, center);
}

extension _TP on Canvas {
  void drawParagraphLike(TextPainter tp, Offset o, bool center) {
    tp.paint(this, center ? Offset(o.dx - tp.width / 2, o.dy) : o);
  }
}

class KitchenPainter extends CustomPainter {
  final double t;
  final List<bool> litBurners;
  final bool ovenLit;
  const KitchenPainter(this.t, this.litBurners, this.ovenLit);

  @override
  void paint(Canvas c, Size size) {
    // pared con azulejos
    c.drawRect(const Rect.fromLTWH(0, 0, kSW, kBase), Paint()..color = const Color(0xFFFFF3C4));
    final tile = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (var x = 0.0; x < kSW; x += 40) {
      c.drawLine(Offset(x, 0), Offset(x, kBase), tile);
    }
    for (var y = 0.0; y < kBase; y += 40) {
      c.drawLine(Offset(0, y), Offset(kSW, y), tile);
    }
    // ventana
    final win = RRect.fromRectAndRadius(const Rect.fromLTWH(330, 18, 110, 78), const Radius.circular(8));
    c.drawRRect(win, Paint()..color = const Color(0xFF8D6E63));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(336, 24, 98, 66), const Radius.circular(5)),
        Paint()..color = const Color(0xFF81D4FA));
    c.drawLine(const Offset(385, 24), const Offset(385, 90), Paint()..color = const Color(0xFF8D6E63)..strokeWidth = 4);
    c.drawCircle(const Offset(360, 48), 10, Paint()..color = const Color(0xFFFFF59D));
    // campana de la estufa
    final hood = Path()
      ..moveTo(612, 110)
      ..lineTo(802, 110)
      ..lineTo(786, 56)
      ..lineTo(628, 56)
      ..close();
    c.drawPath(hood, Paint()..color = const Color(0xFF78909C));
    c.drawRect(const Rect.fromLTWH(660, 20, 94, 38), Paint()..color = const Color(0xFF90A4AE));
    c.drawRect(const Rect.fromLTWH(612, 108, 190, 6), Paint()..color = const Color(0xFF546E7A));
    // mueble de abajo
    c.drawRect(const Rect.fromLTWH(144, kBase + 16, 452, 64), Paint()..color = const Color(0xFFA1887F));
    for (var i = 0; i < 5; i++) {
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(150 + i * 90.0, kBase + 22, 84, 52), const Radius.circular(5));
      c.drawRRect(r, Paint()..color = const Color(0xFF8D6E63));
      c.drawRRect(r, Paint()..color = const Color(0x33FFFFFF)..style = PaintingStyle.stroke..strokeWidth = 2);
    }
    // encimera
    c.drawRect(const Rect.fromLTWH(144, kBase, 816, 16), Paint()..color = const Color(0xFFECEFF1));
    c.drawRect(const Rect.fromLTWH(144, kBase + 12, 816, 4), Paint()..color = const Color(0xFFB0BEC5));
    // refrigerador
    final fr = RRect.fromRectAndRadius(const Rect.fromLTWH(6, 10, 130, 306), const Radius.circular(12));
    c.drawRRect(fr, Paint()..color = const Color(0xFFECEFF1));
    c.drawRRect(fr, Paint()..color = const Color(0xFF90A4AE)..style = PaintingStyle.stroke..strokeWidth = 3);
    c.drawLine(const Offset(10, 112), const Offset(132, 112), Paint()..color = const Color(0xFF90A4AE)..strokeWidth = 3);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(112, 44, 8, 50), const Radius.circular(4)),
        Paint()..color = const Color(0xFF78909C));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(112, 132, 8, 70), const Radius.circular(4)),
        Paint()..color = const Color(0xFF78909C));
    drawText(c, '🧊', const Offset(60, 46), 34, Colors.black);
    drawText(c, 'Refrigerador', const Offset(66, 240), 13, const Color(0xFF455A64));
    // alacena
    final al = RRect.fromRectAndRadius(const Rect.fromLTWH(148, 10, 172, 92), const Radius.circular(8));
    c.drawRRect(al, Paint()..color = const Color(0xFFA1887F));
    c.drawRRect(al, Paint()..color = const Color(0xFF6D4C41)..style = PaintingStyle.stroke..strokeWidth = 3);
    c.drawLine(const Offset(234, 12), const Offset(234, 100), Paint()..color = const Color(0xFF6D4C41)..strokeWidth = 3);
    drawText(c, '🥫🍚', const Offset(190, 24), 22, Colors.black);
    drawText(c, '🍬🧂', const Offset(278, 24), 22, Colors.black);
    drawText(c, 'Alacena', const Offset(234, 68), 14, Colors.white);
    // frutero
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(152, kBase - 28, 86, 28), const Radius.circular(10)),
        Paint()..color = const Color(0xFFBCAAA4));
    drawText(c, '🍎🍌🥕', const Offset(195, kBase - 58), 22, Colors.black);
    drawText(c, 'Frutero', const Offset(195, kBase - 24), 12, const Color(0xFF4E342E));
    // tabla de cortar
    final board = RRect.fromRectAndRadius(const Rect.fromLTWH(250, kBase - 20, 128, 20), const Radius.circular(5));
    c.drawRRect(board, Paint()..color = const Color(0xFFFFCC80));
    c.drawRRect(board, Paint()..color = const Color(0xFFEF6C00)..style = PaintingStyle.stroke..strokeWidth = 2);
    drawText(c, 'Tabla de cortar', const Offset(314, kBase - 17), 10, const Color(0xFF6D4C41));
    // mesa
    drawText(c, 'Mesa', const Offset(488, kBase + 2), 11, const Color(0xFF607D8B));
    // cajón y gabinete
    final dr = Paint()..color = const Color(0xFFD7CCC8);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(156, kBase + 26, 88, 44), const Radius.circular(5)), dr);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(250, kBase + 26, 116, 44), const Radius.circular(5)), dr);
    drawText(c, '🍴 Cajón', const Offset(200, kBase + 36), 14, const Color(0xFF4E342E));
    drawText(c, '🍳 Gabinete', const Offset(308, kBase + 36), 13, const Color(0xFF4E342E));
    // estufa
    c.drawRect(const Rect.fromLTWH(600, kBase, 214, 80), Paint()..color = const Color(0xFFCFD8DC));
    c.drawRect(const Rect.fromLTWH(600, kBase, 214, 8), Paint()..color = const Color(0xFF37474F));
    for (var i = 0; i < 4; i++) {
      final cx = kBurnerX[i];
      c.drawOval(Rect.fromCenter(center: Offset(cx, kBase + 3), width: 46, height: 9),
          Paint()..color = const Color(0xFF263238));
      if (litBurners[i]) {
        for (var k = 0; k < 7; k++) {
          final a = k / 7 * pi * 2;
          final h = 6 + 4 * sin(t * 18 + k * 1.9);
          final fx = cx + cos(a) * 17;
          c.drawOval(Rect.fromCenter(center: Offset(fx, kBase + 2 - h / 2), width: 5, height: h),
              Paint()..color = const Color(0xFFFF7043));
          c.drawOval(Rect.fromCenter(center: Offset(fx, kBase + 3 - h / 3), width: 3, height: h * 0.6),
              Paint()..color = const Color(0xFFFFEE58));
        }
      }
      // perilla
      final kc = Offset(cx, kBase + 26);
      c.drawCircle(kc, 11, Paint()..color = const Color(0xFF455A64));
      c.drawCircle(kc, 11, Paint()..color = Colors.white24..style = PaintingStyle.stroke..strokeWidth = 2);
      final ang = litBurners[i] ? -pi / 4 : -pi / 2 - pi / 2.5;
      c.drawLine(kc, kc + Offset(cos(ang), sin(ang)) * 9,
          Paint()..color = litBurners[i] ? const Color(0xFFFF7043) : Colors.white..strokeWidth = 3..strokeCap = StrokeCap.round);
    }
    // horno
    final door = RRect.fromRectAndRadius(const Rect.fromLTWH(612, kBase + 42, 190, 36), const Radius.circular(6));
    c.drawRRect(door, Paint()..color = const Color(0xFF546E7A));
    final win2 = Rect.fromLTWH(622, kBase + 47, 140, 26);
    c.drawRRect(RRect.fromRectAndRadius(win2, const Radius.circular(4)),
        Paint()..color = ovenLit ? Color.lerp(const Color(0xFFFF8F00), const Color(0xFFFFCA28), (sin(t * 5) + 1) / 2)! : const Color(0xFF263238));
    final kc2 = const Offset(784, kBase + 60);
    c.drawCircle(kc2, 11, Paint()..color = const Color(0xFFB71C1C));
    c.drawLine(kc2, kc2 + Offset(cos(ovenLit ? -pi / 4 : -pi * 0.9), sin(ovenLit ? -pi / 4 : -pi * 0.9)) * 9,
        Paint()..color = Colors.white..strokeWidth = 3..strokeCap = StrokeCap.round);
    drawText(c, 'Horno', const Offset(692, kBase + 62), 9, Colors.white70);
    // fregadero
    c.drawRect(const Rect.fromLTWH(818, kBase + 16, 142, 64), Paint()..color = const Color(0xFFA1887F));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(832, kBase - 2, 112, 18), const Radius.circular(6)),
        Paint()..color = const Color(0xFF78909C));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(838, kBase + 2, 100, 12), const Radius.circular(5)),
        Paint()..color = const Color(0xFF90CAF9));
    c.drawRect(const Rect.fromLTWH(884, kBase - 44, 8, 44), Paint()..color = const Color(0xFFB0BEC5));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(884, kBase - 50, 34, 8), const Radius.circular(4)),
        Paint()..color = const Color(0xFFB0BEC5));
    drawText(c, '🧼 Lavaplatos', const Offset(888, kBase + 28), 14, Colors.white);
    // piso
    c.drawRect(const Rect.fromLTWH(0, kBase + 80, kSW, kSH - kBase - 80), Paint()..color = const Color(0xFF5D4037));
  }

  @override
  bool shouldRepaint(KitchenPainter old) => true;
}

/// Dibuja un recipiente en una caja de 60 x 56 (la base queda abajo).
class VesselPainter extends CustomPainter {
  final String id;
  final Color? liquid;
  final Color? tint; // color de la comida mientras se cocina
  final bool lit;
  final bool busy;
  final double t;
  final double smoke; // 0..1
  const VesselPainter(this.id, this.liquid, this.tint, this.lit, this.busy, this.t, this.smoke);

  static const Map<String, double> rim = {
    'sarten': 38,
    'olla': 22,
    'bandeja': 46,
    'molde': 30,
    'tazon': 32,
    'licuadora': 12,
    'jarra': 18,
    'vaso': 22,
    'taza': 28,
    'plato': 44,
    'plato_hondo': 38,
  };

  @override
  void paint(Canvas c, Size size) {
    final s = Paint();
    final glass = Paint()..color = const Color(0x55B3E5FC);
    final glassLine = Paint()
      ..color = const Color(0xAA81D4FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // sombra
    c.drawOval(const Rect.fromLTWH(6, 50, 48, 6), Paint()..color = const Color(0x33000000));
    void food(Rect r) {
      if (liquid != null) c.drawOval(r, Paint()..color = liquid!);
      if (tint != null) c.drawOval(r.deflate(1.5), Paint()..color = tint!);
    }

    switch (id) {
      case 'sarten':
        c.drawRect(const Rect.fromLTWH(50, 36, 10, 5), s..color = const Color(0xFF5D4037));
        c.drawPath(
            Path()
              ..moveTo(5, 34)
              ..lineTo(51, 34)
              ..lineTo(46, 52)
              ..lineTo(10, 52)
              ..close(),
            s..color = const Color(0xFF37474F));
        c.drawOval(const Rect.fromLTWH(4, 30, 48, 10), s..color = const Color(0xFF546E7A));
        food(const Rect.fromLTWH(9, 31.5, 38, 7));
        break;
      case 'olla':
        c.drawRect(const Rect.fromLTWH(3, 28, 9, 4), s..color = const Color(0xFF78909C));
        c.drawRect(const Rect.fromLTWH(48, 28, 9, 4), s..color = const Color(0xFF78909C));
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(10, 20, 40, 34), const Radius.circular(6)),
            s..color = const Color(0xFFB0BEC5));
        c.drawOval(const Rect.fromLTWH(10, 16, 40, 10), s..color = const Color(0xFFCFD8DC));
        c.drawOval(const Rect.fromLTWH(13, 18, 34, 6), s..color = const Color(0xFF455A64));
        food(const Rect.fromLTWH(14, 18.5, 32, 5));
        break;
      case 'bandeja':
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, 44, 56, 8), const Radius.circular(3)),
            s..color = const Color(0xFF90A4AE));
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(5, 42, 50, 6), const Radius.circular(3)),
            s..color = const Color(0xFFCFD8DC));
        food(const Rect.fromLTWH(8, 41, 44, 7));
        break;
      case 'molde':
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, 28, 44, 24), const Radius.circular(5)),
            s..color = const Color(0xFFFFB300));
        c.drawOval(const Rect.fromLTWH(8, 24, 44, 9), s..color = const Color(0xFFFFD54F));
        food(const Rect.fromLTWH(11, 25.5, 38, 6));
        break;
      case 'tazon':
        c.drawArc(const Rect.fromLTWH(6, 14, 48, 40), 0, pi, true, s..color = const Color(0xFF64B5F6));
        c.drawOval(const Rect.fromLTWH(6, 28, 48, 9), s..color = const Color(0xFF90CAF9));
        food(const Rect.fromLTWH(10, 29, 40, 6));
        break;
      case 'licuadora':
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 44, 32, 10), const Radius.circular(3)),
            s..color = const Color(0xFF455A64));
        c.drawCircle(const Offset(30, 49), 3, s..color = lit ? const Color(0xFFFF5252) : const Color(0xFF90A4AE));
        final jar = Path()
          ..moveTo(16, 44)
          ..lineTo(44, 44)
          ..lineTo(48, 8)
          ..lineTo(12, 8)
          ..close();
        c.drawPath(jar, glass);
        c.drawPath(jar, glassLine);
        c.drawRect(const Rect.fromLTWH(10, 4, 40, 6), s..color = const Color(0xFF455A64));
        if (liquid != null || tint != null) {
          c.drawPath(
              Path()
                ..moveTo(17, 44)
                ..lineTo(43, 44)
                ..lineTo(45, 24)
                ..lineTo(15, 24)
                ..close(),
              Paint()..color = (tint ?? liquid!).withOpacity(0.75));
        }
        if (lit) {
          for (var i = 0; i < 4; i++) {
            c.drawLine(Offset(22 + i * 5.0, 28 + 3 * sin(t * 30 + i)), Offset(22 + i * 5.0, 40),
                Paint()..color = Colors.white54..strokeWidth = 2);
          }
        }
        break;
      case 'jarra':
        final body = RRect.fromRectAndRadius(const Rect.fromLTWH(12, 14, 32, 38), const Radius.circular(5));
        c.drawRRect(body, glass);
        c.drawRRect(body, glassLine);
        c.drawArc(const Rect.fromLTWH(38, 20, 16, 22), -pi / 2, pi, false, glassLine..strokeWidth = 3);
        if (liquid != null || tint != null) {
          c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 28, 28, 22), const Radius.circular(3)),
              Paint()..color = (tint ?? liquid!).withOpacity(0.8));
        }
        break;
      case 'vaso':
        final g = Path()
          ..moveTo(18, 52)
          ..lineTo(42, 52)
          ..lineTo(46, 20)
          ..lineTo(14, 20)
          ..close();
        c.drawPath(g, glass);
        c.drawPath(g, glassLine);
        if (liquid != null || tint != null) {
          c.drawPath(
              Path()
                ..moveTo(19, 51)
                ..lineTo(41, 51)
                ..lineTo(43, 32)
                ..lineTo(17, 32)
                ..close(),
              Paint()..color = (tint ?? liquid!).withOpacity(0.8));
        }
        break;
      case 'taza':
        c.drawArc(const Rect.fromLTWH(40, 30, 16, 16), -pi / 2, pi, false,
            Paint()..color = const Color(0xFFF5F5F5)..style = PaintingStyle.stroke..strokeWidth = 4);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, 26, 32, 26), const Radius.circular(7)),
            s..color = const Color(0xFFF5F5F5));
        c.drawOval(const Rect.fromLTWH(13, 24, 30, 8), s..color = const Color(0xFFE0E0E0));
        food(const Rect.fromLTWH(15, 25.5, 26, 5));
        break;
      case 'plato':
        c.drawOval(const Rect.fromLTWH(2, 40, 56, 14), s..color = const Color(0xFFFAFAFA));
        c.drawOval(const Rect.fromLTWH(10, 42, 40, 9), s..color = const Color(0xFFECEFF1));
        break;
      case 'plato_hondo':
        c.drawArc(const Rect.fromLTWH(6, 30, 48, 24), 0, pi, true, s..color = const Color(0xFFFAFAFA));
        c.drawOval(const Rect.fromLTWH(6, 32, 48, 11), s..color = const Color(0xFFEEEEEE));
        food(const Rect.fromLTWH(11, 34, 38, 7));
        break;
    }
    // vapor
    if (busy) {
      for (var i = 0; i < 3; i++) {
        final ph = (t * 0.9 + i / 3) % 1.0;
        final x = 20.0 + i * 10 + 3 * sin(t * 3 + i);
        final y = (rim[id] ?? 30) - ph * 26;
        final dark = smoke > 0.01;
        c.drawCircle(
            Offset(x, y),
            3 + ph * 4,
            Paint()
              ..color = (dark ? Color.lerp(Colors.white, Colors.black, smoke)! : Colors.white)
                  .withOpacity((1 - ph) * (dark ? 0.7 : 0.55)));
      }
    }
  }

  @override
  bool shouldRepaint(VesselPainter old) => true;
}

/// Barra de punto de cocción: azul = todavía no, verde = listo, rojo = se pasa.
class WaitBarPainter extends CustomPainter {
  final double t1, t2, burn, now;
  const WaitBarPainter(this.t1, this.t2, this.burn, this.now);

  @override
  void paint(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    double x(double v) => (v / burn).clamp(0.0, 1.0) * w;
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), Radius.circular(h / 2));
    c.save();
    c.clipRRect(r);
    c.drawRect(Rect.fromLTWH(0, 0, x(t1), h), Paint()..color = const Color(0xFF42A5F5));
    c.drawRect(Rect.fromLTWH(x(t1), 0, x(t2) - x(t1), h), Paint()..color = const Color(0xFF66BB6A));
    c.drawRect(Rect.fromLTWH(x(t2), 0, w - x(t2), h), Paint()..color = const Color(0xFFEF5350));
    c.restore();
    final nx = x(now);
    c.drawRect(Rect.fromLTWH(nx - 2, -2, 4, h + 4), Paint()..color = Colors.white);
    c.drawRect(Rect.fromLTWH(nx - 2, -2, 4, h + 4),
        Paint()..color = Colors.black54..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(WaitBarPainter old) => true;
}

// ====================================================== Cocina vertical (vista superior)
const double kVW = 400;
const double kVH = 600;
const List<Offset> kVBurner = [Offset(36, 292), Offset(94, 292), Offset(36, 358), Offset(94, 358)];
const List<Offset> kVMesa = [Offset(200, 376), Offset(332, 376), Offset(200, 500), Offset(332, 500)];
const Offset kVOven = Offset(66, 506);

class KitchenPainterV extends CustomPainter {
  final double t;
  final List<bool> litBurners;
  final bool ovenLit;
  const KitchenPainterV(this.t, this.litBurners, this.ovenLit);

  void _box(Canvas c, Rect r, Color fill, {Color? line, double rad = 8}) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(rad));
    c.drawRRect(rr, Paint()..color = fill);
    if (line != null) {
      c.drawRRect(rr, Paint()..color = line..style = PaintingStyle.stroke..strokeWidth = 2.5);
    }
  }

  @override
  void paint(Canvas c, Size size) {
    // piso a cuadros
    c.drawRect(const Rect.fromLTWH(0, 0, kVW, kVH), Paint()..color = const Color(0xFFFFF3C4));
    final tile = Paint()..color = const Color(0x18000000);
    for (var y = 0.0; y < kVH; y += 50) {
      for (var x = ((y / 50).floor() % 2) * 50.0; x < kVW; x += 100) {
        c.drawRect(Rect.fromLTWH(x, y, 50, 50), tile);
      }
    }
    // refrigerador
    _box(c, const Rect.fromLTWH(4, 4, 124, 236), const Color(0xFFECEFF1), line: const Color(0xFF90A4AE), rad: 12);
    c.drawLine(const Offset(8, 80), const Offset(124, 80), Paint()..color = const Color(0xFF90A4AE)..strokeWidth = 3);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(106, 28, 8, 38), const Radius.circular(4)),
        Paint()..color = const Color(0xFF78909C));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(106, 104, 8, 60), const Radius.circular(4)),
        Paint()..color = const Color(0xFF78909C));
    drawText(c, '🧊', const Offset(52, 22), 30, Colors.black);
    drawText(c, 'Refrigerador', const Offset(60, 190), 14, const Color(0xFF455A64));
    // estufa
    _box(c, const Rect.fromLTWH(4, 244, 124, 168), const Color(0xFFCFD8DC), line: const Color(0xFF546E7A), rad: 8);
    for (var i = 0; i < 4; i++) {
      final cc = kVBurner[i];
      c.drawCircle(cc, 27, Paint()..color = const Color(0xFF37474F));
      c.drawCircle(cc, 20, Paint()..color = const Color(0xFF263238));
      c.drawCircle(cc, 9, Paint()..color = const Color(0xFF455A64));
      if (litBurners[i]) {
        for (var k = 0; k < 10; k++) {
          final a = k / 10 * pi * 2 + t * 0.6;
          final h = 4 + 3 * sin(t * 16 + k * 1.7);
          final p = cc + Offset(cos(a), sin(a)) * 22;
          c.drawCircle(p, h, Paint()..color = const Color(0xFFFF7043));
          c.drawCircle(p, h * 0.5, Paint()..color = const Color(0xFFFFEE58));
        }
      }
    }
    for (var i = 0; i < 4; i++) {
      final kc = Offset(22 + i * 28.0, 398);
      c.drawCircle(kc, 8, Paint()..color = litBurners[i] ? const Color(0xFFFF7043) : const Color(0xFF455A64));
    }
    drawText(c, 'Estufa', const Offset(66, 238 - 0), 11, const Color(0xFF455A64));
    // horno
    _box(c, const Rect.fromLTWH(4, 418, 124, 176), const Color(0xFF546E7A), line: const Color(0xFF37474F), rad: 8);
    final glass = const Rect.fromLTWH(16, 440, 100, 108);
    c.drawRRect(RRect.fromRectAndRadius(glass, const Radius.circular(8)),
        Paint()..color = ovenLit ? Color.lerp(const Color(0xFFFF8F00), const Color(0xFFFFCA28), (sin(t * 5) + 1) / 2)! : const Color(0xFF263238));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 566, 88, 8), const Radius.circular(4)),
        Paint()..color = const Color(0xFFB0BEC5));
    drawText(c, 'Horno', const Offset(66, 421), 12, Colors.white);
    // alacena
    _box(c, const Rect.fromLTWH(136, 4, 260, 78), const Color(0xFFA1887F), line: const Color(0xFF6D4C41));
    c.drawLine(const Offset(266, 6), const Offset(266, 80), Paint()..color = const Color(0xFF6D4C41)..strokeWidth = 3);
    drawText(c, '🥫🍚', const Offset(200, 10), 24, Colors.black);
    drawText(c, '🍬🧂', const Offset(332, 10), 24, Colors.black);
    drawText(c, 'Alacena', const Offset(266, 52), 15, Colors.white);
    // frutero, cajón, gabinete
    _box(c, const Rect.fromLTWH(136, 88, 84, 66), const Color(0xFFBCAAA4), line: const Color(0xFF8D6E63));
    drawText(c, '🍎🍌🥕', const Offset(178, 94), 20, Colors.black);
    drawText(c, 'Frutero', const Offset(178, 128), 13, const Color(0xFF4E342E));
    _box(c, const Rect.fromLTWH(226, 88, 84, 66), const Color(0xFFD7CCC8), line: const Color(0xFF8D6E63));
    drawText(c, '🍴🔪', const Offset(268, 94), 22, Colors.black);
    drawText(c, 'Cajón', const Offset(268, 128), 13, const Color(0xFF4E342E));
    _box(c, const Rect.fromLTWH(316, 88, 80, 66), const Color(0xFFD7CCC8), line: const Color(0xFF8D6E63));
    drawText(c, '🍳🍲', const Offset(356, 94), 22, Colors.black);
    drawText(c, 'Gabinete', const Offset(356, 128), 13, const Color(0xFF4E342E));
    // lavaplatos
    _box(c, const Rect.fromLTWH(136, 160, 260, 70), const Color(0xFFB0BEC5), line: const Color(0xFF78909C));
    _box(c, const Rect.fromLTWH(150, 170, 170, 50), const Color(0xFF90CAF9), line: const Color(0xFF42A5F5), rad: 14);
    c.drawCircle(const Offset(356, 195), 10, Paint()..color = const Color(0xFF78909C));
    drawText(c, '🧼 Lavaplatos', const Offset(235, 183), 15, const Color(0xFF0D47A1));
    // tabla de cortar
    _box(c, const Rect.fromLTWH(136, 238, 260, 68), const Color(0xFFFFCC80), line: const Color(0xFFEF6C00), rad: 10);
    drawText(c, 'Tabla de cortar', const Offset(266, 242), 13, const Color(0xFF6D4C41));
    // mesón
    _box(c, const Rect.fromLTWH(136, 312, 260, 284), const Color(0xFFECEFF1), line: const Color(0xFFB0BEC5), rad: 12);
    drawText(c, 'Mesón', const Offset(266, 316), 13, const Color(0xFF607D8B));
    for (final m in kVMesa) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: m, width: 112, height: 100), const Radius.circular(10)),
          Paint()..color = const Color(0x14000000));
    }
  }

  @override
  bool shouldRepaint(KitchenPainterV old) => true;
}

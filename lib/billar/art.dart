// Dibujo del billar: mesa, bolas, tacos, avatares y selector de punto de golpe.
import 'dart:math';
import 'package:flutter/material.dart';
import 'engine.dart';

/// Avatares disponibles (adulto/joven/niño, hombre/mujer).
const List<String> avatarEmoji = ['👨‍🦳', '👩‍🦳', '👨', '👩', '👦', '👧'];
const List<String> avatarNames = [
  'Hombre maduro',
  'Mujer madura',
  'Joven hombre',
  'Joven mujer',
  'Niño',
  'Niña',
];
const List<Color> avatarColors = [
  Color(0xFF5C6BC0),
  Color(0xFFAB47BC),
  Color(0xFF26A69A),
  Color(0xFFEC407A),
  Color(0xFFFFA726),
  Color(0xFF66BB6A),
];

const Color teamAColor = Color(0xFF1E88E5);
const Color teamBColor = Color(0xFFE53935);

class AvatarBadge extends StatelessWidget {
  final int avatar;
  final double size;
  final Color? ring;
  final bool selected;
  const AvatarBadge(
      {super.key, required this.avatar, this.size = 40, this.ring, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final a = avatar.clamp(0, avatarEmoji.length - 1);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: avatarColors[a].withOpacity(0.35),
        border: Border.all(
            color: ring ?? (selected ? Colors.amber : Colors.white24),
            width: selected || ring != null ? 3 : 1.5),
      ),
      child: Text(avatarEmoji[a], style: TextStyle(fontSize: size * 0.58)),
    );
  }
}

// ------------------------------------------------------------------- bolas

const List<Color> _ballColors = [
  Color(0xFFFFFFFF), // 0 blanca
  Color(0xFFFFD600), // 1
  Color(0xFF1565C0), // 2
  Color(0xFFE53935), // 3
  Color(0xFF7B1FA2), // 4
  Color(0xFFFF6D00), // 5
  Color(0xFF2E7D32), // 6
  Color(0xFF8D1B2D), // 7
  Color(0xFF111111), // 8
];

Color ballColor(int id) {
  if (id <= 8) return _ballColors[id];
  return _ballColors[id - 8];
}

bool isStripe(int id) => id >= 9;

const List<Color> _caromColors = [Color(0xFFF7F4EA), Color(0xFFFFD600), Color(0xFFD32F2F)];

void paintBall(Canvas canvas, Offset c, double r, int id,
    {bool shadow = true, bool carom = false, double textRot = 0}) {
  if (shadow) {
    canvas.drawCircle(c + Offset(r * 0.18, r * 0.22), r,
        Paint()..color = const Color(0x55000000));
  }
  if (carom) {
    canvas.drawCircle(c, r, Paint()..color = _caromColors[id.clamp(0, 2)]);
    if (id == 0) {
      // la blanca lleva dos puntitos para distinguirla de la amarilla
      canvas.drawCircle(c + Offset(0, -r * 0.45), r * 0.12, Paint()..color = const Color(0xFFB71C1C));
      canvas.drawCircle(c + Offset(0, r * 0.45), r * 0.12, Paint()..color = const Color(0xFFB71C1C));
    }
    canvas.drawCircle(c + Offset(-r * 0.35, -r * 0.4), r * 0.22,
        Paint()..color = const Color(0x66FFFFFF));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.06
          ..color = const Color(0x33000000));
    return;
  }
  final col = ballColor(id);
  if (id == 0) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF7F4EA));
  } else if (isStripe(id)) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF7F4EA));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawRect(Rect.fromLTRB(c.dx - r, c.dy - r * 0.58, c.dx + r, c.dy + r * 0.58),
        Paint()..color = col);
    canvas.restore();
  } else {
    canvas.drawCircle(c, r, Paint()..color = col);
  }
  if (id != 0) {
    canvas.drawCircle(c, r * 0.46, Paint()..color = const Color(0xFFFAFAFA));
    final tp = TextPainter(
      text: TextSpan(
          text: '$id',
          style: TextStyle(
              fontSize: r * 0.7,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF111111))),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(textRot);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }
  // brillo
  canvas.drawCircle(c + Offset(-r * 0.35, -r * 0.4), r * 0.22,
      Paint()..color = const Color(0x66FFFFFF));
  canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06
        ..color = const Color(0x33000000));
}

/// Bola pequeña para marcadores.
class MiniBall extends StatelessWidget {
  final int id;
  final double size;
  const MiniBall({super.key, required this.id, this.size = 18});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MiniBallPainter(id)),
      );
}

class _MiniBallPainter extends CustomPainter {
  final int id;
  _MiniBallPainter(this.id);
  @override
  void paint(Canvas canvas, Size size) =>
      paintBall(canvas, size.center(Offset.zero), size.width / 2 - 0.5, id, shadow: false);
  @override
  bool shouldRepaint(covariant _MiniBallPainter old) => old.id != id;
}

// ------------------------------------------------------------------- tacos

class CueColors {
  final Color main, accent, wrap;
  const CueColors(this.main, this.accent, this.wrap);
}

const List<CueColors> _cueColors = [
  CueColors(Color(0xFFD7A86E), Color(0xFF6D4C41), Color(0xFF222222)),
  CueColors(Color(0xFF2B2B2B), Color(0xFFB0873A), Color(0xFF8B0000)),
  CueColors(Color(0xFF455A64), Color(0xFF90A4AE), Color(0xFF000000)),
  CueColors(Color(0xFFFFC107), Color(0xFF8D6E00), Color(0xFF4E342E)),
  CueColors(Color(0xFF00E5FF), Color(0xFFFF4081), Color(0xFF1A237E)),
  CueColors(Color(0xFFECEFF1), Color(0xFF7E57C2), Color(0xFF311B92)),
];

CueColors cueColors(int model) =>
    _cueColors[model.clamp(0, _cueColors.length - 1)];

/// Dibuja un taco desde la punta `tip` hacia atrás en la dirección `back` (unitaria).
void paintCue(Canvas canvas, Offset tip, Offset back, double length, double tipW,
    double buttW, int model) {
  final cc = cueColors(model);
  final perp = Offset(-back.dy, back.dx);
  Offset at(double t) => tip + back * (length * t);
  double w(double t) => (tipW + (buttW - tipW) * t) / 2;
  void seg(double t0, double t1, Color color) {
    final a = at(t0), b = at(t1);
    final p = Path()
      ..moveTo(a.dx + perp.dx * w(t0), a.dy + perp.dy * w(t0))
      ..lineTo(b.dx + perp.dx * w(t1), b.dy + perp.dy * w(t1))
      ..lineTo(b.dx - perp.dx * w(t1), b.dy - perp.dy * w(t1))
      ..lineTo(a.dx - perp.dx * w(t0), a.dy - perp.dy * w(t0))
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  seg(0, 0.02, const Color(0xFF4FC3F7)); // punta azul
  seg(0.02, 0.045, const Color(0xFFEEEEEE)); // virola
  seg(0.045, 0.62, cc.main);
  seg(0.62, 0.66, cc.accent);
  seg(0.66, 0.9, cc.wrap);
  seg(0.9, 0.93, cc.accent);
  seg(0.93, 1.0, cc.main);
}

/// Vista previa horizontal de un taco (para el selector).
class CuePreview extends StatelessWidget {
  final int model;
  final bool selected;
  final double width;
  const CuePreview({super.key, required this.model, this.selected = false, this.width = 130});
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 30,
        decoration: BoxDecoration(
          color: selected ? Colors.amber.withOpacity(0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? Colors.amber : Colors.white24, width: selected ? 2.5 : 1),
        ),
        child: CustomPaint(painter: _CuePreviewPainter(model)),
      );
}

class _CuePreviewPainter extends CustomPainter {
  final int model;
  _CuePreviewPainter(this.model);
  @override
  void paint(Canvas canvas, Size size) {
    paintCue(canvas, Offset(8, size.height / 2), const Offset(1, 0), size.width - 16, 3, 7,
        model);
  }

  @override
  bool shouldRepaint(covariant _CuePreviewPainter old) => old.model != model;
}

// -------------------------------------------------------------------- mesa

class TableLayout {
  static const double margin = 42;
  final double scale, ox, oy;

  final bool vertical;
  TableLayout._v(this.scale, this.ox, this.oy, this.vertical);

  factory TableLayout.of(Size s,
      {bool vertical = false, double zoom = 1, Offset pan = Offset.zero}) {
    // En vertical la mesa gira 90° (el largo va hacia arriba y abajo).
    final w = vertical ? tH : tW;
    final h = vertical ? tW : tH;
    final sc = min(s.width / (w + 2 * margin), s.height / (h + 2 * margin));
    final ox = (s.width - sc * (w + 2 * margin)) / 2 + margin * sc;
    final oy = (s.height - sc * (h + 2 * margin)) / 2 + margin * sc;
    if (zoom == 1 && pan == Offset.zero) return TableLayout._v(sc, ox, oy, vertical);
    // zoom alrededor del centro del área, más el desplazamiento
    final cx = s.width / 2, cy = s.height / 2;
    return TableLayout._v(
        sc * zoom, cx + (ox - cx) * zoom + pan.dx, cy + (oy - cy) * zoom + pan.dy, vertical);
  }

  Offset toScreen(double x, double y) => vertical
      ? Offset(ox + y * scale, oy + (tW - x) * scale)
      : Offset(ox + x * scale, oy + y * scale);
  Offset toTable(Offset p) => vertical
      ? Offset(tW - (p.dy - oy) / scale, (p.dx - ox) / scale)
      : Offset((p.dx - ox) / scale, (p.dy - oy) / scale);
}

class TablePainter extends CustomPainter {
  final BillarGame g;
  final bool showAim;
  final double angle;
  final double power;
  final int cueModel;
  final double guide;
  final bool vertical;
  final double zoom;
  final Offset pan;
  final double aimX, aimY; // posición de la blanca (para bola en mano)

  TablePainter({
    required this.g,
    required this.showAim,
    required this.angle,
    required this.power,
    required this.cueModel,
    required this.guide,
    this.vertical = true,
    this.zoom = 1,
    this.pan = Offset.zero,
  })  : aimX = g.cue.x,
        aimY = g.cue.y;

  @override
  void paint(Canvas canvas, Size size) {
    final lay = TableLayout.of(size, vertical: vertical, zoom: zoom, pan: pan);
    canvas.save();
    if (vertical) {
      // largo hacia arriba: la blanca abajo y la pirámide arriba
      canvas.translate(lay.ox, lay.oy + tW * lay.scale);
      canvas.rotate(-pi / 2);
    } else {
      canvas.translate(lay.ox, lay.oy);
    }
    canvas.scale(lay.scale);
    final textRot = vertical ? pi / 2 : 0.0;
    const m = TableLayout.margin;

    // madera
    final wood = RRect.fromLTRBR(-m, -m, tW + m, tH + m, const Radius.circular(26));
    canvas.drawRRect(
        wood,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF6D4020), Color(0xFF4A2A14)])
              .createShader(Rect.fromLTWH(-m, -m, tW + 2 * m, tH + 2 * m)));
    canvas.drawRRect(
        wood,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFF2A160A));
    // diamantes
    final dia = Paint()..color = const Color(0xFFF0E2B6);
    for (var i = 1; i < 8; i++) {
      if (i == 4) continue;
      final x = tW * i / 8;
      canvas.drawCircle(Offset(x, -m / 2), 4.5, dia);
      canvas.drawCircle(Offset(x, tH + m / 2), 4.5, dia);
    }
    for (var i = 1; i < 4; i++) {
      if (i == 2) continue;
      final y = tH * i / 4;
      canvas.drawCircle(Offset(-m / 2, y), 4.5, dia);
      canvas.drawCircle(Offset(tW + m / 2, y), 4.5, dia);
    }
    // paño
    final felt = Rect.fromLTWH(0, 0, tW, tH);
    canvas.drawRect(
        felt,
        Paint()
          ..shader = const RadialGradient(
                  center: Alignment(0, -0.1),
                  radius: 0.85,
                  colors: [Color(0xFF23904A), Color(0xFF136B33)])
              .createShader(felt));
    canvas.drawRect(
        felt,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = const Color(0xFF0B4A22));
    // línea de cabecera y punto de pirámide
    final carom = g.mode == modeCar;
    final line = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 1.5;
    if (!carom) {
      canvas.drawLine(const Offset(tW * 0.25, 0), const Offset(tW * 0.25, tH), line);
      canvas.drawCircle(const Offset(tW * 0.70, tH / 2), 3, Paint()..color = const Color(0x55FFFFFF));
    } else {
      final spot = Paint()..color = const Color(0x44FFFFFF);
      canvas.drawCircle(const Offset(tW * 0.25, tH / 2), 3, spot);
      canvas.drawCircle(const Offset(tW * 0.50, tH / 2), 3, spot);
      canvas.drawCircle(const Offset(tW * 0.75, tH / 2), 3, spot);
    }
    // troneras (la carambola no tiene)
    for (var i = 0; i < (carom ? 0 : pocketCenters.length); i++) {
      final r = pocketRadius(i) * 0.95;
      canvas.drawCircle(Offset(pocketCenters[i][0], pocketCenters[i][1]), r + 3,
          Paint()..color = const Color(0xFF2A160A));
      canvas.drawCircle(Offset(pocketCenters[i][0], pocketCenters[i][1]), r,
          Paint()..color = const Color(0xFF050505));
    }

    final cue = g.cue;
    // línea de puntería y taco
    if (showAim && !cue.out) {
      final dx = cos(angle), dy = sin(angle);
      final l = g.aimLine(angle, cue.x, cue.y);
      final maxLen = 520.0 * guide;
      final dist = sqrt((l[0] - cue.x) * (l[0] - cue.x) + (l[1] - cue.y) * (l[1] - cue.y));
      final len = min(dist, maxLen);
      final p0 = Offset(cue.x + dx * bR, cue.y + dy * bR);
      final p1 = Offset(cue.x + dx * len, cue.y + dy * len);
      final dash = Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = 2.2;
      final total = (p1 - p0).distance;
      for (var s = 0.0; s < total; s += 16) {
        final a = p0 + Offset(dx, dy) * s;
        final b = p0 + Offset(dx, dy) * min(s + 9, total);
        canvas.drawLine(a, b, dash);
      }
      if (dist <= maxLen) {
        final ghost = Offset(l[0], l[1]);
        canvas.drawCircle(
            ghost,
            bR,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = const Color(0xCCFFFFFF));
        if (l[2] >= 0) {
          final o = Offset(l[5], l[6]);
          final b = g.balls[l[2].toInt()];
          final bp = Offset(b.x, b.y);
          canvas.drawLine(
              bp,
              bp + o * (70 * guide),
              Paint()
                ..color = const Color(0xAAFFEB3B)
                ..strokeWidth = 2.5);
        }
      }
      // taco detrás de la blanca
      final back = Offset(-dx, -dy);
      final pull = 14 + power * 110;
      final tip = Offset(cue.x, cue.y) + back * (bR + 4 + pull);
      paintCue(canvas, tip, back, 460, 4.5, 11, cueModel);
    }

    // bolas
    for (final b in g.balls) {
      if (b.out) continue;
      paintBall(canvas, Offset(b.x, b.y), bR, b.id, carom: carom, textRot: textRot);
    }
    if (g.inHand && showAim) {
      canvas.drawCircle(
          Offset(cue.x, cue.y),
          bR + 5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = const Color(0xFFFFEB3B));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TablePainter old) => true;
}

// ------------------------------------------------- selector de punto de golpe

/// Bola blanca grande: se toca para elegir dónde golpea el taco.
/// sx: izquierda(-1)…derecha(+1); sy: abajo(-1)…arriba(+1).
class SpinPicker extends StatelessWidget {
  final double sx, sy;
  final double size;
  final void Function(double sx, double sy) onChanged;
  const SpinPicker(
      {super.key, required this.sx, required this.sy, required this.onChanged, this.size = 84});

  void _set(Offset p) {
    final c = Offset(size / 2, size / 2);
    var v = (p - c) / (size / 2);
    final l = v.distance;
    const maxL = 0.82;
    if (l > maxL) v = v / l * maxL;
    onChanged(v.dx, -v.dy);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanDown: (d) => _set(d.localPosition),
      onPanUpdate: (d) => _set(d.localPosition),
      onDoubleTap: () => onChanged(0, 0),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _SpinPainter(sx, sy)),
      ),
    );
  }
}

class _SpinPainter extends CustomPainter {
  final double sx, sy;
  _SpinPainter(this.sx, this.sy);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF7F4EA));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white54);
    final guide = Paint()
      ..color = Colors.black26
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), guide);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), guide);
    canvas.drawCircle(c, r * 0.5, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.black12);
    final dot = Offset(c.dx + sx * r, c.dy - sy * r);
    canvas.drawCircle(dot, r * 0.17, Paint()..color = const Color(0xFFE53935));
    canvas.drawCircle(
        dot,
        r * 0.17,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SpinPainter old) => old.sx != sx || old.sy != sy;
}

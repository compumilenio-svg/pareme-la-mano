// Pantallas de la "Ruleta de retos": el teléfono va en el centro de la mesa y la flecha
// señala a la persona que debe cumplir el reto, responder la pregunta, etc.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../sfx.dart';
import 'contenido.dart';

const List<Color> _seatColors = [
  Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047), Color(0xFFFB8C00),
  Color(0xFF8E24AA), Color(0xFF00ACC1), Color(0xFFD81B60), Color(0xFF7CB342),
  Color(0xFF5E35B1), Color(0xFFF4511E), Color(0xFF3949AB), Color(0xFF00897B),
];

final ThemeData _rtheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD81B60)),
  scaffoldBackgroundColor: const Color(0xFFFFF3F7),
);

// ======================================================================
// Menú
// ======================================================================

class RuletaMenuPage extends StatefulWidget {
  const RuletaMenuPage({super.key});
  @override
  State<RuletaMenuPage> createState() => _RuletaMenuPageState();
}

class _RuletaMenuPageState extends State<RuletaMenuPage> {
  int n = 4;
  final List<TextEditingController> names = [for (var i = 0; i < 12; i++) TextEditingController()];
  final Set<String> cats = {for (final c in rCategorias) c.id};
  bool parejo = true;
  bool orientar = true;

  @override
  void dispose() {
    for (final c in names) {
      c.dispose();
    }
    super.dispose();
  }

  void _start() {
    final lista = <String>[
      for (var i = 0; i < n; i++) names[i].text.trim().isEmpty ? 'Persona ${i + 1}' : names[i].text.trim(),
    ];
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RuletaPlayPage(
        nombres: lista,
        categorias: [for (final c in rCategorias) if (cats.contains(c.id)) c.id],
        parejo: parejo,
        orientar: orientar,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _rtheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Ruleta de retos')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              '📱 Pon el teléfono en el centro de la mesa. Gira la flecha: la persona señalada debe cumplir lo que salga en la carta.',
              style: TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  const Text('¿Cuántas personas juegan?', style: TextStyle(fontWeight: FontWeight.bold)),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconButton.filledTonal(
                      onPressed: n > 2 ? () => setState(() => n--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text('$n', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900)),
                    ),
                    IconButton.filledTonal(
                      onPressed: n < 12 ? () => setState(() => n++) : null,
                      icon: const Icon(Icons.add),
                    ),
                  ]),
                  const Text('Siéntense alrededor del teléfono. La persona 1 es quien lo tiene al frente.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
                ]),
              ),
            ),
            Card(
              child: ExpansionTile(
                title: const Text('Poner nombres (opcional)'),
                children: [
                  for (var i = 0; i < n; i++)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: TextField(
                        controller: names[i],
                        maxLength: 10,
                        decoration: InputDecoration(
                          labelText: 'Persona ${i + 1}',
                          counterText: '',
                          isDense: true,
                          prefixIcon: Icon(Icons.circle, color: _seatColors[i]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('¿Qué cartas quieren?', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final c in rCategorias)
                      FilterChip(
                        label: Text('${c.emoji} ${c.nombre}'),
                        selected: cats.contains(c.id),
                        onSelected: (v) => setState(() {
                          if (v) {
                            cats.add(c.id);
                          } else if (cats.length > 1) {
                            cats.remove(c.id);
                          }
                        }),
                      ),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    '🎯 Retos · ❓ Preguntas · 🇪🇨 Trivia de Ecuador (con respuesta) · 🎭 Mímica · 🗳️ Votación del grupo · 🃏 Comodines',
                    style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                  ),
                ]),
              ),
            ),
            Card(
              child: Column(children: [
                SwitchListTile(
                  title: const Text('Turnos parejos'),
                  subtitle: const Text('Nadie repite hasta que todos hayan salido.'),
                  value: parejo,
                  onChanged: (v) => setState(() => parejo = v),
                ),
                SwitchListTile(
                  title: const Text('Girar la carta hacia la persona'),
                  subtitle: const Text('La carta aparece orientada para que la lea quien fue señalado.'),
                  value: orientar,
                  onChanged: (v) => setState(() => orientar = v),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _start,
              icon: const Icon(Icons.casino),
              label: const Padding(padding: EdgeInsets.all(10), child: Text('¡A jugar!', style: TextStyle(fontSize: 18))),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Juego
// ======================================================================

class RuletaPlayPage extends StatefulWidget {
  final List<String> nombres;
  final List<String> categorias;
  final bool parejo, orientar;
  const RuletaPlayPage({super.key, required this.nombres, required this.categorias, required this.parejo, required this.orientar});
  @override
  State<RuletaPlayPage> createState() => _RuletaPlayPageState();
}

class _RuletaPlayPageState extends State<RuletaPlayPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
  final Random rng = Random();
  late final RBaraja baraja = RBaraja(rng);
  double _from = 0, _to = 0;
  double _angle = 0;
  bool spinning = false;
  int? _lastSeat;
  final Set<int> yaSalieron = {};
  int turnos = 0;
  int _tickSector = -1;

  int get n => widget.nombres.length;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      final v = Curves.easeOutQuart.transform(_c.value);
      setState(() => _angle = _from + (_to - _from) * v);
      final s = (_angle / (rTau / n)).floor();
      if (s != _tickSector) {
        _tickSector = s;
        if (_c.value < 0.97) HapticFeedback.selectionClick();
      }
    });
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _stopped();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _spin() {
    if (spinning) return;
    final p = rElegir(n, rng, yaSalieron, _lastSeat, parejo: widget.parejo);
    _lastSeat = p;
    _from = _angle;
    _to = rAnguloFinal(_angle, p, n, 5 + rng.nextInt(3), rng);
    spinning = true;
    Sfx.play('tombola');
    _c.forward(from: 0);
    setState(() {});
  }

  void _stopped() {
    final p = rPersonaEn(_angle, n);
    _angle = rNorm(_angle);
    spinning = false;
    yaSalieron.add(p);
    if (yaSalieron.length >= n) yaSalieron.clear();
    turnos++;
    HapticFeedback.heavyImpact();
    Sfx.play('pop');
    setState(() {});
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (mounted) _showCard(p);
    });
  }

  Future<void> _showCard(int persona, {RCard? card}) async {
    final c = card ?? baraja.sacar(baraja.categoria(widget.categorias));
    final r = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _CardDialog(
        card: c,
        nombre: widget.nombres[persona],
        color: _seatColors[persona],
        giro: widget.orientar ? rTau * persona / n : 0,
      ),
    );
    if (r == 'otra' && mounted) {
      _showCard(persona, card: baraja.sacar(c.cat));
    } else if (r == 'girar' && mounted) {
      _spin();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _rtheme,
      child: Scaffold(
        appBar: AppBar(title: Text('Ruleta de retos · $turnos giros')),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: LayoutBuilder(builder: (c, cons) {
                final side = min(cons.maxWidth, cons.maxHeight) - 16;
                return Center(child: SizedBox(width: side, height: side, child: _wheel(side)));
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: FilledButton.icon(
                onPressed: spinning ? null : _spin,
                icon: const Icon(Icons.casino, size: 28),
                label: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(spinning ? 'Girando…' : '🎡 ¡Girar!', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _wheel(double side) {
    final r = side / 2;
    final kids = <Widget>[
      Positioned.fill(child: CustomPaint(painter: _WheelPainter(n))),
    ];
    for (var i = 0; i < n; i++) {
      final a = rAsiento(i, n); // 0 = arriba, horario
      final rad = r * 0.8;
      final cx = r + rad * sin(a);
      final cy = r - rad * cos(a);
      final anchoNombre = min(r * 0.62, 2 * rad * sin(pi / n) * 0.95);
      final activo = !spinning && _lastSeat == i && turnos > 0;
      kids.add(Positioned(
        left: cx - anchoNombre / 2,
        top: cy - 20,
        width: anchoNombre,
        height: 40,
        child: Transform.rotate(
          angle: a + pi, // el texto queda de pie para quien se sienta en ese lado
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: activo ? Colors.amber[300] : Colors.white.withOpacity(0.92),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _seatColors[i], width: 2.5),
              ),
              child: Text(widget.nombres[i], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
        ),
      ));
    }
    kids.add(Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _spin,
        child: Transform.rotate(angle: _angle, child: CustomPaint(painter: _ArrowPainter())),
      ),
    ));
    return Stack(children: kids);
  }
}

class _WheelPainter extends CustomPainter {
  final int n;
  _WheelPainter(this.n);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final rect = Rect.fromCircle(center: c, radius: r);
    final sweep = rTau / n;
    for (var i = 0; i < n; i++) {
      final centro = rAsiento(i, n) - pi / 2; // pasar a ángulo de canvas (0 = derecha)
      final p = Paint()..color = _seatColors[i].withOpacity(0.85);
      canvas.drawArc(rect, centro - sweep / 2, sweep, true, p);
      canvas.drawArc(
          rect, centro - sweep / 2, sweep, true, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Colors.white);
    }
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = const Color(0xFF4A148C));
    canvas.drawCircle(c, r * 0.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) => old.n != n;
}

class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final len = r * 0.52;
    final path = Path()
      ..moveTo(c.dx, c.dy - len)
      ..lineTo(c.dx + r * 0.1, c.dy - len + r * 0.16)
      ..lineTo(c.dx + r * 0.035, c.dy - len + r * 0.16)
      ..lineTo(c.dx + r * 0.035, c.dy + r * 0.06)
      ..lineTo(c.dx - r * 0.035, c.dy + r * 0.06)
      ..lineTo(c.dx - r * 0.035, c.dy - len + r * 0.16)
      ..lineTo(c.dx - r * 0.1, c.dy - len + r * 0.16)
      ..close();
    canvas.drawShadow(path, Colors.black, 4, true);
    canvas.drawPath(path, Paint()..color = const Color(0xFF212121));
    canvas.drawCircle(c, r * 0.1, Paint()..color = const Color(0xFFD81B60));
    canvas.drawCircle(c, r * 0.1, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) => false;
}

class _CardDialog extends StatefulWidget {
  final RCard card;
  final String nombre;
  final Color color;
  final double giro;
  const _CardDialog({required this.card, required this.nombre, required this.color, required this.giro});
  @override
  State<_CardDialog> createState() => _CardDialogState();
}

class _CardDialogState extends State<_CardDialog> {
  bool verRespuesta = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final cat = rCat(c.cat);
    final lado = min(MediaQuery.of(context).size.shortestSide * 0.9, 420.0);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Center(
        child: Transform.rotate(
          angle: widget.giro,
          child: SizedBox(
            width: lado,
            height: lado,
            child: Card(
              elevation: 10,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: Color(cat.color), width: 5)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(color: Color(cat.color), borderRadius: BorderRadius.circular(20)),
                    child: Text('${cat.emoji} ${cat.nombre}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(height: 6),
                  Text('Le toca a ${widget.nombre}',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: widget.color), textAlign: TextAlign.center),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(c.texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600, height: 1.25)),
                          if (c.respuesta != null) ...[
                            const SizedBox(height: 12),
                            if (verRespuesta)
                              Text('✅ ${c.respuesta}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green[800]))
                            else
                              OutlinedButton(onPressed: () => setState(() => verRespuesta = true), child: const Text('Ver respuesta')),
                          ],
                        ]),
                      ),
                    ),
                  ),
                  Wrap(spacing: 6, alignment: WrapAlignment.center, children: [
                    TextButton(onPressed: () => Navigator.pop(context, 'otra'), child: const Text('🔁 Otra carta')),
                    TextButton(onPressed: () => Navigator.pop(context, 'girar'), child: const Text('🎡 Girar ya')),
                    FilledButton(onPressed: () => Navigator.pop(context, 'ok'), child: const Text('✔ Listo')),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

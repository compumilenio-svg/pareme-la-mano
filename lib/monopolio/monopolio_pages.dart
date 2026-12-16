// Pantallas de "Dueños de Ecuador": monopolio clásico con lugares de Ecuador.
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../sfx.dart';
import 'engine.dart';

const String _saveKey = 'mono_save_v1';

final ThemeData _mtheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
  scaffoldBackgroundColor: const Color(0xFFE8F1EA),
);

const List<String> _tokens = ['🚗', '🎩', '🐕', '🚢', '🐴', '🦙', '🎸', '⚽'];
const List<Color> _pcol = [Color(0xFF1565C0), Color(0xFFC62828), Color(0xFF6A1B9A), Color(0xFFEF6C00), Color(0xFF00838F), Color(0xFF455A64)];
const Map<String, String> _styleNames = {'equilibrado': 'Equilibrado', 'agresivo': 'Agresivo', 'prudente': 'Prudente'};
const Map<String, Color> _gcol = {
  'marron': Color(0xFF8D6E63),
  'celeste': Color(0xFF4FC3F7),
  'rosa': Color(0xFFEC407A),
  'naranja': Color(0xFFFB8C00),
  'rojo': Color(0xFFE53935),
  'amarillo': Color(0xFFFDD835),
  'verde': Color(0xFF43A047),
  'azul': Color(0xFF283593),
  'trans': Color(0xFF546E7A),
  'util': Color(0xFF90A4AE),
};

(int, int) _rc(int i) {
  if (i <= 10) return (10, 10 - i);
  if (i < 20) return (10 - (i - 10), 0);
  if (i <= 30) return (0, i - 20);
  return (i - 30, 10);
}

// ======================================================================
// Menú
// ======================================================================

class _Setup {
  final TextEditingController name;
  String token;
  bool bot;
  String style;
  _Setup(String n, this.token, {this.bot = false, this.style = 'equilibrado'}) : name = TextEditingController(text: n);
}

class MonopolioMenuPage extends StatefulWidget {
  const MonopolioMenuPage({super.key});
  @override
  State<MonopolioMenuPage> createState() => _MonopolioMenuPageState();
}

class _MonopolioMenuPageState extends State<MonopolioMenuPage> {
  final List<_Setup> ps = [_Setup('Jugador 1', _tokens[0]), _Setup('Robot 1', _tokens[1], bot: true)];
  int rounds = 40;
  Map<String, dynamic>? saved;

  @override
  void initState() {
    super.initState();
    _loadSave();
  }

  Future<void> _loadSave() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final s = sp.getString(_saveKey);
      if (s != null && mounted) setState(() => saved = jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final p in ps) {
      p.name.dispose();
    }
    super.dispose();
  }

  String _freeToken() {
    for (final t in _tokens) {
      if (!ps.any((p) => p.token == t)) return t;
    }
    return _tokens[0];
  }

  void _start() {
    final used = <String>{};
    final setups = <MSetup>[];
    for (var i = 0; i < ps.length; i++) {
      var n = ps[i].name.text.trim();
      if (n.isEmpty) n = 'Jugador ${i + 1}';
      if (!used.add(n)) n = '$n ${i + 1}';
      setups.add(MSetup(n, ps[i].token, bot: ps[i].bot, style: ps[i].style));
    }
    final g = MGame(DateTime.now().millisecondsSinceEpoch % 1000000007, setups, maxRounds: rounds);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => MonopolioPlayPage(game: g)));
  }

  void _resume() {
    try {
      final g = MGame.fromJson(saved!);
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => MonopolioPlayPage(game: g)));
    } catch (_) {
      _discard();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo recuperar la partida guardada.')));
    }
  }

  Future<void> _discard() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_saveKey);
    } catch (_) {}
    if (mounted) setState(() => saved = null);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _mtheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dueños de Ecuador'),
          actions: [
            IconButton(
              icon: const Icon(Icons.help_outline),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MonopolioHelpPage())),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('🏙️ Compra propiedades de Ecuador, cobra renta, construye casas y hoteles y arruina a tus rivales. ¡El último en pie gana!',
                style: TextStyle(fontSize: 15)),
            const SizedBox(height: 12),
            if (saved != null)
              Card(
                color: Colors.amber[100],
                child: ListTile(
                  leading: const Text('💾', style: TextStyle(fontSize: 26)),
                  title: const Text('Partida guardada'),
                  subtitle: const Text('Puedes continuar donde la dejaste.'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: _discard),
                    FilledButton(onPressed: _resume, child: const Text('Continuar')),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            for (var i = 0; i < ps.length; i++) _playerCard(i),
            if (ps.length < 6)
              TextButton.icon(
                onPressed: () => setState(() => ps.add(_Setup('Jugador ${ps.length + 1}', _freeToken()))),
                icon: const Icon(Icons.add),
                label: const Text('Agregar jugador'),
              ),
            const SizedBox(height: 8),
            Row(children: [
              const Text('Duración: '),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: rounds,
                items: const [
                  DropdownMenuItem(value: 25, child: Text('Corta (25 rondas)')),
                  DropdownMenuItem(value: 40, child: Text('Normal (40 rondas)')),
                  DropdownMenuItem(value: 80, child: Text('Larga (80 rondas)')),
                  DropdownMenuItem(value: 0, child: Text('Hasta que quede uno')),
                ],
                onChanged: (v) => setState(() => rounds = v ?? 40),
              ),
            ]),
            const SizedBox(height: 4),
            Text(rounds == 0 ? 'Gana el último que no quiebre (máximo 250 rondas; si nadie quiebra gana el mayor patrimonio).' : 'Al terminar las rondas gana quien tenga más patrimonio (dinero + propiedades + casas).',
                style: TextStyle(color: Colors.grey[700], fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: ps.length >= 2 ? _start : null,
              icon: const Icon(Icons.play_arrow),
              label: const Padding(padding: EdgeInsets.all(10), child: Text('¡Jugar!', style: TextStyle(fontSize: 18))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playerCard(int i) {
    final p = ps[i];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(border: Border.all(color: _pcol[i % _pcol.length], width: 3), borderRadius: BorderRadius.circular(10)),
              child: Text(p.token, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: p.name,
                maxLength: 14,
                decoration: const InputDecoration(labelText: 'Nombre', counterText: '', isDense: true),
              ),
            ),
            if (ps.length > 2)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                  ps[i].name.dispose();
                  ps.removeAt(i);
                }),
              ),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final t in _tokens)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ChoiceChip(
                    label: Text(t, style: const TextStyle(fontSize: 18)),
                    selected: p.token == t,
                    onSelected: ps.any((o) => o != p && o.token == t) ? null : (_) => setState(() => p.token = t),
                  ),
                ),
            ]),
          ),
          Row(children: [
            const Text('Robot'),
            Switch(value: p.bot, onChanged: (v) => setState(() => p.bot = v)),
            if (p.bot)
              DropdownButton<String>(
                value: p.style,
                items: [for (final e in _styleNames.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => setState(() => p.style = v ?? 'equilibrado'),
              ),
          ]),
        ]),
      ),
    );
  }
}

// ======================================================================
// Ayuda
// ======================================================================

class MonopolioHelpPage extends StatelessWidget {
  const MonopolioHelpPage({super.key});
  @override
  Widget build(BuildContext context) {
    const t = '''🎯 Objetivo
Quedarte con todo el dinero. Si un jugador no puede pagar, quiebra y sus bienes pasan a quien le cobró.

🎲 Tu turno
1. Toca "Tirar dados" y tu ficha avanza.
2. Si caes en una propiedad libre, puedes comprarla (o no).
3. Si caes en una propiedad ajena, pagas renta.
4. Si sacas dobles, tiras otra vez. Tres dobles seguidos: ¡a la cárcel!
5. Toca "Terminar turno".

🏘️ Colores
Si tienes todas las propiedades de un color, la renta se duplica y puedes construir casas (hasta 4) y luego un hotel. Se construye parejo: una casa en cada propiedad antes de poner la segunda.

🚌 Terminales y ⚡ servicios
Cuantas más tengas, más cobras.

🏦 Hipotecas
En "Administrar" puedes hipotecar una propiedad (recibes la mitad de su precio, pero no cobra renta) y recuperarla pagando un 10% más. Si no te alcanza para pagar una deuda, el juego vende casas e hipoteca por ti.

⛓️ Cárcel
Sales con dobles, pagando \$50, con una carta de "Sal de la cárcel" o al tercer intento.

📌 Reglas de esta versión
• No hay subastas: si no compras, la propiedad queda libre.
• No hay intercambios entre jugadores.
• Cada vez que pasas por la Salida cobras \$200.
• Impuestos: SRI \$200 e IVA \$100.''';
    return Theme(
      data: _mtheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Cómo se juega')),
        body: const SingleChildScrollView(padding: EdgeInsets.all(16), child: Text(t, style: TextStyle(fontSize: 15, height: 1.35))),
      ),
    );
  }
}

// ======================================================================
// Partida
// ======================================================================

class MonopolioPlayPage extends StatefulWidget {
  final MGame game;
  const MonopolioPlayPage({super.key, required this.game});
  @override
  State<MonopolioPlayPage> createState() => _MonopolioPlayPageState();
}

class _MonopolioPlayPageState extends State<MonopolioPlayPage> {
  late final MGame g = widget.game;
  bool _busy = false;
  bool _gone = false;
  int _lastLog = 0;

  @override
  void initState() {
    super.initState();
    _lastLog = g.log.length;
    WidgetsBinding.instance.addPostFrameCallback((_) => _pump());
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }

  Future<void> _save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (g.over) {
        await sp.remove(_saveKey);
      } else {
        await sp.setString(_saveKey, jsonEncode(g.toJson()));
      }
    } catch (_) {}
  }

  void _sound(String cmd, int before) {
    if (cmd == 'roll') {
      Sfx.play('dice');
    } else if (cmd == 'buy' || cmd.startsWith('b:') || cmd.startsWith('u:')) {
      Sfx.play('coin');
    } else if (cmd == 'end') {
      Sfx.play('click');
    } else {
      Sfx.play('pop');
    }
    for (var i = before; i < g.log.length; i++) {
      final l = g.log[i];
      if (l.contains('quiebra')) {
        Sfx.play('lose', delayMs: 300);
        HapticFeedback.heavyImpact();
      } else if (l.contains('de renta') && !g.me.bot) {
        Sfx.play('oops', delayMs: 250);
      } else if (l.contains('cárcel')) {
        Sfx.play('alarm', delayMs: 250);
      }
    }
  }

  void _do(String cmd) {
    final before = g.log.length;
    final e = g.apply(cmd);
    if (e.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
      return;
    }
    _sound(cmd, before);
    setState(() {});
    _save();
    if (g.over) {
      _finish();
    } else {
      _pump();
    }
  }

  Future<void> _pump() async {
    if (_busy || _gone) return;
    _busy = true;
    try {
      while (!_gone && !g.over && g.me.bot) {
        await Future<void>.delayed(const Duration(milliseconds: 750));
        if (_gone) break;
        final c = g.botCommand();
        if (c == null) break;
        final before = g.log.length;
        final e = g.apply(c);
        if (e.isNotEmpty) {
          g.runBots(maxSteps: 3);
        } else {
          _sound(c, before);
        }
        if (!mounted) break;
        setState(() {});
        _save();
      }
    } finally {
      _busy = false;
    }
    if (!_gone && g.over) _finish();
  }

  bool _finishing = false;
  void _finish() {
    if (_finishing || !mounted) return;
    _finishing = true;
    _save();
    Sfx.play('win', delayMs: 300);
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => MonopolioEndPage(game: g)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final humanTurn = !g.over && !g.me.bot;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('¿Salir de la partida?'),
            content: const Text('Se guarda automáticamente y podrás continuar después.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Seguir jugando')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Salir')),
            ],
          ),
        );
        if (ok == true && context.mounted) {
          _gone = true;
          Navigator.of(context).pop();
        }
      },
      child: Theme(
        data: _mtheme,
        child: Scaffold(
          appBar: AppBar(
            title: Text('Ronda ${g.round}${g.maxRounds > 0 ? ' de ${g.maxRounds}' : ''}'),
            actions: [
              IconButton(
                icon: const Icon(Icons.zoom_in),
                tooltip: 'Ampliar tablero',
                onPressed: _zoomBoard,
              ),
              IconButton(
                icon: const Icon(Icons.history),
                onPressed: _showLog,
              ),
              IconButton(
                icon: const Icon(Icons.help_outline),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MonopolioHelpPage())),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(6),
            children: [
              LayoutBuilder(builder: (c, cons) {
                final side = min(cons.maxWidth, 560.0);
                return Center(child: SizedBox(width: side, height: side, child: _board(side, humanTurn)));
              }),
              const SizedBox(height: 8),
              _players(),
            ],
          ),
        ),
      ),
    );
  }

  void _zoomBoard() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (c) => Theme(
        data: _mtheme,
        child: Scaffold(
          appBar: AppBar(title: const Text('Tablero ampliado (pellizca para mover/zoom)')),
          body: InteractiveViewer(
            constrained: false,
            minScale: 0.35,
            maxScale: 2.5,
            boundaryMargin: const EdgeInsets.all(60),
            child: SizedBox(width: 1100, height: 1100, child: _board(1100, false, zoom: true)),
          ),
        ),
      ),
    ));
  }

  void _showLog() {
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const Text('Historial', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (final l in g.log.reversed) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(l)),
          ],
        ),
      ),
    );
  }

  // ---------------- Tablero ----------------

  Widget _board(double side, bool humanTurn, {bool zoom = false}) {
    final cell = side / 11;
    final kids = <Widget>[];
    for (var i = 0; i < 40; i++) {
      final (r, c) = _rc(i);
      kids.add(Positioned(
        left: c * cell,
        top: r * cell,
        width: cell,
        height: cell,
        child: _cell(i, cell),
      ));
    }
    kids.add(Positioned(left: cell, top: cell, width: cell * 9, height: cell * 9, child: _center(cell * 9, humanTurn, zoom: zoom)));
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.black87, width: 1.5), color: const Color(0xFFCDE6D0)),
      child: Stack(children: kids),
    );
  }

  Widget _cell(int i, double cell) {
    final s = mSquares[i];
    final o = g.owner[i];
    final h = g.houseOf(i);
    final mort = g.mort.contains(i);
    final here = [for (var k = 0; k < g.ps.length; k++) if (g.ps[k].alive && g.ps[k].pos == i) k];
    final corner = i % 10 == 0;
    final gc = _gcol[s.group];
    final isCur = !g.over && g.ps[g.cur].pos == i;
    return GestureDetector(
      onTap: () => _showSquare(i),
      child: Container(
        margin: const EdgeInsets.all(0.5),
        decoration: BoxDecoration(
          color: mort ? Colors.grey[400] : (isCur ? const Color(0xFFFFF59D) : Colors.white),
          border: Border.all(color: isCur ? Colors.amber[800]! : (o != null ? _pcol[o % _pcol.length] : Colors.black45), width: isCur ? 3.5 : (o != null ? 2.2 : 0.6)),
        ),
        child: Stack(children: [
          Column(children: [
            if (s.kind == 'prop' && gc != null)
              Container(
                height: cell * 0.2,
                color: gc,
                child: h > 0
                    ? Center(
                        child: h == 5
                            ? Container(width: cell * 0.3, height: cell * 0.14, color: Colors.red[900])
                            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                for (var k = 0; k < h; k++)
                                  Container(width: cell * 0.12, height: cell * 0.14, margin: const EdgeInsets.symmetric(horizontal: 0.5), color: Colors.green[900]),
                              ]),
                      )
                    : null,
              ),
            Expanded(
              child: Center(
                child: Text(s.emoji, style: TextStyle(fontSize: corner ? cell * 0.55 : cell * 0.44)),
              ),
            ),
            if (cell >= 60)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(s.short, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: cell * 0.14, fontWeight: FontWeight.w600)),
              ),
            if (!corner)
              Padding(
                padding: const EdgeInsets.only(bottom: 1),
                child: Text(
                  s.price > 0 ? '\$${s.price}' : '',
                  style: TextStyle(fontSize: max(7.0, cell * 0.2), fontWeight: FontWeight.bold),
                ),
              ),
          ]),
          if (here.isNotEmpty)
            Positioned.fill(
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  children: [
                    for (final k in here)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _pcol[k % _pcol.length], width: 2.5),
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(1),
                        child: Text(g.ps[k].token, style: TextStyle(fontSize: here.length > 1 ? cell * 0.36 : cell * 0.52)),
                      ),
                  ],
                ),
              ),
            ),
          if (mort)
            Positioned(top: 0, right: 1, child: Text('H', style: TextStyle(fontSize: cell * 0.2, color: Colors.red[900], fontWeight: FontWeight.bold))),
        ]),
      ),
    );
  }

  void _showSquare(int i) {
    final s = mSquares[i];
    final o = g.owner[i];
    final lines = <String>[];
    if (s.kind == 'prop') {
      lines.add('Precio: \$${s.price}');
      lines.add('Renta: \$${s.rent[0]}  ·  con color completo: \$${s.rent[0] * 2}');
      lines.add('1 casa \$${s.rent[1]} · 2 casas \$${s.rent[2]} · 3 casas \$${s.rent[3]} · 4 casas \$${s.rent[4]}');
      lines.add('Hotel \$${s.rent[5]}');
      lines.add('Construir cada casa: \$${s.hc}');
    } else if (s.kind == 'trans') {
      lines.add('Precio: \$${s.price}');
      lines.add('Renta: \$25 · \$50 · \$100 · \$200 según cuántas terminales tengas.');
    } else if (s.kind == 'util') {
      lines.add('Precio: \$${s.price}');
      lines.add('Renta: 4 veces los dados (10 veces si tienes los dos servicios).');
    } else if (s.kind == 'tax') {
      lines.add('Pagas \$${s.tax} al banco.');
    } else if (s.kind == 'chance' || s.kind == 'chest') {
      lines.add('Toma una carta y obedece.');
    } else if (s.kind == 'go') {
      lines.add('Cada vez que pasas cobras \$$mGoPay.');
    } else if (s.kind == 'jail') {
      lines.add('Solo de visita, o preso si te mandan aquí.');
    } else if (s.kind == 'park') {
      lines.add('Descanso gratis, no pasa nada.');
    } else if (s.kind == 'gojail') {
      lines.add('¡Vas directo a la cárcel!');
    }
    if (o != null) {
      lines.add('');
      lines.add('Dueño: ${g.ps[o].token} ${g.ps[o].name}${g.mort.contains(i) ? ' (hipotecada)' : ''}');
      if (g.houseOf(i) > 0) lines.add(g.houseOf(i) == 5 ? 'Tiene un hotel' : 'Tiene ${g.houseOf(i)} casa(s)');
    }
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${s.emoji} ${s.name}'),
        content: Text(lines.join('\n')),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
      ),
    );
  }

  // ---------------- Centro ----------------

  Widget _center(double w, bool humanTurn, {bool zoom = false}) {
    final p = g.me;
    final col = _pcol[g.cur % _pcol.length];
    final buttons = <Widget>[];
    if (humanTurn) {
      switch (g.phase) {
        case 'pre':
          if (p.inJail) {
            buttons.add(_btn('Pagar \$$mJailFee', () => _do('jailpay'), enabled: p.cash >= mJailFee));
            if (p.cards > 0) buttons.add(_btn('Usar carta', () => _do('jailcard')));
          }
          buttons.add(_btn('🎲 Tirar dados', () => _do('roll'), primary: true));
          break;
        case 'buy':
          final s = mSquares[p.pos];
          buttons.add(_btn('Comprar \$${s.price}', () => _do('buy'), primary: true));
          buttons.add(_btn('No comprar', () => _do('skip')));
          break;
        case 'post':
          buttons.add(_btn('Terminar turno', () => _do('end'), primary: true));
          break;
      }
      if (g.phase == 'pre' || g.phase == 'post') {
        buttons.add(_btn('🏘️ Administrar', _manage));
      }
    }
    final last = g.log.length > 2 ? g.log.sublist(g.log.length - 2) : g.log;
    return Container(
      padding: const EdgeInsets.all(6),
      color: const Color(0xFFF1F8F2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Dueños de Ecuador', style: TextStyle(fontWeight: FontWeight.w900, fontSize: w * 0.065, color: Colors.green[900])),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: col.withOpacity(0.15), border: Border.all(color: col, width: 2), borderRadius: BorderRadius.circular(20)),
            child: Text('${p.token} ${p.name}: \$${p.cash}${p.inJail ? ' ⛓️' : ''}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: w * 0.055)),
          ),
          const SizedBox(height: 2),
          Text('📍 ${p.token} está en: ${mSquares[p.pos].emoji} ${mSquares[p.pos].name}',
              textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: w * 0.048, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _die(g.dice[0], w * 0.1),
            const SizedBox(width: 6),
            _die(g.dice[1], w * 0.1),
          ]),
          const SizedBox(height: 2),
          if (!humanTurn && !g.over) Text('🤖 Juega ${p.name}…', style: TextStyle(fontSize: w * 0.045)),
          Wrap(alignment: WrapAlignment.center, spacing: 4, runSpacing: 2, children: buttons),
          const SizedBox(height: 2),
          Expanded(
            child: ClipRect(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < last.length; i++)
                    Text(last[i],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: w * 0.04, color: i == last.length - 1 ? Colors.black : Colors.black54)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _btn(String t, VoidCallback f, {bool primary = false, bool enabled = true}) {
    final style = ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8, vertical: 0)),
      minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
    );
    return primary
        ? FilledButton(style: style, onPressed: enabled ? f : null, child: Text(t, style: const TextStyle(fontSize: 13)))
        : OutlinedButton(style: style, onPressed: enabled ? f : null, child: Text(t, style: const TextStyle(fontSize: 13)));
  }

  Widget _die(int v, double sz) {
    const pips = {
      1: [4],
      2: [0, 8],
      3: [0, 4, 8],
      4: [0, 2, 6, 8],
      5: [0, 2, 4, 6, 8],
      6: [0, 2, 3, 5, 6, 8],
    };
    final on = pips[v] ?? [4];
    return Container(
      width: sz,
      height: sz,
      padding: EdgeInsets.all(sz * 0.1),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black87, width: 1.5), borderRadius: BorderRadius.circular(sz * 0.18)),
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 9; i++)
            Center(child: on.contains(i) ? Container(width: sz * 0.16, height: sz * 0.16, decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle)) : null),
        ],
      ),
    );
  }

  // ---------------- Jugadores ----------------

  Widget _players() {
    return Column(children: [
      for (var i = 0; i < g.ps.length; i++)
        Card(
          color: i == g.cur && !g.over ? const Color(0xFFFFF9C4) : null,
          child: ListTile(
            dense: true,
            leading: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(border: Border.all(color: _pcol[i % _pcol.length], width: 3), borderRadius: BorderRadius.circular(8)),
              child: Text(g.ps[i].token, style: const TextStyle(fontSize: 22)),
            ),
            title: Text('${g.ps[i].name}${g.ps[i].bot ? ' 🤖' : ''}${g.ps[i].alive ? '' : '  (quebró)'}',
                style: TextStyle(fontWeight: FontWeight.bold, decoration: g.ps[i].alive ? null : TextDecoration.lineThrough)),
            subtitle: Text(g.ps[i].alive ? '${g.propsOf(i).length} propiedades · patrimonio \$${g.netWorth(i)}${g.ps[i].cards > 0 ? ' · 🎫' : ''}' : 'Eliminado'),
            trailing: Text('\$${g.ps[i].cash}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: g.ps[i].cash < 100 ? Colors.red[800] : Colors.green[800])),
            onTap: g.ps[i].alive ? () => _showProps(i) : null,
          ),
        ),
    ]);
  }

  void _showProps(int pi) {
    final list = g.propsOf(pi);
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          Text('${g.ps[pi].token} ${g.ps[pi].name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (list.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Todavía no tiene propiedades.')),
          for (final sq in list)
            ListTile(
              dense: true,
              leading: Container(width: 14, height: 30, color: _gcol[mSquares[sq].group] ?? Colors.grey),
              title: Text(mSquares[sq].name),
              subtitle: Text('${g.mort.contains(sq) ? 'Hipotecada · ' : ''}${g.houseOf(sq) == 5 ? 'Hotel' : (g.houseOf(sq) > 0 ? '${g.houseOf(sq)} casa(s)' : 'Sin casas')}'),
            ),
        ]),
      ),
    );
  }

  // ---------------- Administrar ----------------

  void _manage() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(builder: (c, setS) {
        final pi = g.cur;
        final list = g.propsOf(pi);
        void act(String cmd) {
          _do(cmd);
          setS(() {});
        }

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.8),
            child: ListView(padding: const EdgeInsets.all(12), children: [
              Text('Tus propiedades · dinero \$${g.me.cash}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Text('Para construir necesitas todas las propiedades del color y construir parejo.', style: TextStyle(fontSize: 12)),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Aún no tienes propiedades.')),
              for (final sq in list)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(width: 14, height: 24, color: _gcol[mSquares[sq].group] ?? Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(child: Text(mSquares[sq].name, style: const TextStyle(fontWeight: FontWeight.bold))),
                        Text(g.mort.contains(sq) ? 'Hipotecada' : (g.houseOf(sq) == 5 ? '🏨' : '🏠' * g.houseOf(sq))),
                      ]),
                      Wrap(spacing: 6, children: [
                        if (mSquares[sq].kind == 'prop')
                          OutlinedButton(
                              onPressed: g.canBuild(pi, sq) ? () => act('b:$sq') : null,
                              child: Text('Construir \$${mSquares[sq].hc}', style: const TextStyle(fontSize: 12))),
                        if (mSquares[sq].kind == 'prop')
                          OutlinedButton(
                              onPressed: g.canSell(pi, sq) ? () => act('s:$sq') : null,
                              child: Text('Vender casa +\$${mSquares[sq].hc ~/ 2}', style: const TextStyle(fontSize: 12))),
                        if (!g.mort.contains(sq))
                          OutlinedButton(
                              onPressed: g.canMortgage(pi, sq) ? () => act('m:$sq') : null,
                              child: Text('Hipotecar +\$${mSquares[sq].price ~/ 2}', style: const TextStyle(fontSize: 12))),
                        if (g.mort.contains(sq))
                          OutlinedButton(
                              onPressed: g.canUnmortgage(pi, sq) ? () => act('u:$sq') : null,
                              child: Text('Recuperar \$${g.unmortgageCost(sq)}', style: const TextStyle(fontSize: 12))),
                      ]),
                    ]),
                  ),
                ),
            ]),
          ),
        );
      }),
    );
  }
}

// ======================================================================
// Final
// ======================================================================

class MonopolioEndPage extends StatelessWidget {
  final MGame game;
  const MonopolioEndPage({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final st = game.standings();
    final w = game.winner;
    return Theme(
      data: _mtheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Fin de la partida'), automaticallyImplyLeading: false),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: Text(w == null ? '🤝' : '🏆', style: const TextStyle(fontSize: 64))),
            Center(
              child: Text(w == null ? 'Nadie ganó' : '¡Gana ${game.ps[w].token} ${game.ps[w].name}!',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 6),
            Text(
              game.ps.where((p) => p.alive).length <= 1
                  ? 'Todos los demás quebraron.'
                  : 'Se terminaron las ${game.maxRounds > 0 ? game.maxRounds : 250} rondas y gana quien tiene más patrimonio (dinero + propiedades + casas).',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            for (var k = 0; k < st.length; k++)
              Card(
                child: ListTile(
                  leading: Text('${k + 1}º', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  title: Text('${game.ps[st[k]].token} ${game.ps[st[k]].name}'),
                  subtitle: Text(game.ps[st[k]].alive
                      ? 'Dinero \$${game.ps[st[k]].cash} · ${game.propsOf(st[k]).length} propiedades\nRentas cobradas \$${game.ps[st[k]].rentGot} · pagadas \$${game.ps[st[k]].rentPaid}'
                      : 'Quebró'),
                  trailing: Text(game.ps[st[k]].alive ? '\$${game.netWorth(st[k])}' : '—', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Padding(padding: EdgeInsets.all(10), child: Text('Volver al menú'))),
          ],
        ),
      ),
    );
  }
}

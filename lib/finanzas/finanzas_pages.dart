// Pantallas de "Imperio de Negocios": menú, partida, reporte y final.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import '../game_service.dart';
import '../sfx.dart';
import 'engine.dart';
import 'online.dart';

final ThemeData _ftheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
  scaffoldBackgroundColor: const Color(0xFFF3F8F1),
);

String money(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}\$$b';
}

String pct(double r) => '${(r * 100).toStringAsFixed(2)}%';

const List<Color> _pcolors = [
  Color(0xFF1565C0),
  Color(0xFFC62828),
  Color(0xFF2E7D32),
  Color(0xFFEF6C00),
];

// ======================================================================
// Menú
// ======================================================================

class _Setup {
  String name;
  bool bot;
  String style;
  _Setup(this.name, this.bot, this.style);
}

class FinanzasMenuPage extends StatefulWidget {
  const FinanzasMenuPage({super.key});
  @override
  State<FinanzasMenuPage> createState() => _FinanzasMenuPageState();
}

class _FinanzasMenuPageState extends State<FinanzasMenuPage> {
  bool coop = false;
  int months = 24;
  int onHumans = 2;
  int onBots = 0;
  bool _busyOn = false;
  final TextEditingController onName = TextEditingController();
  final TextEditingController onCode = TextEditingController();
  final List<_Setup> ps = [
    _Setup('Jugador 1', false, 'equilibrado'),
    _Setup('Ana', true, 'ahorrador'),
    _Setup('Beto', true, 'arriesgado'),
  ];

  void _start() {
    if (ps.every((p) => p.bot)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Necesitas al menos un jugador humano.')));
      return;
    }
    final players = <Player>[];
    for (var i = 0; i < ps.length; i++) {
      var n = ps[i].name.trim();
      if (n.isEmpty) n = ps[i].bot ? 'Robot ${i + 1}' : 'Jugador ${i + 1}';
      players.add(Player(n, bot: ps[i].bot, style: ps[i].style));
    }
    final seed = DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
    final g = Finanzas(players, length: months, coop: coop, seed: seed);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => FinanzasPlayPage(g: g)));
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((sp) {
      final n = sp.getString('fin_name');
      if (n != null && mounted && onName.text.isEmpty) onName.text = n;
    }).catchError((_) {});
  }

  @override
  void dispose() {
    onName.dispose();
    onCode.dispose();
    super.dispose();
  }

  Future<String?> _prepName() async {
    final n = onName.text.trim();
    if (n.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Escribe tu nombre para jugar en línea.')));
      return null;
    }
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('fin_name', n);
    } catch (_) {}
    return n;
  }

  Future<void> _create() async {
    if (_busyOn) return;
    final n = await _prepName();
    if (n == null) return;
    setState(() => _busyOn = true);
    try {
      final code = await FinanzasOnline.create(n, onHumans, onBots, coop, months);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => FinanzasOnlinePage(code: code)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo crear la sala: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyOn = false);
    }
  }

  Future<void> _joinRoom() async {
    if (_busyOn) return;
    final n = await _prepName();
    if (n == null) return;
    final code = cleanCode(onCode.text);
    if (code.length != 5) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('El código tiene 5 caracteres.')));
      return;
    }
    setState(() => _busyOn = true);
    try {
      final err = await FinanzasOnline.join(code, n);
      if (!mounted) return;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      } else {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => FinanzasOnlinePage(code: code)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo unir: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyOn = false);
    }
  }

  Widget _onlineCard() {
    final maxBots = (4 - onHumans).clamp(0, 2);
    if (onBots > maxBots) onBots = maxBots;
    return Card(
      color: const Color(0xFFE3F2FD),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🌐 Jugar en línea (cada uno con su celular)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Usa el modo y la duración de arriba. El anfitrión crea la sala y comparte el código.',
                style: TextStyle(fontSize: 12.5, color: Colors.black54)),
            const SizedBox(height: 8),
            TextField(
              controller: onName,
              maxLength: 14,
              decoration: const InputDecoration(labelText: 'Tu nombre', counterText: '', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Row(children: [
              const Text('Personas: '),
              DropdownButton<int>(
                value: onHumans,
                items: [for (final i in [2, 3, 4]) DropdownMenuItem(value: i, child: Text('$i'))],
                onChanged: (v) => setState(() => onHumans = v ?? 2),
              ),
              const SizedBox(width: 16),
              const Text('Robots: '),
              DropdownButton<int>(
                value: onBots,
                items: [for (var i = 0; i <= maxBots; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                onChanged: (v) => setState(() => onBots = v ?? 0),
              ),
            ]),
            FilledButton.icon(
              onPressed: _busyOn ? null : _create,
              icon: const Icon(Icons.add),
              label: const Text('Crear sala'),
            ),
            const Divider(height: 20),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: onCode,
                  maxLength: 5,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Código de sala', counterText: '', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _busyOn ? null : _joinRoom, child: const Text('Unirme')),
            ]),
          ],
        ),
      ),
    );
  }

  static const _styles = {'ahorrador': 'Ahorrador', 'equilibrado': 'Equilibrado', 'arriesgado': 'Arriesgado'};

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _ftheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Imperio de Negocios'),
          actions: [
            IconButton(
              tooltip: 'Glosario',
              icon: const Icon(Icons.menu_book),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const FinanzasGlossaryPage())),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF00897B)]),
              ),
              child: const Text(
                '💰 Empiezas casi desde cero: un empleo, 1.000 dólares y muchas decisiones. '
                'Trabaja, ahorra, abre negocios, contrata, invierte en bolsa, importa mercadería, '
                'pide préstamos y págalos… mientras el mundo te sorprende con crisis, pandemias e inflación.\n\n'
                'Cada mes tienes 2 acciones. ¡Aprenderás jugando!',
                style: TextStyle(color: Colors.white, height: 1.35),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const FinanzasHelpPage())),
              icon: const Icon(Icons.help_outline),
              label: const Text('❓ Cómo jugar'),
            ),
            const SizedBox(height: 6),
            const Text('Modo de juego', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('🏆 Competitivo')),
                ButtonSegment(value: true, label: Text('🤝 Cooperativo')),
              ],
              selected: {coop},
              onSelectionChanged: (s) => setState(() => coop = s.first),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                coop
                    ? 'Todos juegan en el mismo equipo: ganan si entre todos llegan a la meta de patrimonio. '
                        'Pueden regalarse dinero para ayudarse.'
                    : 'Gana quien termine con más patrimonio. Pero todos se llevan premios y lecciones.',
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ),
            const SizedBox(height: 6),
            const Text('Duración', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 12, label: Text('12 meses')),
                ButtonSegment(value: 24, label: Text('24 meses')),
                ButtonSegment(value: 36, label: Text('36 meses')),
              ],
              selected: {months},
              onSelectionChanged: (s) => setState(() => months = s.first),
            ),
            const SizedBox(height: 14),
            const Text('Jugadores (hasta 4)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (var i = 0; i < ps.length; i++)
              Card(
                key: ValueKey(ps[i]),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  child: Row(
                    children: [
                      CircleAvatar(backgroundColor: _pcolors[i], radius: 8),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: ps[i].name,
                          maxLength: 14,
                          decoration: const InputDecoration(counterText: '', border: InputBorder.none),
                          onChanged: (v) => ps[i].name = v,
                        ),
                      ),
                      if (ps[i].bot)
                        DropdownButton<String>(
                          value: ps[i].style,
                          underline: const SizedBox(),
                          items: [
                            for (final e in _styles.entries)
                              DropdownMenuItem(value: e.key, child: Text('🤖 ${e.value}')),
                          ],
                          onChanged: (v) => setState(() => ps[i].style = v ?? 'equilibrado'),
                        )
                      else
                        const Text('🧑 Humano'),
                      Switch(
                        value: ps[i].bot,
                        onChanged: (v) => setState(() => ps[i].bot = v),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: ps.length > 1 ? () => setState(() => ps.removeAt(i)) : null,
                      ),
                    ],
                  ),
                ),
              ),
            if (ps.length < 4)
              TextButton.icon(
                onPressed: () =>
                    setState(() => ps.add(_Setup('Jugador ${ps.length + 1}', false, 'equilibrado'))),
                icon: const Icon(Icons.add),
                label: const Text('Añadir jugador'),
              ),
            const Text('El interruptor cambia entre humano y robot. Aquí los humanos se pasan el mismo celular; para usar un celular por persona, juega en línea (abajo).',
                style: TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _start,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('¡COMENZAR!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(height: 16),
            _onlineCard(),
          ],
        ),
      ),
    );
  }
}

class FinanzasHelpPage extends StatelessWidget {
  const FinanzasHelpPage({super.key});

  static const List<String> _sections = [
    '🎯 Objetivo|Terminar con el mayor patrimonio (todo lo que tienes menos lo que debes). En el modo cooperativo, '
        'todos juntos deben llegar a la meta del equipo.',
    '📅 Cómo avanza|Cada turno es un mes. Tienes 2 acciones por mes. Cuando termines, toca "Terminar el mes": '
        'se cobran ingresos, se pagan gastos e intereses, y ocurre un evento real (bolsa, pandemia, inflación…).',
    '💵 Ingresos|Tu sueldo del empleo, el trabajo extra, las ganancias de tus negocios, las rentas de tus propiedades, '
        'los intereses del banco y las ganancias de tus inversiones.',
    '🧾 Gastos|Cada mes pagas alimentación, arriendo (si no vives en casa propia), servicios, transporte, ropa y tus seguros. '
        'Si tienes deudas, también intereses. Los gustos (ropa nueva, cenas, vacaciones) y el auto son decisiones tuyas.',
    '🏢 Negocios|Abre agencias, tiendas, restaurantes o una fintech y ponles tu nombre. Contrata empleados: rinden más de lo que cuestan. '
        'Si el negocio va mal, pierdes dinero.',
    '🏦 Banco|Ahorra con intereses, abre pólizas a plazo fijo (pagan más pero bloquean el dinero) o pide préstamos. '
        'Las deudas cuestan intereses: págalas a tiempo.',
    '📈 Inversiones|Bolsa (acciones) y criptomonedas: pueden subir o bajar mucho. Diversificar reduce el riesgo.',
    '🏠 Vivienda y auto|Compra un departamento o una casa con hipoteca, para vivir (sin arriendo) o para rentar. '
        'Un auto pierde valor cada mes: es un gasto, no una inversión.',
    '📦 Comercio|Compra mercadería local (rápido y caro) o impórtala (barato, con aranceles, tarda 2 meses) y véndela.',
    '🛡️ Seguros|Salud, negocio y legal. Cuestan poco al mes y te salvan en emergencias.',
    '🧾 Impuestos|Cada 3 meses declaras impuestos. Declarar todo es lo correcto; evadir puede terminar en multa, juicio y cárcel.',
    '🏚️ Quiebra|Si tus deudas superan lo que puedes pagar, quiebras: pierdes tus bienes, pero puedes empezar de nuevo.',
    '🏆 Final|Todos reciben premios y lecciones, gane quien gane.',
  ];

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _ftheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('❓ Cómo jugar')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final t in _sections)
              Card(
                child: ListTile(
                  title: Text(t.split('|').first, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(t.split('|').last),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FinanzasGlossaryPage extends StatelessWidget {
  const FinanzasGlossaryPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _ftheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('📖 Glosario financiero')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final t in glossaryTerms)
              Card(
                child: ListTile(
                  title: Text(t.split('|').first, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(t.split('|').last),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Partida
// ======================================================================

class FinanzasPlayPage extends StatefulWidget {
  final Finanzas? game;
  final OnlineCtl? net; // partida en línea (cada uno con su celular)
  const FinanzasPlayPage({super.key, Finanzas? g, this.net})
      : game = g,
        assert(g != null || net != null);
  @override
  State<FinanzasPlayPage> createState() => _FinanzasPlayPageState();
}

class _FinanzasPlayPageState extends State<FinanzasPlayPage> {
  Finanzas get g => widget.net?.g ?? widget.game!;
  OnlineCtl? get net => widget.net;
  bool get online => net != null;
  bool get myTurn => !online || g.cur == net!.mySlot;
  Player get _mp => online ? g.ps[net!.mySlot] : g.me;
  bool _sending = false;
  bool _ended = false;
  int _reportedMonth = 1;
  bool handoff = false;
  bool pendingReport = false;
  bool tutoPending = false;
  int tuto = -1; // paso del tutorial (-1 = oculto)
  final _kCash = GlobalKey();
  final _kActions = GlobalKey();
  final _kNet = GlobalKey();
  final _kCredit = GlobalKey();
  final _kExp = GlobalKey();
  final _kGrid = GlobalKey();
  final _kEnd = GlobalKey();
  int get humans => online ? 1 : g.ps.where((p) => !p.bot).length;

  @override
  void initState() {
    super.initState();
    _reportedMonth = g.month;
    net?.addListener(_onNet);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!online) g.runBots();
      if (mounted) setState(() => handoff = humans > 1);
      var off = false;
      try {
        final sp = await SharedPreferences.getInstance();
        off = sp.getBool('fin_tuto_off') ?? false;
      } catch (_) {}
      if (!mounted) return;
      if (off) return;
      if (handoff || !myTurn) {
        tutoPending = true;
      } else {
        setState(() => tuto = 0);
      }
    });
  }

  @override
  void dispose() {
    net?.removeListener(_onNet);
    super.dispose();
  }

  void _onNet() {
    if (!mounted || _ended) return;
    if (g.over) {
      _ended = true;
      Sfx.play('win');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => FinanzasEndPage(g: g)),
      );
      return;
    }
    final newMonth = g.month > _reportedMonth;
    _reportedMonth = g.month;
    setState(() {});
    if (newMonth) WidgetsBinding.instance.addPostFrameCallback((_) => _showReport());
    if (tutoPending && myTurn && tuto < 0) {
      tutoPending = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => tuto = 0);
      });
    }
  }

  Future<void> _tutoOff() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool('fin_tuto_off', true);
    } catch (_) {}
    if (mounted) setState(() => tuto = -1);
  }

  late final List<_TStep> _steps = [
    _TStep(null, '👋 ¡Bienvenido a Imperio de Negocios!',
        'Empiezas casi de cero y tu meta es hacer crecer tu patrimonio. Te explico cada parte de la pantalla, '
        'toca "Siguiente".'),
    _TStep(_kCash, '💵 Efectivo',
        'Es el dinero que tienes en la mano. Lo usas para pagar todo: negocios, inversiones y gastos. '
        'Si se acaba y debes pagar, tendrás que vender cosas… o quebrar.'),
    _TStep(_kActions, '⚡ Acciones',
        'Cada mes tienes 2 acciones: abrir un negocio, contratar, comprar acciones, pedir un préstamo, trabajar extra… '
        'Depositar o retirar en el banco y pagar deudas no gastan acciones. Al terminar el mes se recuperan.'),
    _TStep(_kNet, '⚖️ Patrimonio',
        'Todo lo que tienes (efectivo, ahorros, negocios, propiedades, auto, inversiones) menos lo que debes. '
        'Es el número que cuenta para ganar.'),
    _TStep(_kCredit, '🪪 Puntaje de crédito',
        'Mide qué tan bien pagas tus deudas (300 a 850). Si pagas a tiempo sube y te prestan más barato; '
        'si no pagas, baja.'),
    _TStep(_kExp, '🧾 Gastos fijos',
        'Cada mes pagas alimentación, arriendo, servicios, transporte, ropa y seguros. Aquí ves cuánto gastas e ingresas '
        'al mes. Si los gastos son mayores que los ingresos, tu dinero se acaba. El detalle está en 🛍️ Vida y gastos.'),
    _TStep(_kGrid, '🧩 Tu menú de decisiones',
        '💼 Trabajo: sueldo y trabajo extra.\n🏢 Negocios: abre, contrata y vende.\n🏦 Banco: ahorros, pólizas y préstamos.\n'
        '📈 Bolsa y ₿ Cripto: invierte.\n🏠 Inmuebles: casa o departamento, para vivir o rentar.\n📦 Comercio: compra e importa.\n'
        '🛡️ Seguros: protégete.\n🛍️ Vida y gastos: auto, ropa, gustos.\n🧾 Balance: tus activos y pasivos.\n🏆 Marcador.'),
    _TStep(_kEnd, '✅ Terminar el mes',
        'Cuando termines tus acciones, toca aquí. Se cobran ingresos, se pagan gastos e intereses, y ocurre un evento del mundo real '
        '(crisis, pandemia, inflación…) con una lección. Cada 3 meses se declaran impuestos.'),
    _TStep(null, '🎯 ¡Listo! Algunos consejos',
        '• Primero trabaja extra y ahorra un colchón.\n• Abre un negocio barato y contrátale gente.\n'
        '• Protégete con seguros antes de que llegue una crisis.\n• No gastes más de lo que ganas.\n'
        'Puedes repetir este tutorial con el botón ❓ de arriba.'),
  ];

  Widget _tutorial() {
    final st = _steps[tuto];
    final size = MediaQuery.of(context).size;
    Rect? hole;
    final ctx = st.key?.currentContext;
    if (ctx != null) {
      final box = ctx.findRenderObject();
      if (box is RenderBox && box.hasSize) hole = box.localToGlobal(Offset.zero) & box.size;
    }
    final h = hole;
    final last = tuto == _steps.length - 1;
    final big = h != null && h.height > size.height * 0.35;
    final below = h == null || h.center.dy < size.height * 0.5;
    final bubble = Card(
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(st.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(st.text, style: const TextStyle(height: 1.35)),
            const SizedBox(height: 8),
            Row(
              children: [
                if (tuto == 0) TextButton(onPressed: _tutoOff, child: const Text('No mostrar más')),
                const Spacer(),
                if (!last) TextButton(onPressed: () => setState(() => tuto = -1), child: const Text('Saltar')),
                FilledButton(
                  onPressed: () => setState(() => tuto = last ? -1 : tuto + 1),
                  child: Text(last ? '¡A jugar!' : 'Siguiente ▶'),
                ),
              ],
            ),
            Text('${tuto + 1} / ${_steps.length}', style: const TextStyle(color: Colors.black45, fontSize: 11)),
          ],
        ),
      ),
    );
    return Stack(children: [
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: CustomPaint(painter: _ScrimPainter(h)),
        ),
      ),
      Positioned(
        left: 14,
        right: 14,
        top: h == null ? size.height * 0.22 : (big ? null : (below ? h.bottom + 18 : null)),
        bottom: h == null ? null : (big ? 14.0 : (below ? null : size.height - h.top + 18)),
        child: bubble,
      ),
    ]);
  }

  // ---- utilidades --------------------------------------------------

  Widget _small(String label, VoidCallback? onTap) => FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 36)),
        child: Text(label, style: const TextStyle(fontSize: 13)),
      );

  Widget _wrap(List<Widget> kids) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Wrap(spacing: 8, runSpacing: 6, children: kids),
      );

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 2),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      );

  Widget _p(String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(t, style: const TextStyle(color: Colors.black87, height: 1.3)),
      );

  Widget _kv(String k, String v, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(k, style: TextStyle(fontWeight: bold ? FontWeight.bold : null))),
            Text(v,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.w600, color: color)),
          ],
        ),
      );

  void _sheet(String title, List<Widget> Function(void Function(Res) act) build) {
    var msg = '';
    var ok = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          void act(Res r) {
            msg = r.msg;
            ok = r.ok;
            Sfx.play(r.ok ? 'pop' : 'tick');
            setS(() {});
            setState(() {});
          }

          final h = MediaQuery.of(ctx).size.height;
          return SafeArea(
            child: SizedBox(
              height: h * 0.86,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                    child: Row(children: [
                      Expanded(
                          child: Text(title,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                      Text('⚡ ${g.actions}', style: const TextStyle(fontSize: 16)),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                    ]),
                  ),
                  if (msg.isNotEmpty)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ok ? const Color(0xFFDFF3DD) : const Color(0xFFFBE0DE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(msg),
                    ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: build(act),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---- categorías --------------------------------------------------

  void _openWork() => _sheet('💼 Trabajo', (act) {
        final p = g.me;
        return [
          _p(p.employed
              ? 'Tienes un empleo: recibes ${money(salaryAmt)} cada mes. Pero si tienes un negocio sin empleados, '
                  'rinde menos porque no le dedicas todo tu tiempo.'
              : 'No tienes empleo. Tus negocios rinden al máximo, pero no recibes sueldo.'),
          _h('Ganar dinero extra'),
          _p('Vende tus servicios por tu cuenta (diseño, reparaciones, clases): entre \$250 y \$450 una vez por mes.'),
          _wrap([_small('🛠️ Trabajo extra (1 acción)', p.gigDone ? null : () => act(g.takeGig()))]),
          _h('Tu empleo'),
          _wrap([
            if (p.employed) _small('Renunciar', () => act(g.quitJob())),
            if (!p.employed) _small('Buscar empleo (1 acción)', () => act(g.findJob())),
          ]),
          _p('💡 Tu sueldo es una sola fuente de ingresos. Tener varias (negocios, rentas, inversiones) te protege.'),
        ];
      });

  void _openBiz() => _sheet('🏢 Negocios', (act) {
        final p = g.me;
        return [
          _p('Un negocio genera ingresos cada mes pero tiene costos fijos y sueldos. Si le va mal, pierdes dinero.'),
          if (p.biz.isNotEmpty) _h('Tus negocios'),
          for (var i = 0; i < p.biz.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p.biz[i].t.emoji} ${p.biz[i].name}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(p.biz[i].t.name, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  Text('Empleados: ${p.biz[i].staff}/${p.biz[i].t.cap} · '
                      'Ganancia estimada: ${money(g.bizNetEstimate(p, p.biz[i]))}/mes'
                      '${p.biz[i].closed > 0 ? ' · 🔥 CERRADO' : ''}'),
                  _wrap([
                    _small('Contratar (${money(wageAmt)}/mes)', () => act(g.hire(i))),
                    _small('Despedir', () => act(g.fire(i))),
                    _small('Vender (${money((p.biz[i].t.cost * 0.8).round())})', () => act(g.sellBiz(i))),
                  ]),
                ]),
              ),
            ),
          ],
          _h('Abrir un negocio nuevo'),
          for (final t in bizTypes)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${t.emoji} ${t.name} · ${money(t.cost)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(t.desc),
                  Text('Ganancia aprox.: ${money(t.base - t.fixed)}/mes sin empleados · riesgo '
                      '${t.vol >= 0.4 ? 'muy alto' : (t.vol >= 0.18 ? 'medio' : 'bajo')}',
                      style: const TextStyle(color: Colors.black54, fontSize: 13)),
                  _wrap([
                    _small('Abrir (1 acción)', () async {
                      final n = await _askName(t);
                      if (n != null) act(g.buyBiz(t.id, name: n));
                    }),
                  ]),
                ]),
              ),
            ),
        ];
      });

  Future<String?> _askName(BizType t) {
    final ctl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${t.emoji} Nombre de tu negocio'),
        content: TextField(
          controller: ctl,
          maxLength: 22,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: 'Ej: ${t.name} El Progreso'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, ctl.text), child: const Text('¡Abrir!')),
        ],
      ),
    );
  }

  void _openBank() => _sheet('🏦 Banco', (act) {
        final p = g.me;
        return [
          _kv('Efectivo', money(p.cash)),
          _kv('Ahorros', '${money(p.savings)} (gana ${pct(g.savRate())} al mes)'),
          _kv('Puntaje de crédito', '${p.credit}'),
          _h('Cuenta de ahorros (no gasta acciones)'),
          _p('Seguro y con intereses. El dinero en el banco no te lo roban.'),
          _wrap([
            for (final n in [100, 500, 1000]) _small('Depositar ${money(n)}', () => act(g.deposit(n))),
            _small('Depositar todo', () => act(g.deposit(p.cash))),
          ]),
          _wrap([
            for (final n in [100, 500, 1000]) _small('Retirar ${money(n)}', () => act(g.withdraw(n))),
            _small('Retirar todo', () => act(g.withdraw(p.savings))),
          ]),
          _h('Póliza a plazo fijo (6 meses)'),
          _p('Pagan más (${pct(g.termRate())} mensual) pero el dinero queda bloqueado. Si lo sacas antes pierdes los intereses y pagas 2% de multa.'),
          _wrap([for (final n in [500, 1000, 2000]) _small('Invertir ${money(n)} (1 acción)', () => act(g.openTerm(n)))]),
          for (var i = 0; i < p.deps.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('📜 ${money(p.deps[i].amount)} · faltan ${p.deps[i].left} meses'),
              trailing: TextButton(onPressed: () => act(g.breakTerm(i)), child: const Text('Romper')),
            ),
          _h('Préstamos'),
          _p('Te dan dinero hoy, pero pagas intereses cada mes (${pct(g.loanRate(p))} ahora). '
              'Tu límite: ${money(g.creditLimit(p))}. Si no puedes pagar, tu puntaje baja y puedes quebrar.'),
          _wrap([for (final n in [500, 1000, 2000, 4000]) _small('Pedir ${money(n)} (1 acción)', () => act(g.borrow(n)))]),
          for (var i = 0; i < p.loans.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p.loans[i].kind == 'hipoteca' ? '🏠 Hipoteca' : '💳 Préstamo'}: ${money(p.loans[i].principal)} '
                      'al ${pct(p.loans[i].rate)} mensual'),
                  _wrap([
                    _small('Pagar ${money(500)}', () => act(g.repay(i, 500))),
                    _small('Pagar todo', () => act(g.repay(i, p.loans[i].principal))),
                  ]),
                ]),
              ),
            ),
        ];
      });

  void _openStocks(String title, List<String> ids, String lesson) => _sheet(title, (act) {
        final p = g.me;
        return [
          _p(lesson),
          _kv('Efectivo', money(p.cash)),
          for (final id in ids) ...[
            _h('${stockDef(id).emoji} ${stockDef(id).name}'),
            _p(stockDef(id).desc),
            _kv('Precio', money(g.price[id]!.round()), bold: true),
            _kv('Tienes', '${p.hold[id]} (${money((p.hold[id]! * g.price[id]!).round())})'),
            _wrap([
              for (final n in [1, 5, 10]) _small('Comprar $n', () => act(g.buyStock(id, n))),
              _small('Comprar con la mitad del efectivo', () {
                final q = (p.cash * 0.5 / g.price[id]! / 1.01).floor();
                act(g.buyStock(id, q));
              }),
            ]),
            _wrap([
              for (final n in [1, 5]) _small('Vender $n', () => act(g.sellStock(id, n))),
              _small('Vender todo', () => act(g.sellStock(id, p.hold[id]!))),
            ]),
          ],
          _p('Cada compra o venta gasta 1 acción y cobra 1% de comisión.'),
        ];
      });

  void _openProp() => _sheet('🏠 Inmuebles', (act) {
        final p = g.me;
        final dep = g.kindValue('depto');
        final casa = g.kindValue('casa');
        return [
          _p('Una propiedad puede ser para vivir (no pagas arriendo) o para rentar (cobras ~0,5% de su valor cada mes). '
              'Pagas 20% de entrada y el resto con una hipoteca. Su precio sube y baja.'),
          _kv('Departamento', money(dep), bold: true),
          _kv('Casa', money(casa), bold: true),
          _kv('Tu vivienda hoy',
              p.estates.any((e) => e.live) ? 'Propia 🏡' : 'Arriendo (${money(g.expenseItems(p)[1].amount)}/mes)'),
          _h('Comprar (1 acción)'),
          _wrap([
            _small('🏢 Depto para rentar · entrada ${money((dep * 0.2).round())}', () => act(g.buyProp())),
            _small('🏢 Depto para vivir', () => act(g.buyProp(live: true))),
            _small('🏡 Casa para rentar · entrada ${money((casa * 0.2).round())}', () => act(g.buyProp(kind: 'casa'))),
            _small('🏡 Casa para vivir', () => act(g.buyProp(kind: 'casa', live: true))),
          ]),
          if (p.estates.isNotEmpty) _h('Tus propiedades'),
          for (var i = 0; i < p.estates.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p.estates[i].emoji} ${p.estates[i].name} · vale ${money(g.kindValue(p.estates[i].kind))}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(p.estates[i].live
                      ? 'Vives aquí (sin arriendo ni renta).'
                      : 'En renta: te da ${money((g.kindValue(p.estates[i].kind) * 0.005).round())}/mes.'),
                  _wrap([
                    _small(p.estates[i].live ? 'Rentarla' : 'Mudarme aquí', () => act(g.toggleLive(i))),
                    _small('Vender (1 acción)', () => act(g.sellProp(i))),
                  ]),
                ]),
              ),
            ),
          _p('💡 Las tasas de interés altas hacen bajar los precios de las propiedades.'),
        ];
      });

  void _openLife() => _sheet('🛍️ Vida y gastos', (act) {
        final p = g.me;
        final items = g.expenseItems(p);
        var interest = 0;
        for (final l in p.loans) {
          interest += (l.principal * l.rate).round();
        }
        return [
          _p('Vivir cuesta: cada mes pagas estos gastos sí o sí. Mientras más gastos fijos tengas, más difícil ahorrar.'),
          _h('🧾 Gastos fijos del mes'),
          for (final e in items) _kv('${e.emoji} ${e.label}', money(e.amount)),
          if (interest > 0) _kv('💳 Intereses de tus deudas', money(interest)),
          const Divider(),
          _kv('Total al mes', money(g.expenseTotal(p) + interest), bold: true),
          _p('Los seguros se activan en 🛡️ Seguros. El arriendo desaparece si vives en una propiedad tuya (🏠 Inmuebles).'),
          _h('🚗 Auto'),
          _p('Un auto da comodidad, pero pierde valor cada mes (≈2%), y gastas más en combustible y mantenimiento. '
              'Es un gasto, no una inversión.'),
          if (p.carValue > 0)
            _kv('Tu auto vale hoy', money(p.carValue), bold: true)
          else
            _kv('Precio de un auto nuevo', money(carPrice), bold: true),
          _wrap([
            if (p.carValue == 0) _small('Comprar al contado (1 acción)', () => act(g.buyCar())),
            if (p.carValue == 0)
              _small('Financiado · entrada ${money((carPrice * 0.2).round())}', () => act(g.buyCar(finance: true))),
            if (p.carValue > 0) _small('Vender (1 acción)', () => act(g.sellCar())),
          ]),
          _h('🎁 Gustos personales (1 acción cada uno)'),
          _p('Disfrutar está bien, pero el dinero que gastas en gustos no vuelve. Bienestar acumulado: ${p.joy} 😊'),
          for (final w in wantDefs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Text(w.emoji, style: const TextStyle(fontSize: 28)),
              title: Text('${w.name} · ${money(w.cost)}'),
              subtitle: Text('${w.desc} (+${w.joy} 😊)'),
              trailing: TextButton(onPressed: () => act(g.buyWant(w.id)), child: const Text('Comprar')),
            ),
        ];
      });

  void _openTrade() => _sheet('📦 Comercio e importaciones', (act) {
        final p = g.me;
        return [
          _p('Los comerciantes compran barato y venden caro. Importar sale más barato, '
              'pero paga aranceles y demora 2 meses (¡y puede haber huelgas!).'),
          _kv('Precio de mercado hoy', money(g.goodsPrice.round()), bold: true),
          _kv('Comprar local (inmediato)', money(g.localPrice())),
          _kv('Importar (aranceles ${(g.tariff * 100).round()}%)', money(g.importPrice())),
          _kv('Vender a', money(g.sellPrice())),
          _kv('En bodega', '${p.goods} unidades'),
          _kv('En camino', '${p.transit.fold<int>(0, (a, t) => a + t.units)} unidades'),
          _kv('Espacio libre', '${g.goodsRoom}'),
          _h('Comprar local'),
          _wrap([for (final n in [10, 50]) _small('Comprar $n', () => act(g.buyGoods(n)))]),
          _h('Importar'),
          _wrap([for (final n in [10, 50, 100]) _small('Importar $n', () => act(g.importGoods(n)))]),
          _h('Vender'),
          _wrap([
            for (final n in [10, 50]) _small('Vender $n', () => act(g.sellGoods(n))),
            _small('Vender todo', () => act(g.sellGoods(p.goods))),
          ]),
          _p('Cada operación gasta 1 acción.'),
        ];
      });

  void _openIns() => _sheet('🛡️ Seguros (pólizas)', (act) {
        final p = g.me;
        return [
          _p('Pagas poco cada mes para estar protegido contra desastres. Es como un escudo para tu patrimonio.'),
          for (final k in premiums.keys)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: p.ins.contains(k),
              title: Text('${insNames[k]} · ${money(premiums[k]!)}/mes'),
              subtitle: Text(insDesc[k]!),
              onChanged: (_) => act(g.toggleIns(k)),
            ),
        ];
      });

  void _openBalance() => _sheet('🧾 Mi balance', (act) {
        final p = g.me;
        final a = g.assetsTotal(p);
        final d = g.debtTotal(p);
        final inc = g.projectedIncome(p);
        final exp = g.projectedExpenses(p);
        return [
          _h('💰 Activos (lo que tienes)'),
          _kv('Efectivo', money(p.cash)),
          _kv('Ahorros', money(p.savings)),
          _kv('Pólizas a plazo', money(g.depositsTotal(p))),
          _kv('Acciones y cripto', money(g.stockValue(p))),
          _kv('Propiedades', money(g.propsValue(p))),
          _kv('Auto', money(p.carValue)),
          _kv('Negocios (valor de venta)', money(g.bizValue(p))),
          _kv('Mercadería', money(g.goodsValue(p) + g.transitValue(p))),
          const Divider(),
          _kv('Total activos', money(a), bold: true),
          _h('📌 Pasivos (lo que debes)'),
          _kv('Préstamos e hipotecas', money(d)),
          const Divider(),
          _kv('Total pasivos', money(d), bold: true),
          _h('⚖️ Patrimonio'),
          _kv('Activos − Pasivos', money(a - d), bold: true, color: (a - d) >= 0 ? Colors.green[800] : Colors.red[800]),
          _h('🔄 Flujo de caja mensual (estimado)'),
          _kv('Ingresos', money(inc)),
          _kv('Gastos (vida, seguros, intereses)', money(exp)),
          _kv('Sobra al mes', money(inc - exp),
              bold: true, color: (inc - exp) >= 0 ? Colors.green[800] : Colors.red[800]),
          if (g.taxMonth) _kv('Impuesto de este trimestre (aprox.)', money(g.taxEstimate(p))),
          _p('💡 Un buen jugador hace crecer sus activos y cuida que el flujo de caja sea positivo.'),
        ];
      });

  void _openScore() => _sheet('🏆 Marcador', (act) {
        final order = List<int>.generate(g.ps.length, (i) => i)
          ..sort((x, y) => g.netWorth(g.ps[y]).compareTo(g.netWorth(g.ps[x])));
        return [
          if (g.coop) ...[
            _p('Meta del equipo: ${money(g.teamGoal)} de patrimonio entre todos.'),
            LinearProgressIndicator(value: (g.teamNet() / g.teamGoal).clamp(0.0, 1.0), minHeight: 12),
            _kv('Patrimonio del equipo', money(g.teamNet()), bold: true),
          ],
          for (final i in order)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: _pcolors[i], radius: 10),
              title: Text('${g.ps[i].name}${g.ps[i].bot ? ' 🤖' : ''}'),
              subtitle: Text('${g.ps[i].biz.length} negocio(s) · puntaje ${g.ps[i].credit}'),
              trailing: Text(money(g.netWorth(g.ps[i])), style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
        ];
      });

  void _openTeam() => _sheet('🤝 Ayudar al equipo', (act) {
        return [
          _p('Puedes regalarle dinero a un compañero que lo necesite. ¡Todos ganan o pierden juntos!'),
          _kv('Tu efectivo', money(g.me.cash)),
          for (var j = 0; j < g.ps.length; j++)
            if (j != g.cur) ...[
              _h('${g.ps[j].name}${g.ps[j].bot ? ' 🤖' : ''} · efectivo ${money(g.ps[j].cash)}'),
              _wrap([for (final n in [200, 500, 1000]) _small('Dar ${money(n)}', () => act(g.giveTo(j, n)))]),
            ],
        ];
      });

  // ---- fin de turno / mes ------------------------------------------

  Future<bool?> _askTax() => showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          final due = g.taxEstimate(g.me);
          return AlertDialog(
            title: const Text('🧾 Declaración de impuestos'),
            content: Text(
                'Termina el trimestre. Los impuestos (15% de lo que ganaste) pagan escuelas, hospitales y calles.\n\n'
                'Impuesto aproximado: ${money(due)}.\n\n'
                '• Declarar todo: pagas ${money(due)} y duermes tranquilo.\n'
                '• Declarar la mitad: pagas ${money((due / 2).round())}, pero si te auditan pagas lo que debías '
                'más una multa del triple, bajan tus créditos y puedes ir a la cárcel.\n\n'
                '⚠️ Evadir impuestos es un delito.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('🙈 Declarar la mitad')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('✅ Declarar todo')),
            ],
          );
        },
      );

  Future<void> _endTurn() async {
    if (g.over || _sending || !myTurn) return;
    if (g.taxMonth && g.me.taxChoice == 0) {
      final honest = await _askTax();
      if (honest == null) return;
      g.setTax(honest);
    }
    if (online) {
      setState(() => _sending = true);
      final r = await net!.sendMyTurn();
      if (!mounted) return;
      setState(() => _sending = false);
      if (r == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(net!.error ??
                'No se pudo enviar tu turno (otro jugador se adelantó o no hay conexión). Se recargó la partida.')));
        net!.error = null;
      }
      return;
    }
    final r1 = g.endTurn();
    final r2 = g.runBots();
    _advance(r1 || r2);
  }

  void _advance(bool resolved) {
    if (g.over) {
      Sfx.play('win');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => FinanzasEndPage(g: g)),
      );
      return;
    }
    setState(() {
      handoff = humans > 1;
      pendingReport = resolved && humans > 1;
    });
    if (resolved && humans <= 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showReport());
    }
  }

  Future<void> _showReport() async {
    final e = g.lastEvent;
    if (e == null || !mounted) return;
    final p = _mp;
    final order = List<int>.generate(g.ps.length, (i) => i)
      ..sort((x, y) => g.netWorth(g.ps[y]).compareTo(g.netWorth(g.ps[x])));
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${e.emoji} ${e.title}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.desc),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFF4CC), borderRadius: BorderRadius.circular(12)),
                child: Text('💡 ${e.lesson}'),
              ),
              const Divider(),
              Text('Tu mes, ${p.name}:', style: const TextStyle(fontWeight: FontWeight.bold)),
              for (final l in p.report) Padding(padding: const EdgeInsets.only(top: 3), child: Text(l)),
              const Divider(),
              const Text('Marcador', style: TextStyle(fontWeight: FontWeight.bold)),
              for (final i in order)
                Text('${g.ps[i].name}: ${money(g.netWorth(g.ps[i]))}'),
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('¡Entendido!')),
        ],
      ),
    );
  }

  Widget _cat(String emoji, String title, String sub, VoidCallback onTap) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 30)),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(sub,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ],
            ),
          ),
        ),
      );

  Widget _handoffView() => Container(
        color: const Color(0xFF1B5E20),
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📱', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text('Pasa el celular a ${g.me.name}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('Mes ${g.month} de ${g.length}',
                style: const TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.green[900]),
              onPressed: () {
                setState(() => handoff = false);
                if (tutoPending) {
                  tutoPending = false;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => tuto = 0);
                  });
                }
                if (pendingReport) {
                  pendingReport = false;
                  WidgetsBinding.instance.addPostFrameCallback((_) => _showReport());
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('¡Estoy listo!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );

  Widget _waitingView() {
    final order = List<int>.generate(g.ps.length, (i) => i)
      ..sort((x, y) => g.netWorth(g.ps[y]).compareTo(g.netWorth(g.ps[x])));
    return Scaffold(
      appBar: AppBar(
        title: Text('Mes ${g.month}/${g.length}', style: const TextStyle(fontSize: 17)),
        actions: [
          IconButton(
            tooltip: 'Último reporte',
            icon: const Icon(Icons.newspaper),
            onPressed: g.lastEvent == null ? null : _showReport,
          ),
          IconButton(
            tooltip: 'Glosario',
            icon: const Icon(Icons.menu_book),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const FinanzasGlossaryPage())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: Text('⏳', style: TextStyle(fontSize: 56))),
          Center(
            child: Text('Turno de ${g.me.name}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 4),
          const Center(child: Text('Espera: tu celular se actualiza solo cuando te toque.')),
          const SizedBox(height: 14),
          const Text('Marcador', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          for (final i in order)
            Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: _pcolors[i % 4], radius: 8),
                title: Text('${g.ps[i].name}${g.ps[i].bot ? ' 🤖' : ''}${i == net!.mySlot ? ' (tú)' : ''}'),
                trailing: Text(money(g.netWorth(g.ps[i])), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          const SizedBox(height: 8),
          if (net!.isHost && !g.me.bot)
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('¿Saltar el turno?'),
                    content: Text('${g.me.name} no hará acciones este mes. Úsalo solo si no responde.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Saltar')),
                    ],
                  ),
                );
                if (ok == true) await net!.skipTurn();
              },
              icon: const Icon(Icons.skip_next),
              label: const Text('Saltar su turno (anfitrión)'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (g.over) return const SizedBox();
    if (online && !myTurn) return Theme(data: _ftheme, child: _waitingView());
    final scaffold = handoff
          ? Scaffold(body: _handoffView())
          : Scaffold(
              appBar: AppBar(
                title: Text('Mes ${g.month}/${g.length} · ${g.me.name}', style: const TextStyle(fontSize: 17)),
                actions: [
                  IconButton(
                    tooltip: 'Último reporte',
                    icon: const Icon(Icons.newspaper),
                    onPressed: g.lastEvent == null ? null : _showReport,
                  ),
                  IconButton(
                    tooltip: 'Tutorial',
                    icon: const Icon(Icons.help_outline),
                    onPressed: () => setState(() => tuto = 0),
                  ),
                  IconButton(
                    tooltip: 'Glosario',
                    icon: const Icon(Icons.menu_book),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const FinanzasGlossaryPage())),
                  ),
                ],
              ),
              body: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.all(10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
                    ),
                    child: Column(children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('💵 ${money(g.me.cash)}',
                              key: _kCash,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          Text('${'⚡' * g.actions}${'▫️' * (actionsPerMonth - g.actions)}',
                              key: _kActions,
                              style: const TextStyle(fontSize: 20)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('⚖️ Patrimonio ${money(g.netWorth(g.me))}', key: _kNet),
                          Text('🪪 ${g.me.credit}', key: _kCredit),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '🧾 Gastos fijos ≈ ${money(g.projectedExpenses(g.me))}/mes · ingresos ≈ ${money(g.projectedIncome(g.me))}/mes',
                          key: _kExp,
                          style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                        ),
                      ),
                      if (g.me.jail > 0)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('⛓️ Estás en la cárcel: no puedes hacer acciones este mes.',
                              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      if (g.me.noLoanMonths > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('🚫 Sin crédito por ${g.me.noLoanMonths} meses (quiebra).',
                              style: const TextStyle(color: Colors.deepOrange)),
                        ),
                      if (g.taxMonth)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('🧾 Este mes se declaran impuestos.',
                              style: TextStyle(color: Colors.indigo)),
                        ),
                    ]),
                  ),
                  Expanded(
                    child: GridView.count(
                      key: _kGrid,
                      crossAxisCount: 3,
                      childAspectRatio: 1.05,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: [
                        _cat('💼', 'Trabajo', g.me.employed ? 'Empleado' : 'Sin empleo', _openWork),
                        _cat('🏢', 'Negocios', '${g.me.biz.length} abiertos', _openBiz),
                        _cat('🏦', 'Banco', 'Ahorro y deudas', _openBank),
                        _cat('📈', 'Bolsa', 'Acciones', () => _openStocks('📈 Bolsa de valores', ['IDX', 'ALI', 'TEC'],
                            'Comprar acciones es ser dueño de un pedacito de empresa. Los precios suben y bajan: '
                            'diversifica y piensa a largo plazo.')),
                        _cat('₿', 'Cripto', 'Muy riesgoso', () => _openStocks('₿ Criptomonedas', ['CRY'],
                            'Las criptomonedas pueden duplicarse o perder casi todo en un mes. Solo invierte lo que puedas perder.')),
                        _cat('🏠', 'Inmuebles', '${g.me.props} propiedad(es)', _openProp),
                        _cat('🛍️', 'Vida y gastos', 'Auto, ropa, arriendo', _openLife),
                        _cat('📦', 'Comercio', 'Importar y vender', _openTrade),
                        _cat('🛡️', 'Seguros', '${g.me.ins.length}/3 activos', _openIns),
                        _cat('🧾', 'Balance', 'Activos y pasivos', _openBalance),
                        _cat('🏆', 'Marcador', 'Todos los jugadores', _openScore),
                        if (g.coop) _cat('🤝', 'Equipo', 'Ayudar a otros', _openTeam),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: _kEnd,
                          onPressed: _sending ? null : _endTurn,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                                _sending
                                    ? 'Enviando…'
                                    : (online || humans > 1 ? '✅ Terminar mi turno' : '✅ Terminar el mes'),
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
    return Theme(
      data: _ftheme,
      child: Stack(children: [
        scaffold,
        if (tuto >= 0 && !handoff) Positioned.fill(child: _tutorial()),
      ]),
    );
  }
}

class _TStep {
  final GlobalKey? key;
  final String title, text;
  _TStep(this.key, this.title, this.text);
}

class _ScrimPainter extends CustomPainter {
  final Rect? hole;
  _ScrimPainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final scrim = Paint()..color = const Color(0xCC000000);
    final h = hole;
    if (h == null) {
      canvas.drawPath(full, scrim);
      return;
    }
    final r = RRect.fromRectAndRadius(h.inflate(6), const Radius.circular(14));
    canvas.drawPath(Path.combine(PathOperation.difference, full, Path()..addRRect(r)), scrim);
    canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.amberAccent);
  }

  @override
  bool shouldRepaint(covariant _ScrimPainter old) => true;
}

// ======================================================================
// Final
// ======================================================================

class _LinesPainter extends CustomPainter {
  final List<List<int>> series;
  _LinesPainter(this.series);

  @override
  void paint(Canvas canvas, Size size) {
    var lo = 1 << 30, hi = -(1 << 30);
    for (final s in series) {
      for (final v in s) {
        lo = min(lo, v);
        hi = max(hi, v);
      }
    }
    if (hi <= lo) hi = lo + 1;
    final bg = Paint()..color = const Color(0xFFE8F1E6);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)), bg);
    final zeroY = size.height - (0 - lo) / (hi - lo) * size.height;
    if (lo < 0 && hi > 0) {
      canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), Paint()..color = Colors.black26);
    }
    for (var k = 0; k < series.length; k++) {
      final s = series[k];
      if (s.length < 2) continue;
      final path = Path();
      for (var i = 0; i < s.length; i++) {
        final x = i / (s.length - 1) * (size.width - 12) + 6;
        final y = size.height - 6 - (s[i] - lo) / (hi - lo) * (size.height - 12);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = _pcolors[k % 4]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(covariant _LinesPainter old) => true;
}

class FinanzasEndPage extends StatelessWidget {
  final Finanzas g;
  const FinanzasEndPage({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    final order = List<int>.generate(g.ps.length, (i) => i)
      ..sort((x, y) => g.netWorth(g.ps[y]).compareTo(g.netWorth(g.ps[x])));
    final awards = g.awards();
    final String headline;
    if (g.coop) {
      headline = g.teamWon
          ? '🎉 ¡Ganó el equipo! Juntos llegaron a ${money(g.teamNet())}'
          : '🤝 El equipo reunió ${money(g.teamNet())} de la meta de ${money(g.teamGoal)}. ¡Casi! Intenten otra vez.';
    } else {
      headline = '🏆 ¡Ganó ${g.ps[g.winner].name} con ${money(g.netWorth(g.ps[g.winner]))}!';
    }
    return Theme(
      data: _ftheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Fin del juego')),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF00897B)]),
              ),
              child: Text(headline,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            const Text('Patrimonio final', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (final i in order)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: _pcolors[i], radius: 10),
                title: Text('${g.ps[i].name}${g.ps[i].bot ? ' 🤖' : ''}'),
                subtitle: Text('Quiebras: ${g.ps[i].bankrupt} · impuestos pagados: ${money(g.ps[i].taxPaid)}'),
                trailing: Text(money(g.netWorth(g.ps[i])), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 8),
            const Text('Cómo creció tu patrimonio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            SizedBox(
              height: 160,
              child: CustomPaint(
                painter: _LinesPainter([for (final p in g.ps) p.history]),
                size: Size.infinite,
              ),
            ),
            const SizedBox(height: 14),
            const Text('🎖️ Premios (todos ganan algo)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (final a in awards)
              Card(
                child: ListTile(
                  leading: Text(a.emoji, style: const TextStyle(fontSize: 30)),
                  title: Text('${a.title}: ${g.ps[a.player].name}'),
                  subtitle: Text(a.why),
                ),
              ),
            const SizedBox(height: 10),
            Text('📚 Eventos vividos: ${g.ps.first.lessons.length} lecciones financieras distintas.',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Jugar otra vez', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ======================================================================
// En línea: sala de espera y partida
// ======================================================================

class FinanzasOnlinePage extends StatefulWidget {
  final String code;
  const FinanzasOnlinePage({super.key, required this.code});
  @override
  State<FinanzasOnlinePage> createState() => _FinanzasOnlinePageState();
}

class _FinanzasOnlinePageState extends State<FinanzasOnlinePage> {
  late final OnlineCtl ctl = OnlineCtl(widget.code);

  @override
  void initState() {
    super.initState();
    ctl.start();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  Widget _lobby() {
    final hs = ctl.humans;
    final full = hs.length == ctl.size;
    final bots = (ctl.room?['bots'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('🌐 Sala en línea')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: Text('Código de la sala', style: TextStyle(color: Colors.black54))),
          Center(
            child: InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: widget.code));
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Código copiado')));
              },
              child: Text(widget.code,
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: 6)),
            ),
          ),
          const Center(child: Text('Compártelo (toca para copiar). Los demás eligen "Unirme" y lo escriben.')),
          const SizedBox(height: 14),
          Text('Jugadores ${hs.length}/${ctl.size}${bots > 0 ? ' + $bots robot(s)' : ''}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          for (var i = 0; i < hs.length; i++)
            Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: _pcolors[i % 4], radius: 8),
                title: Text('${hs[i]['name']}${hs[i]['uid'] == svc.uid ? ' (tú)' : ''}'),
                trailing: i == 0 ? const Text('👑 anfitrión') : null,
              ),
            ),
          const SizedBox(height: 10),
          if (ctl.isHost)
            FilledButton(
              onPressed: full
                  ? () async {
                      try {
                        await FinanzasOnline.start(widget.code);
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('No se pudo comenzar: $e')));
                        }
                      }
                    }
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(full ? '¡COMENZAR!' : 'Esperando jugadores…',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ),
            )
          else
            const Center(child: Text('⏳ Esperando que el anfitrión comience…')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _ftheme,
      child: AnimatedBuilder(
        animation: ctl,
        builder: (context, _) {
          if (ctl.room == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('🌐 Sala en línea')),
              body: Center(child: ctl.error != null ? Text(ctl.error!) : const CircularProgressIndicator()),
            );
          }
          if (ctl.mySlot < 0) {
            return Scaffold(
              appBar: AppBar(title: const Text('🌐 Sala en línea')),
              body: const Center(child: Text('No eres parte de esta sala.')),
            );
          }
          if (ctl.status == 'lobby') return _lobby();
          if (ctl.g == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('🌐 Sala en línea')),
              body: Center(child: ctl.error != null ? Text(ctl.error!) : const CircularProgressIndicator()),
            );
          }
          return FinanzasPlayPage(key: const ValueKey('play'), net: ctl);
        },
      ),
    );
  }
}

// Pantallas de "Magnate" (juego de tablero con dados, Ecuador/USD).
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../sfx.dart';
import 'engine.dart';

final ThemeData _ttheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B)),
  scaffoldBackgroundColor: const Color(0xFFEFF6F4),
);

const List<String> _tokens = ['🚗', '🎩', '🐶', '🚀', '⛵', '👑', '🐱', '🦄', '🎸', '⚽'];
const List<String> _short = [
  'Salida', 'Empleo', 'Súper', 'Cuartos', 'Evento', 'Banco', 'Tienda', 'Estudio', 'Préstamo',
  'Cárcel', 'Salud', 'Casita', 'Bolsa', 'Extra', 'Encebol.', 'Evento', 'Ropa', 'Seguros',
  'Descanso', 'Terreno', 'Importad.', 'Despido', 'Online', 'Cripto', 'Concesion.', 'Oficinas',
  'Mercado', '¡Cárcel!', 'Evento', 'Marketing', 'Cabaña', 'SRI', 'Cafetería', 'Mall',
  'Evento', 'Póliza',
];
const List<Color> _pc = [Color(0xFF1565C0), Color(0xFFC62828), Color(0xFF2E7D32), Color(0xFFEF6C00)];

Color _kindColor(String k) {
  switch (k) {
    case 'start':
      return const Color(0xFFA5D6A7);
    case 'job':
    case 'gig':
      return const Color(0xFF90CAF9);
    case 'bank':
      return const Color(0xFF80CBC4);
    case 'loan':
      return const Color(0xFFEF9A9A);
    case 'edu':
      return const Color(0xFFCE93D8);
    case 'shop':
    case 'clothes':
    case 'health':
    case 'car':
      return const Color(0xFFFFCC80);
    case 'prop':
      return const Color(0xFFD7CCC8);
    case 'biz':
      return const Color(0xFFFFF59D);
    case 'event':
      return const Color(0xFFF8BBD0);
    case 'stock':
    case 'crypto':
      return const Color(0xFFC5E1A5);
    case 'mall':
      return const Color(0xFFB39DDB);
    case 'crisis':
      return const Color(0xFFEF5350);
    case 'tax':
      return const Color(0xFFCFD8DC);
    case 'jail':
    case 'gojail':
      return const Color(0xFF9E9E9E);
    case 'ins':
      return const Color(0xFF80DEEA);
    case 'import':
    case 'market':
      return const Color(0xFFBCAAA4);
    default:
      return const Color(0xFFDCEDC8);
  }
}

// ======================================================================
// Menú
// ======================================================================

class _Setup {
  String name;
  bool bot;
  String style;
  String token;
  _Setup(this.name, this.bot, this.style, this.token);
}

class TableroMenuPage extends StatefulWidget {
  const TableroMenuPage({super.key});
  @override
  State<TableroMenuPage> createState() => _TableroMenuPageState();
}

class _TableroMenuPageState extends State<TableroMenuPage> {
  int rounds = 40;
  final List<_Setup> ps = [
    _Setup('Jugador 1', false, 'equilibrado', _tokens[0]),
    _Setup('Ana', true, 'ahorrador', _tokens[1]),
    _Setup('Beto', true, 'arriesgado', _tokens[2]),
  ];
  static const _styles = {'ahorrador': 'Ahorrador', 'equilibrado': 'Equilibrado', 'arriesgado': 'Arriesgado'};

  Future<void> _pickToken(int i) async {
    final t = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Elige tu ficha'),
        content: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final t in _tokens)
              Builder(builder: (_) {
                final taken = ps.any((q) => q != ps[i] && q.token == t);
                return Opacity(
                  opacity: taken ? 0.25 : 1,
                  child: InkWell(
                    onTap: taken ? null : () => Navigator.pop(ctx, t),
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: t == ps[i].token ? Colors.teal : Colors.black26, width: 3),
                      ),
                      child: Text(t, style: const TextStyle(fontSize: 30)),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
    if (t != null) setState(() => ps[i].token = t);
  }

  void _start() {
    if (ps.every((p) => p.bot)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Necesitas al menos un jugador humano.')));
      return;
    }
    // Los humanos primero, luego los robots.
    final order = [...ps.where((p) => !p.bot), ...ps.where((p) => p.bot)];
    final players = <TPlayer>[];
    for (var i = 0; i < order.length; i++) {
      var n = order[i].name.trim();
      if (n.isEmpty) n = order[i].bot ? 'Robot ${i + 1}' : 'Jugador ${i + 1}';
      players.add(TPlayer(n, bot: order[i].bot, style: order[i].style)..token = order[i].token);
    }
    final seed = DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
    final g = TGame(players, rounds: rounds, seed: seed);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TableroPlayPage(g: g)));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _ttheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Magnate: el tablero de las finanzas')),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(colors: [Color(0xFF00695C), Color(0xFF1565C0)]),
              ),
              child: const Text(
                '🎲 Empiezas de cero y eliges tu rol: 💼 Empleado (sueldo, pero esperas un mes para cobrar) o '
                '🚀 Emprendedor (vive de sus negocios), con crédito inicial opcional. Todo en dólares, con el sueldo básico de Ecuador. Tira los dados y avanza por el tablero: '
                'ahorra en el 🏦 banco, pide un 💳 préstamo, compra 🏠 propiedades y 🏪 negocios, '
                'invierte en la 📈 bolsa y cobra rentas cuando otros caen en tus casillas.\n\n'
                'Cada vuelta por la 🏁 salida es un mes: cobras y pagas gastos. '
                'Gana quien logre la libertad financiera o tenga más patrimonio al final.',
                style: TextStyle(color: Colors.white, height: 1.35),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TableroHelpPage())),
              icon: const Icon(Icons.help_outline),
              label: const Text('❓ Cómo jugar y qué hay en cada casilla'),
            ),
            const SizedBox(height: 10),
            const Text('Duración', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 25, label: Text('Corta')),
                ButtonSegment(value: 40, label: Text('Media')),
                ButtonSegment(value: 60, label: Text('Larga')),
              ],
              selected: {rounds},
              onSelectionChanged: (s) => setState(() => rounds = s.first),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('$rounds turnos por jugador (≈ ${(rounds * 7 / 36).round()} vueltas al tablero).',
                  style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
            ),
            const SizedBox(height: 8),
            const Text('Jugadores (hasta 4) · toca la ficha o el nombre para cambiarlos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (var i = 0; i < ps.length; i++)
              Card(
                key: ValueKey(ps[i]),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => _pickToken(i),
                            borderRadius: BorderRadius.circular(30),
                            child: Container(
                              width: 54,
                              height: 54,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _pc[i].withOpacity(0.18),
                                border: Border.all(color: _pc[i], width: 3),
                              ),
                              child: Text(ps[i].token, style: const TextStyle(fontSize: 28)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              initialValue: ps[i].name,
                              maxLength: 14,
                              decoration: InputDecoration(
                                counterText: '',
                                isDense: true,
                                labelText: ps[i].bot ? 'Nombre del robot' : 'Escribe tu nombre',
                                suffixIcon: const Icon(Icons.edit, size: 18),
                                border: const OutlineInputBorder(),
                              ),
                              onChanged: (v) => ps[i].name = v,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: ps.length > 1 ? () => setState(() => ps.removeAt(i)) : null,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => _pickToken(i),
                            child: const Text('Elegir ficha'),
                          ),
                          const Spacer(),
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
                          Switch(value: ps[i].bot, onChanged: (v) => setState(() => ps[i].bot = v)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (ps.length < 4)
              TextButton.icon(
                onPressed: () => setState(() => ps.add(_Setup('Jugador ${ps.length + 1}', false, 'equilibrado',
                    _tokens.firstWhere((t) => !ps.any((q) => q.token == t))))),
                icon: const Icon(Icons.add),
                label: const Text('Añadir jugador'),
              ),
            const Text('El interruptor cambia entre humano y robot. Los humanos se pasan el celular en su turno.',
                style: TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _start,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('¡A JUGAR!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TableroHelpPage extends StatelessWidget {
  const TableroHelpPage({super.key});

  static const List<String> _rules = [
    '🎯 Objetivo|Lograr la LIBERTAD FINANCIERA: que tus ingresos pasivos (rentas, negocios, intereses) paguen con holgura (25% más) todos tus gastos e intereses, con un patrimonio de al menos \$3.000. '
        'Si nadie lo logra, gana quien tenga más patrimonio (todo lo que tienes menos lo que debes) al terminar los turnos.',
    '🎭 Tu rol|Al empezar eliges: 💼 EMPLEADO (tienes sueldo fijo pero empiezas sin dinero y debes esperar un mes para cobrar); '
        'o 🚀 EMPRENDEDOR (sin sueldo, vive de sus negocios). Empiezas con \$0, pero puedes tomar un crédito inicial: el empleado hasta \$1.500 (16% anual), el emprendedor un microcrédito de hasta \$5.000 (10% anual). Todo en dólares (USD), con el Sueldo Básico de Ecuador (\$470). Cada casilla da algo distinto según tu rol.',
    '🎲 Tu turno|Tira los dos dados y tu ficha avanza la suma. Luego, la tarjeta de la casilla se da la vuelta y haces lo que diga la casilla: comprar, pagar, ahorrar, pedir un préstamo…',
    '🏁 La salida es el fin de mes|Cada vez que pasas por la salida cobras sueldo, rentas y ganancias, y pagas alimentación, arriendo, transporte, '
        'seguros e intereses. Si no te alcanza, el juego usa tus ahorros… o te endeudas al 10% mensual. ¡Por eso conviene ahorrar!',
    '💼 Empieza desde cero|Empiezas con \$0. Cae en 💼 Empleo para tener sueldo (si eres emprendedor), en 🛠️ Trabajo extra para ganar dinero rápido, '
        'o en 💳 Préstamo si quieres empezar un negocio.',
    '🏠 Propiedades y 🏪 negocios|Si caes en una casilla sin dueño puedes comprarla (al contado o con crédito). '
        'Si otro jugador cae en tu casilla, te paga. Además te dan ingresos cada mes.',
    '🏠 Renta, casas y hoteles (como en el Monopoly)|Si caes en una propiedad o negocio ajeno, le PAGAS RENTA al dueño. '
        'Si un jugador junta todo un grupo de color (monopolio), la renta se duplica y puede construir casas (hasta 4) y luego un hotel: '
        'la renta llega a ser 15 veces mayor. Construye parejo en todo el grupo. Si no puedes pagar, vendes, hipotecas… o quiebras y tus bienes pasan al dueño al que le debes.',
    '⛓️ Cárcel (cada rol tiene su reverso)|Se llega por "Ve a la cárcel", tres dobles seguidos o evadir impuestos. La tarjeta se voltea y muestra el motivo. '
        'EMPLEADO: juicio de alimentos o conducir en estado etílico; pierde 2 turnos (2 meses sin sueldo), multa de \$250 y abogado de \$120. '
        'EMPRENDEDOR: clausura por evasión al SRI o demanda por no afiliar al IESS; pierde 2 turnos y sus negocios no producen; paga la multa del SRI (20% de su patrimonio) o una fianza de \$600 para salir ya.',
    '🛍️ Centro comercial y estatus|Smartphone \$800, auto usado \$6.000, auto nuevo \$18.000, departamento \$45.000 y casa \$85.000 (IVA incluido). Dan puntos de ESTATUS, necesarios para los negocios VIP (📣 Agencia de Marketing: 1; ☕ Franquicia: 2), pero suben tus gastos. Tu primera casa o departamento elimina el arriendo; el segundo se renta. Se puede comprar con crédito (20% de entrada).',
    '🧑‍💼 Empleados y publicidad|En tus negocios puedes contratar empleados (+\$300 al mes, pero cuestan \$230: sueldo, décimos e IESS) y pagar campañas: redes sociales/TikTok (\$200, duplica lo que cobras cuando alguien cae) o radio/TV nacional (\$900, lo triplica y suma \$60 al mes).',
    '🏛️ Ahorro e inversión|El banco paga ≈7% anual y la póliza de la 🏛️ Cooperativa ≈9%. En 📈 Bolsa y ₿ Cripto, al caer se tira el dado de mercado: de 4 a 6 el precio sube 50%, de 1 a 3 baja 40%.',
    '🎲 Dobles|Si sacas el mismo número en los dos dados, tiras otra vez al terminar. Tres dobles seguidos mandan a la cárcel.',
    '🏦 Hipotecas|Una propiedad sin construcciones se puede hipotecar: recibes dinero al instante, pero no cobra renta hasta que la recuperes.',
    '🏖️ Fondo común|Los impuestos y multas se juntan en el fondo común. Quien cae en 🏖️ Descanso lo cobra.',
    '🧾 SRI e IESS|Los empleados aportan 9,45% de su sueldo al IESS. En 🧾 SRI declaras tus ingresos (impuesto a la renta; el IVA del 15% va incluido en tus compras). Un Contador Tributario (\$300) reduce el pago a la mitad. Evadir puede costarte una auditoría: multa del triple y detención.',
    '🛡️ Seguros|Salud, negocio y legal. Cuestan poco al mes y te salvan de emergencias carísimas.',
    '🎴 Eventos|Crisis de la bolsa, pandemia, inflación, ciberataques, bonos… Cada uno trae una lección del mundo real.',
    '🏚️ Quiebra|Si tus deudas son demasiado grandes, quiebras: pierdes todo y no te prestan por un tiempo.',
    '🏆 Final|Todos reciben un premio y las lecciones que vivieron, gane quien gane.',
  ];

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final legend = <TSq>[];
    for (final s in tSquares) {
      final key = s.kind == 'prop' || s.kind == 'biz' ? s.name : s.kind;
      if (seen.add(key)) legend.add(s);
    }
    return Theme(
      data: _ttheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('❓ Cómo jugar')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final t in _rules)
              Card(
                child: ListTile(
                  title: Text(t.split('|').first, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(t.split('|').last),
                ),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Text('Casillas del tablero', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            ),
            for (final s in legend)
              Card(
                color: _kindColor(s.kind),
                child: ListTile(
                  leading: Text(s.emoji, style: const TextStyle(fontSize: 28)),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text((s.ownable
                          ? '${s.desc}\nPrecio ${tMoney(s.cost)} · ingreso ≈${tMoney(s.income)}/mes'
                          : s.desc) +
                      (tRoleNotes[s.kind] != null
                          ? '\n💼 ${tRoleNotes[s.kind]![0]}\n🚀 ${tRoleNotes[s.kind]![1]}'
                          : '')),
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

class TableroPlayPage extends StatefulWidget {
  final TGame g;
  const TableroPlayPage({super.key, required this.g});
  @override
  State<TableroPlayPage> createState() => _TableroPlayPageState();
}

class _TableroPlayPageState extends State<TableroPlayPage> {
  bool _wasDanger = false;
  TGame get g => widget.g;
  late List<int> vis;
  bool busy = false;
  bool handoff = false;
  int dieA = 0, dieB = 0;
  final _rnd = Random();
  int get humans => g.ps.where((p) => !p.bot).length;

  @override
  void initState() {
    super.initState();
    vis = [for (final p in g.ps) p.pos];
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      g.runBots();
      _syncVis();
      if (mounted) setState(() => handoff = humans > 1);
      var off = false;
      try {
        final sp = await SharedPreferences.getInstance();
        off = sp.getBool('tab_intro_off') ?? false;
      } catch (_) {}
      if (!mounted || off) return;
      await _intro();
    });
  }

  void _syncVis() {
    for (var i = 0; i < g.ps.length; i++) {
      vis[i] = g.ps[i].pos;
    }
  }

  Future<void> _intro() async {
    var never = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('👋 ¡Bienvenido!'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Empiezas sin dinero (o con una deuda) y un rol que te da ventajas distintas.\n\n'
                    '1️⃣ Primero elige tu rol (💼 Empleado o 🚀 Emprendedor) con las tarjetas. Luego, en tu turno, toca 🎲 para tirar los dados.\n'
                    '2️⃣ Tu ficha avanza sola la suma de los dos dados. Al caer en una casilla sale su tarjeta: se da la vuelta y te muestra tus opciones.\n'
                    '3️⃣ Aprovecha tu rol: el empleado cobra en la salida; el emprendedor puede abrir un negocio con descuento.\n'
                    '4️⃣ Cada vez que pasas por 🏁 es fin de mes: cobras y pagas gastos.\n'
                    '5️⃣ Ahorra, invierte, compra propiedades y negocios para que ganen dinero por ti.\n\n'
                    'Toca cualquier casilla del tablero para ver qué es. El botón ❓ explica todo.'),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: never,
                  onChanged: (v) => set(() => never = v ?? false),
                  title: const Text('No mostrar más'),
                ),
              ],
            ),
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('¡Vamos!'))],
        ),
      ),
    );
    if (never) {
      try {
        final sp = await SharedPreferences.getInstance();
        await sp.setBool('tab_intro_off', true);
      } catch (_) {}
    }
  }

  Widget _roleCard(BuildContext c, String role) {
    final emp = role == 'emp';
    final color = emp ? const Color(0xFFBBDEFB) : const Color(0xFFFFE0B2);
    final lines = emp
        ? const [
            '💼 Ingreso fijo: Sueldo Básico \$470 al mes, menos 9,45% de IESS.',
            '⏳ Empiezas con \$0: cobras al pasar por la salida (en un mes).',
            '💳 Crédito de consumo opcional: hasta \$1.500 al 16% anual.',
            '🏠 Entrada de solo 10% para propiedades.',
            '🩺 Seguro de salud barato y estabilidad.',
          ]
        : const [
            '🚀 Sin sueldo fijo: vives de tus negocios.',
            '💳 Microcrédito productivo opcional: hasta \$5.000 al 10% anual.',
            '🏪 Puedes abrir negocios desde el turno 1.',
            '🏷️ 15% de descuento al comprar negocios.',
            '⚠️ Más riesgo: si el negocio falla, la deuda sigue.',
          ];
    final amounts = emp ? const [0, 500, 1000, 1500] : const [0, 1000, 2500, 5000];
    return SizedBox(
      height: 440,
      child: _FlipCard(
        flip: true,
        auto: false,
        front: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black54, width: 3),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emp ? '💼' : '🚀', style: const TextStyle(fontSize: 64)),
              const SizedBox(height: 8),
              Text(emp ? 'EMPLEADO' : 'EMPRENDEDOR',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(emp ? 'Bajo riesgo\nflujo fijo' : 'Alto riesgo\nescalabilidad',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 14),
              const Text('Toca para\ngirar la tarjeta',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
        back: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black54, width: 3),
          ),
          child: Column(
            children: [
              Text(emp ? '💼 Empleado' : '🚀 Emprendedor',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final l in lines)
                        Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(l, style: const TextStyle(fontSize: 12))),
                    ],
                  ),
                ),
              ),
              const Text('Elige y empieza:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              for (final a in amounts)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(c, '$role:$a'),
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)),
                      child: Text(a == 0 ? 'Sin crédito' : 'Con crédito \$$a',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rollRole() async {
    if (busy || g.phase != 'setup' || g.me.bot) return;
    final p = g.me;
    final role = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
         child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${p.token} ${p.name}: elige tu rol',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text('Toca una tarjeta para girarla, ver qué incluye y elegir si tomas un crédito inicial.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _roleCard(c, 'emp')),
                  const SizedBox(width: 10),
                  Expanded(child: _roleCard(c, 'ent')),
                ],
              ),
            ],
          ),
         ),
        ),
      ),
    );
    if (role == null || !mounted) return;
    setState(() {
      final parts = role.split(':');
      g.chooseRole(parts[0], int.parse(parts[1]));
      dieA = 0;
      dieB = 0;
    });
    Sfx.play('coin');
    g.runBots();
    _syncVis();
    setState(() {
      handoff = humans > 1 && !g.me.bot;
    });
  }

  Future<void> _roll() async {
    if (busy || g.phase != 'roll' || g.me.bot) return;
    setState(() => busy = true);
    Sfx.play('dice');
    for (var i = 0; i < 6; i++) {
      setState(() {
        dieA = _rnd.nextInt(6) + 1;
        dieB = _rnd.nextInt(6) + 1;
      });
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    if (!mounted) return;
    g.roll();
    setState(() {
      dieA = g.d1;
      dieB = g.d2;
      busy = false;
    });
    if (g.phase == 'move' && !g.me.bot) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (mounted) await _move('sum');
    }
  }

  Future<void> _move(String opt) async {
    if (busy || g.phase != 'move' || g.me.bot) return;
    setState(() => busy = true);
    final idx = g.cur;
    final p = g.me;
    final from = p.pos;
    final lapsBefore = p.laps;
    final steps = g.stepsFor(opt);
    g.move(opt);
    for (var k = 1; k <= steps; k++) {
      if (!mounted) return;
      setState(() => vis[idx] = (from + k) % tBoard);
      await Future<void>.delayed(const Duration(milliseconds: 110));
    }
    if (!mounted) return;
    setState(() {
      vis[idx] = p.pos;
      busy = false;
    });
    if (p.laps > lapsBefore) await _showMonth(p);
    await _decide();
  }

  Future<void> _showMonth(TPlayer p) async {
    if (!mounted) return;
    Sfx.play('coin');
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('🏁 Fin de mes · vuelta ${p.laps}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in p.report) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(l)),
              const Divider(),
              Text('Ingresos pasivos: ${tMoney(p.passive)} · Gastos: ${tMoney(p.expenses)}'),
              const Text('🏝️ Libertad financiera = ingresos pasivos ≥ gastos + intereses + 25% (mínimo \$800), patrimonio de al menos \$3.000 y sin deudas de emergencia.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido'))],
      ),
    );
  }

  Future<void> _decide() async {
    var guard = 0;
    var firstCard = true;
    while (mounted && g.pending != null && !g.over && !g.me.bot && guard++ < 40) {
      final pd = g.pending!;
      final flip = firstCard;
      firstCard = false;
      final sq = tSquares[g.me.pos];
      final id = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (c) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(14),
          child: _FlipCard(
            flip: flip,
            front: Container(
              height: 280,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _kindColor(sq.kind),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _pc[g.cur % 4], width: 5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(sq.emoji, style: const TextStyle(fontSize: 84)),
                  const SizedBox(height: 8),
                  Text(sq.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.black87)),
                  const SizedBox(height: 6),
                  Text('${g.me.token} ${g.me.name} cayó aquí',
                      style: const TextStyle(fontSize: 14, color: Colors.black54)),
                ],
              ),
            ),
            back: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
              padding: const EdgeInsets.all(18),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pd.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Text(pd.text),
                    if (pd.lesson != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration:
                            BoxDecoration(color: const Color(0xFFFFF4CC), borderRadius: BorderRadius.circular(12)),
                        child: Text('💡 ${pd.lesson}'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text('💵 Efectivo: ${tMoney(g.me.cash)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    for (final o in pd.opts)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: SizedBox(
                          width: double.infinity,
                          child: o.id == 'end'
                              ? OutlinedButton(onPressed: () => Navigator.pop(c, 'end'), child: Text(o.label))
                              : FilledButton(
                                  onPressed: o.enabled ? () => Navigator.pop(c, o.id) : null,
                                  child: Text(o.label, textAlign: TextAlign.center),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      if (id == null || !mounted) break;
      if (id != 'end') Sfx.play('coin');
      setState(() => g.choose(id));
      if (g.pending == null && mounted) {
        // si la acción terminó la decisión, se muestran los mensajes en el panel central
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _endTurn() async {
    if (busy || g.phase != 'decide' || g.pending != null) return;
    g.endTurn();
    g.runBots();
    _syncVis();
    if (g.over) {
      Sfx.play('win');
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TableroEndPage(g: g)));
      return;
    }
    setState(() => handoff = humans > 1);
  }

  void _info(int i) {
    final s = tSquares[i];
    final o = g.owner[i];
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${s.emoji} ${s.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.desc),
            if (tRoleNotes[s.kind] != null) ...[
              const SizedBox(height: 8),
              Text('💼 Empleado: ${tRoleNotes[s.kind]![0]}', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 3),
              Text('🚀 Emprendedor: ${tRoleNotes[s.kind]![1]}', style: const TextStyle(fontSize: 13)),
            ],
            if (s.ownable) ...[
              const SizedBox(height: 8),
              Text('Precio: ${tMoney(s.cost)}\nIngreso mensual: ≈${tMoney(s.income)}\n'
                  'Renta si otro cae aquí: ${tMoney(s.landing)}'
                  '${o != null ? ' (ahora: ${tMoney(g.rentOf(i))})' : ''}\n'
                  'Con todo el grupo (monopolio): ${tMoney(s.landing * 2)}\n'
                  '1 casa: ${tMoney((s.landing * tRentMult[1]).round())} · 2: ${tMoney((s.landing * tRentMult[2]).round())} · '
                  '3: ${tMoney((s.landing * tRentMult[3]).round())} · 4: ${tMoney((s.landing * tRentMult[4]).round())}\n'
                  '🏨 Hotel: ${tMoney((s.landing * tRentMult[5]).round())}\n'
                  'Cada construcción cuesta ${tMoney((s.cost * 0.25).round())}.\n'
                  'Grupo: ${tGroupNames[tGroupOf(i)]} ${tGroups[tGroupOf(i)].map((x) => tSquares[x].emoji).join(' ')}'),
              const SizedBox(height: 6),
              Text(o == null ? '🆓 Sin dueño' : '👤 Dueño: ${g.ps[o].name}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar'))],
      ),
    );
  }

  void _balance() {
    final p = g.me;
    Widget row(String a, String b, {bool bold = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(a, style: TextStyle(fontWeight: bold ? FontWeight.bold : null))),
              Text(b, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, color: color)),
            ],
          ),
        );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (c, sc) => ListView(
          controller: sc,
          padding: const EdgeInsets.all(16),
          children: [
            Text('🧾 Balance de ${p.name}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('ACTIVOS (lo que tienes)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
            row('💵 Efectivo', tMoney(p.cash), color: p.cash <= 0 ? Colors.red[800] : null, bold: p.cash <= 0),
            row('🏦 Ahorros', tMoney(p.savings)),
            if (p.poliza > 0) row('🏛️ Póliza', tMoney(p.poliza)),
            for (final s in p.props) row('${tSquares[s].emoji} ${tSquares[s].name}', tMoney(g.propValue(s))),
            for (final s in p.biz.keys)
              row('${tSquares[s].emoji} ${tSquares[s].name} (${p.biz[s]} empl.)', tMoney(g.bizValue(p, s))),
            if (p.stock > 0) row('📈 Acciones', tMoney((p.stock * g.stockPx).round())),
            if (p.crypto > 0) row('₿ Criptos', tMoney((p.crypto * g.cryptoPx).round())),
            if (p.goods > 0) row('📦 Mercadería', tMoney(p.goods)),
            if (p.car) row('🚗 Auto', tMoney(p.carValue)),
            const SizedBox(height: 8),
            const Text('PASIVOS (lo que debes)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
            if (p.loans.isEmpty) const Text('Sin deudas 🎉'),
            for (final l in p.loans)
              row('💳 ${l.kind} (${(l.rate * 100).toStringAsFixed(1)}% mensual)', tMoney(l.principal), color: Colors.red[800]),
            const Divider(),
            row('⚖️ PATRIMONIO', tMoney(g.netWorth(p)), bold: true, color: g.netWorth(p) < 0 ? Colors.red[800] : null),
            const SizedBox(height: 10),
            Text('Ingresos pasivos ≈ ${tMoney(g.passiveNow(p))} / mes\nGastos ≈ ${tMoney(g.expenseNow(p))} / mes',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(g.freedomOk(p)
                ? '🏝️ ¡Ya cubres tus gastos con ingresos pasivos!'
                : 'Meta: que tus ingresos pasivos superen tus gastos.'),
            const SizedBox(height: 6),
            Text('🪪 Crédito: ${p.credit} · 💼 ${p.employed ? 'Con empleo' : 'Sin empleo'} · 🎓 Nivel ${p.edu} · 😊 Felicidad ${p.joy}'),
          ],
        ),
      ),
    );
  }

  Widget _cell(int i, double c) {
    final s = tSquares[i];
    final o = g.owner[i];
    final here = [for (var k = 0; k < g.ps.length; k++) if (vis[k] == i) k];
    final corner = i == 0 || i == 9 || i == 18 || i == 27;
    final hl = g.phase == 'move' && !g.me.bot && !busy && _moveOpts().any((o) => g.destFor(o) == i);
    return GestureDetector(
      onTap: () => _info(i),
      child: Container(
        margin: const EdgeInsets.all(0.6),
        decoration: BoxDecoration(
          color: _kindColor(s.kind),
          borderRadius: BorderRadius.circular(corner ? 8 : 4),
          border: Border.all(
              color: hl ? Colors.amber[800]! : (here.contains(g.cur) ? _pc[g.cur % 4] : (o == null ? Colors.black26 : _pc[o % 4])),
              width: hl ? 3 : (here.contains(g.cur) ? 3.2 : (o == null ? 0.6 : 2.4))),
        ),
        child: Stack(
          children: [
            Align(
                alignment: const Alignment(0, -0.45),
                child: Text(s.emoji, style: TextStyle(fontSize: c * 0.40))),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Text(_short[i],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(fontSize: c * 0.19, fontWeight: FontWeight.w800, color: Colors.black87, height: 1.0)),
            ),
            if (s.ownable)
              Positioned(
                top: 0,
                left: 1,
                child: Text('${(s.cost / 1000).toStringAsFixed(s.cost % 1000 == 0 ? 0 : 1)}k',
                    style: TextStyle(fontSize: c * 0.22, fontWeight: FontWeight.bold, color: Colors.black54)),
              ),
            if (s.ownable && o != null && ((g.level[i] ?? 0) > 0 || g.mortgaged.contains(i)))
              Positioned(
                top: 0,
                right: 1,
                child: Text(
                  g.mortgaged.contains(i) ? '⛔' : ((g.level[i] ?? 0) >= 5 ? '🏨' : '🏠${g.level[i]}'),
                  style: TextStyle(fontSize: c * 0.25, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<String> _moveOpts() => const ['sum'];

  static const _faces = ['', '⚀', '⚁', '⚂', '⚃', '⚄', '⚅'];

  Widget _center(double c) {
    final p = g.me;
    final canRoll = g.phase == 'roll' && !p.bot && !busy;
    final canEnd = g.phase == 'decide' && g.pending == null && !busy;
    final lines = g.turnLog.length > 4 ? g.turnLog.sublist(g.turnLog.length - 4) : g.turnLog;
    return Container(
      margin: EdgeInsets.all(c * 0.15),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${p.token} ${p.name}${p.role == 'emp' ? ' 💼' : (p.role == 'ent' ? ' 🚀' : '')}${p.jail > 0 ? ' ⛓️' : ''}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _pc[g.cur % 4])),
          Text(g.phase == 'setup' ? 'Elige tu rol' : 'Turno ${min(g.round, g.rounds)}/${g.rounds}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          if (dieA > 0)
            Text(dieB > 0 ? '${_faces[dieA]} ${_faces[dieB]}' : _faces[dieA], style: const TextStyle(fontSize: 42, height: 1.1)),
          Expanded(
            child: SingleChildScrollView(
              reverse: true,
              child: Column(
                children: [
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(l, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),
          ),
          if (g.phase == 'setup' && !p.bot && !busy) ...[
            const Text('Elige tu rol:\n💼 Empleado  o  🚀 Emprendedor',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            FilledButton.icon(
              onPressed: _rollRole,
              icon: const Text('🃏', style: TextStyle(fontSize: 20)),
              label: const Text('Elegir mi rol', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
          if (canRoll && p.jail > 0)
            Text('⛓️ En la cárcel: paga ${tMoney(tJailFee)} o intenta sacar dobles (${p.jail} intentos)',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          if (canRoll && p.jail > 0)
            OutlinedButton(
              onPressed: p.cash >= tJailFee
                  ? () {
                      g.payJail();
                      setState(() {});
                    }
                  : null,
              child: Text('💵 Pagar fianza ${tMoney(tJailFee)}'),
            ),
          if (canRoll)
            FilledButton.icon(
              onPressed: _roll,
              icon: const Text('🎲', style: TextStyle(fontSize: 20)),
              label: Text(p.jail > 0 ? 'Intentar dobles' : 'Tirar dados', style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          if (canEnd)
            FilledButton(onPressed: _endTurn, child: const Text('✅ Terminar turno', style: TextStyle(fontWeight: FontWeight.w900))),
          if (g.phase == 'decide' && g.pending != null && !busy)
            FilledButton(onPressed: _decide, child: const Text('Decidir')),
        ],
      ),
    );
  }

  Widget _handoffView() => Container(
        color: const Color(0xFF004D40),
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
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.teal[900]),
              onPressed: () => setState(() => handoff = false),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('¡Estoy listo!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (g.over) return const SizedBox();
    if (handoff) return Theme(data: _ttheme, child: Scaffold(body: _handoffView()));
    final p = g.me;
    Widget chip(String t, {bool red = false}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: red ? const Color(0xFFD50000) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: red ? Border.all(color: const Color(0xFF7F0000), width: 1.5) : null,
          ),
          child: Text(t,
              style: TextStyle(
                  fontSize: red ? 13.5 : 12.5,
                  fontWeight: red ? FontWeight.w900 : FontWeight.w600,
                  color: red ? Colors.white : null)),
        );
    final nw = g.netWorth(p);
    final short = p.laps == 0 ? 0 : g.monthShortfall(p);
    final danger = p.cash <= 0 || p.debt > 0 || nw < 0 || short > 0;
    if (danger && !_wasDanger) HapticFeedback.heavyImpact();
    _wasDanger = danger;
    final feed = g.feed.length > 8 ? g.feed.sublist(g.feed.length - 8) : g.feed;
    return Theme(
      data: _ttheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Magnate', style: TextStyle(fontSize: 17)),
          actions: [
            IconButton(tooltip: 'Mi balance', icon: const Icon(Icons.receipt_long), onPressed: _balance),
            IconButton(
              tooltip: 'Cómo jugar',
              icon: const Icon(Icons.help_outline),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TableroHelpPage())),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(8),
          children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              chip('💵 ${tMoney(p.cash)}${p.cash <= 0 ? ' ¡SIN EFECTIVO!' : ''}', red: p.cash <= 0),
              chip('🏦 ${tMoney(p.savings)}'),
              chip('💳 Debes ${tMoney(p.debt)}', red: p.debt > 0),
              chip('⚖️ ${tMoney(nw)}${nw < 0 ? ' · EN NÚMEROS ROJOS' : ''}', red: nw < 0),
              chip(p.role == 'emp' ? '💼 Empleado' : (p.role == 'ent' ? '🚀 Emprendedor' : '🎲 Sin rol')),
              chip(p.employed ? '✅ Con sueldo' : '⛔ Sin sueldo'),
              chip('⭐ Estatus ${p.status}'),
              chip('🪪 ${p.credit}'),
              chip('🏖️ Fondo común ${tMoney(g.pot)}'),
            ]),
            if (danger) _DangerBanner(p: p, g: g, short: short, nw: nw),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final c = w / 11.4; // casilla
              final m = c * 0.7; // margen para las fichas, fuera del tablero
              final tk = c * 0.74; // tamaño de la ficha
              final tokens = <Widget>[];
              for (var i = 0; i < tBoard; i++) {
                final here = [for (var k = 0; k < g.ps.length; k++) if (vis[k] == i) k];
                if (here.isEmpty) continue;
                final r = _row(i), cl = _col(i);
                final dx = cl == 0 ? -1.0 : (cl == 9 ? 1.0 : 0.0);
                final dy = r == 0 ? -1.0 : (r == 9 ? 1.0 : 0.0);
                final vertical = dx != 0 && dy == 0; // borde izquierdo/derecho: se reparten hacia abajo
                final cx = m + (cl + 0.5) * c + dx * (c * 0.5 + m * 0.5);
                final cy = m + (r + 0.5) * c + dy * (c * 0.5 + m * 0.5);
                for (var n = 0; n < here.length; n++) {
                  final off = (n - (here.length - 1) / 2) * tk * 0.85;
                  final x = cx + (vertical ? 0 : off);
                  final y = cy + (vertical ? off : 0);
                  final k = here[n];
                  tokens.add(Positioned(
                    left: x - tk / 2,
                    top: y - tk / 2,
                    width: tk,
                    height: tk,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: _pc[k % 4], width: k == g.cur ? 3.5 : 2.2),
                        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3)],
                      ),
                      child: Text(g.ps[k].token, style: TextStyle(fontSize: tk * 0.58)),
                    ),
                  ));
                }
              }
              return SizedBox(
                width: w,
                height: c * 10 + m * 2,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(left: m + c, top: m + c, width: c * 8, height: c * 8, child: _center(c)),
                    for (var i = 0; i < tBoard; i++)
                      Positioned(
                        left: m + _col(i) * c,
                        top: m + _row(i) * c,
                        width: c,
                        height: c,
                        child: _cell(i, c),
                      ),
                    ...tokens,
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < g.ps.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _pc[i % 4], width: i == g.cur ? 3 : 1),
                  ),
                  child: Text('${g.ps[i].token} ${g.ps[i].name}${g.ps[i].bot ? ' 🤖' : ''}: ${tMoney(g.netWorth(g.ps[i]))}',
                      style: TextStyle(
                          fontSize: 12.5,
                          color: g.netWorth(g.ps[i]) < 0 ? Colors.red[800] : null,
                          fontWeight: g.netWorth(g.ps[i]) < 0 ? FontWeight.w900 : null)),
                ),
            ]),
            const SizedBox(height: 8),
            const Text('Últimas jugadas', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final l in feed.reversed)
              Padding(padding: const EdgeInsets.only(top: 3), child: Text(l, style: const TextStyle(fontSize: 12.5))),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  static int _row(int i) {
    if (i <= 9) return 9;
    if (i <= 17) return 18 - i;
    if (i <= 27) return 0;
    return i - 27;
  }

  static int _col(int i) {
    if (i <= 9) return 9 - i;
    if (i <= 17) return 0;
    if (i <= 27) return i - 18;
    return 9;
  }
}

// ======================================================================
// Final
// ======================================================================

class TableroEndPage extends StatelessWidget {
  final TGame g;
  const TableroEndPage({super.key, required this.g});

  String _whyWon() {
    final o = g.standings();
    final w = g.ps[o.first];
    final need = g.freedomNeed(w);
    if (g.freedom != null) {
      final f = g.ps[g.freedom!];
      final n = g.freedomNeed(f);
      return '🏝️ ${f.name} ganó por LIBERTAD FINANCIERA.\n\n'
          'Eso significa que sus ingresos pasivos (dinero que entra sin trabajar: rentas de propiedades, ganancias de negocios e intereses del ahorro) '
          'fueron de ${tMoney(f.passive)} al mes, y sus gastos con intereses de ${tMoney(f.expenses)}. '
          'Para lograrlo hacen falta ingresos pasivos de al menos ${tMoney(n)} (gastos + intereses + 25% de holgura, mínimo \$800), un patrimonio de al menos \$3.000 y ninguna deuda de emergencia, después de dar al menos 2 vueltas.\n\n'
          'Cuando alguien lo logra, se termina la ronda y gana esa persona, aunque otros tengan más efectivo. '
          'Los demás se ordenan por patrimonio (todo lo que tienen menos lo que deben).\n\n'
          '👇 Abajo ves lo que hizo cada jugador.';
    }
    return '📊 Nadie logró la libertad financiera, así que gana quien tiene más PATRIMONIO (lo que posee menos lo que debe): '
        '${w.name} con ${tMoney(g.netWorth(w))}.\n\n'
        'Para la libertad financiera hacía falta que los ingresos pasivos (rentas, negocios, intereses) cubrieran los gastos '
        '(en tu caso, ${tMoney(need)} al mes) y que además el patrimonio fuera de al menos \$3.000.\n\n👇 Abajo ves lo que hizo cada jugador.';
  }

  Widget _playerSummary(TPlayer p) {
    final won = g.freedom != null && g.ps[g.freedom!] == p;
    final props = [for (final s in p.props) '${tSquares[s].emoji} ${tSquares[s].name}'];
    final biz = [for (final s in p.biz.keys) '${tSquares[s].emoji} ${tSquares[s].name}'];
    final lines = <String>[
      '${p.role == 'emp' ? '💼 Empezó como Empleado' : '🚀 Empezó como Emprendedor'} y dio ${p.laps} vuelta(s) al tablero (${p.laps} meses).',
      '🏠 Propiedades: ${props.isEmpty ? 'ninguna' : props.join(', ')}.',
      '🏪 Negocios: ${biz.isEmpty ? 'ninguno' : biz.join(', ')}.',
      '💰 Cobró ${tMoney(p.rentGot)} en rentas y pagó ${tMoney(p.rentPaid)} en rentas a otros.',
      '📈 Ingresos pasivos del último mes: ${tMoney(p.passive)} · Gastos: ${tMoney(p.expenses)}'
          '${g.freedomOk(p) ? ' ✅ (libertad lograda)' : ' (aún no alcanza para la libertad)'}.',
      '💳 Deudas al final: ${tMoney(p.debt)} · Efectivo: ${tMoney(p.cash)} · Ahorro: ${tMoney(p.savings + p.poliza)}.',
      if (p.bankrupt > 0) '💥 Se quedó sin dinero ${p.bankrupt} vez/veces.',
      if (p.evaded > 0) '⛓️ Evadió impuestos.',
    ];
    return Card(
      child: ExpansionTile(
        initiallyExpanded: won,
        leading: Text(p.token.isEmpty ? (won ? '🏝️' : '🎲') : p.token, style: const TextStyle(fontSize: 26)),
        title: Text('${p.name}${p.bot ? ' 🤖' : ''}${won ? ' · ¡Ganó!' : ''}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Patrimonio ${tMoney(g.netWorth(p))}'),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(l)),
          const SizedBox(height: 4),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Ver todas sus jugadas', style: TextStyle(fontWeight: FontWeight.w700)),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in p.story)
                Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(l, style: const TextStyle(fontSize: 12.5))),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = g.standings();
    final awards = g.awards();
    const medals = ['🥇', '🥈', '🥉', '4️⃣'];
    return Theme(
      data: _ttheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('🏆 Resultado final'), automaticallyImplyLeading: false),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (g.freedom != null)
              Card(
                color: const Color(0xFFFFF4CC),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('🏝️ ¡${g.ps[g.freedom!].name} logró la LIBERTAD FINANCIERA! Sus ingresos pasivos cubren todos sus gastos.',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            for (var k = 0; k < order.length; k++)
              Card(
                child: ListTile(
                  leading: Text(medals[k], style: const TextStyle(fontSize: 28)),
                  title: Text('${g.ps[order[k]].name}${g.ps[order[k]].bot ? ' 🤖' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      'Efectivo ${tMoney(g.ps[order[k]].cash)} · Inmuebles ${g.ps[order[k]].props.length} · Negocios ${g.ps[order[k]].biz.length} · Deudas ${tMoney(g.ps[order[k]].debt)}'),
                  trailing: Text(tMoney(g.netWorth(g.ps[order[k]])), style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Text('¿Por qué ganó y qué hizo cada uno?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            ),
            Card(
              color: const Color(0xFFE8F5E9),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_whyWon(), style: const TextStyle(height: 1.35)),
              ),
            ),
            for (final k in order) _playerSummary(g.ps[k]),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Text('Premios', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            ),
            for (final a in awards)
              Card(
                child: ListTile(
                  leading: Text(a.emoji, style: const TextStyle(fontSize: 28)),
                  title: Text('${a.title}: ${g.ps[a.player].name}'),
                  subtitle: Text(a.why),
                ),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Text('Lecciones que viviste', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            ),
            for (final p in g.ps)
              if (!p.bot && p.lessons.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        for (final l in p.lessons.toSet()) Text('💡 $l'),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Padding(padding: EdgeInsets.all(12), child: Text('Volver al menú')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta que se muestra por delante (la casilla) y da la vuelta para
/// mostrar las opciones.
class _FlipCard extends StatefulWidget {
  final bool flip;
  final bool auto;
  final Widget front, back;
  const _FlipCard({required this.flip, required this.front, required this.back, this.auto = true});
  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void initState() {
    super.initState();
    if (widget.flip && widget.auto) {
      Future<void>.delayed(const Duration(milliseconds: 1100), () {
        if (mounted) _c.forward();
      });
    } else if (!widget.flip) {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (_c.value == 0) _c.forward();
      },
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final a = Curves.easeInOut.transform(_c.value) * pi;
          final showBack = a > pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(a),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(pi),
                    child: widget.back)
                : widget.front,
          );
        },
      ),
    );
  }
}


/// Aviso rojo que late cuando el jugador está en problemas de dinero.
class _DangerBanner extends StatefulWidget {
  final TPlayer p;
  final TGame g;
  final int short, nw;
  const _DangerBanner({required this.p, required this.g, required this.short, required this.nw});
  @override
  State<_DangerBanner> createState() => _DangerBannerState();
}

class _DangerBannerState extends State<_DangerBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p, g = widget.g;
    final lines = <String>[];
    if (p.cash <= 0) lines.add('No tienes efectivo: cualquier gasto te obliga a pedir un préstamo de emergencia.');
    if (p.debt > 0) {
      var i = 0;
      for (final l in p.loans) {
        i += max(1, (l.principal * l.rate).round());
      }
      lines.add('Debes ${tMoney(p.debt)} y cada mes pagas ${tMoney(i)} solo de intereses.');
    }
    if (widget.nw < 0) lines.add('Debes más de lo que tienes: tu patrimonio es -${tMoney(-widget.nw)}.');
    if (p.laps > 0) {
      final d = g.toPayday(p);
      final inc = g.netSalaryNow(p) + g.passiveNow(p);
      lines.add('Fin de mes en $d casilla${d == 1 ? '' : 's'}: entran ${tMoney(inc)} y salen ${tMoney(g.monthBillNow(p))}.');
      if (widget.short > 0) {
        lines.add('Te faltarán ${tMoney(widget.short)}. Lo que no pagues se vuelve deuda de emergencia al 10% mensual.');
      }
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color.lerp(const Color(0xFFB71C1C), const Color(0xFFFF1744), t),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.35 + 0.45 * t), blurRadius: 6 + 14 * t)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🚨 ¡ALERTA: ESTÁS EN NÚMEROS ROJOS!',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('• $l', style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600)),
                ),
              const SizedBox(height: 6),
              const Text('Piensa: vende algo, pide un trabajo extra o evita gastos antes de seguir.',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5, fontStyle: FontStyle.italic)),
            ],
          ),
        );
      },
    );
  }
}

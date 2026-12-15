// Pantallas de "Imperio de Negocios": menú, partida, reporte y final.
import 'dart:math';
import 'package:flutter/material.dart';
import '../sfx.dart';
import 'engine.dart';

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
            const SizedBox(height: 14),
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
            const Text('El interruptor cambia entre humano y robot. Los humanos juegan por turnos en el mismo celular.',
                style: TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _start,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('¡COMENZAR!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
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
  final Finanzas g;
  const FinanzasPlayPage({super.key, required this.g});
  @override
  State<FinanzasPlayPage> createState() => _FinanzasPlayPageState();
}

class _FinanzasPlayPageState extends State<FinanzasPlayPage> {
  Finanzas get g => widget.g;
  bool handoff = false;
  bool pendingReport = false;
  int get humans => g.ps.where((p) => !p.bot).length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      g.runBots();
      if (mounted) setState(() => handoff = humans > 1);
    });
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
        final v = g.propValue();
        return [
          _p('Un departamento te da una renta mensual (aprox. 0,5% de su valor) y su precio puede subir o bajar. '
              'Para comprarlo pagas 20% de entrada y el resto con una hipoteca.'),
          _kv('Precio actual', money(v), bold: true),
          _kv('Entrada (20%)', money((v * 0.2).round())),
          _kv('Renta mensual aprox.', money((v * 0.005).round())),
          _kv('Tienes', '${p.props} propiedad(es)'),
          _wrap([
            _small('Comprar (1 acción)', () => act(g.buyProp())),
            _small('Vender (1 acción)', p.props > 0 ? () => act(g.sellProp()) : null),
          ]),
          _p('💡 Las tasas de interés altas hacen bajar los precios de las propiedades.'),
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
          _kv('Propiedades', money(p.props * g.propValue())),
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
    if (g.over) return;
    if (g.taxMonth && g.me.taxChoice == 0) {
      final honest = await _askTax();
      if (honest == null) return;
      g.setTax(honest);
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
    final p = g.me;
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

  @override
  Widget build(BuildContext context) {
    if (g.over) return const SizedBox();
    return Theme(
      data: _ftheme,
      child: handoff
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
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          Text('${'⚡' * g.actions}${'▫️' * (actionsPerMonth - g.actions)}',
                              style: const TextStyle(fontSize: 20)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('⚖️ Patrimonio ${money(g.netWorth(g.me))}'),
                          Text('🪪 ${g.me.credit}'),
                        ],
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
                          onPressed: _endTurn,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                                humans > 1 ? '✅ Terminar mi turno' : '✅ Terminar el mes',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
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

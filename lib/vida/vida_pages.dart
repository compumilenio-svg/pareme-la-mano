// Pantallas de "Vida": simulador de libertad financiera (Ecuador, USD).
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../sfx.dart';
import 'engine.dart';

const String _saveKey = 'vida_save_v1';

final ThemeData _vtheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3949AB)),
  scaffoldBackgroundColor: const Color(0xFFF1F3FA),
);

const List<String> _tokens = ['🙂', '😎', '🧑‍🚀', '🦊', '🐼', '🦁', '🐸', '🧑‍🔧'];
const List<Color> _pcol = [Color(0xFF1565C0), Color(0xFFC62828), Color(0xFF2E7D32), Color(0xFFEF6C00)];
const Map<String, String> _styleNames = {
  'equilibrado': 'Equilibrado',
  'ahorrador': 'Ahorrador',
  'arriesgado': 'Arriesgado',
};

Color? _red(bool r) => r ? Colors.red[800] : null;

// ======================================================================
// Menú
// ======================================================================

class _Setup {
  final TextEditingController name;
  String token;
  bool bot;
  String style;
  int age = 20;
  int edu = 0;
  _Setup(String n, this.token, {this.bot = false, this.style = 'equilibrado'}) : name = TextEditingController(text: n);
}

class VidaMenuPage extends StatefulWidget {
  const VidaMenuPage({super.key});
  @override
  State<VidaMenuPage> createState() => _VidaMenuPageState();
}

class _VidaMenuPageState extends State<VidaMenuPage> {
  final List<_Setup> ps = [_Setup('Jugador 1', _tokens[0])];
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
      if (s != null) {
        final j = jsonDecode(s) as Map<String, dynamic>;
        if (mounted) setState(() => saved = j);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final p in ps) {
      p.name.dispose();
    }
    super.dispose();
  }

  void _start() {
    final used = <String>{};
    final setups = <VSetup>[];
    for (var i = 0; i < ps.length; i++) {
      var n = ps[i].name.text.trim();
      if (n.isEmpty) n = 'Jugador ${i + 1}';
      if (!used.add(n)) n = '$n ${i + 1}';
      setups.add(VSetup(n, ps[i].token, bot: ps[i].bot, style: ps[i].style, age: ps[i].age, edu: ps[i].edu));
    }
    if (setups.every((s) => s.bot)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Debe haber al menos una persona jugando.')));
      return;
    }
    final g = VGame(DateTime.now().millisecondsSinceEpoch % 1000000007, setups);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => VidaPlayPage(game: g)));
  }

  void _resume() {
    try {
      final g = VGame.fromJson(saved!);
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => VidaPlayPage(game: g)));
    } catch (_) {
      _discard();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No se pudo recuperar la partida guardada.')));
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
      data: _vtheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Vida: libertad financiera'),
          actions: [
            IconButton(
              tooltip: 'Cómo jugar',
              icon: const Icon(Icons.help_outline),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VidaHelpPage())),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              color: const Color(0xFFE8EAF6),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  '🧭 Elige tu edad de partida (de 20 a 50 años). A los 20 empiezas de cero con el sueldo básico de Ecuador; si eliges más edad, empiezas con la situación típica de esa edad: estudios, empleo, ahorros, deudas, pareja e hijos. '
                  'Cada año decides cómo vivir: estudiar, ahorrar, invertir, endeudarte, formar una familia… '
                  'y la vida te lanza imprevistos. ¿Podrás lograr la libertad financiera antes de los 60?',
                  style: TextStyle(fontSize: 15, height: 1.35),
                ),
              ),
            ),
            if (saved != null) ...[
              const SizedBox(height: 8),
              Card(
                color: const Color(0xFFFFF4CC),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('📂 Tienes una partida guardada', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Expanded(child: FilledButton(onPressed: _resume, child: const Text('Continuar'))),
                      const SizedBox(width: 8),
                      OutlinedButton(onPressed: _discard, child: const Text('Descartar')),
                    ]),
                  ]),
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Text('Jugadores', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const Text('Cada uno vive su propia vida; se pasan el teléfono entre años. Gana quien logre antes la libertad financiera.',
                style: TextStyle(fontSize: 12.5, color: Colors.black54)),
            const SizedBox(height: 6),
            for (var i = 0; i < ps.length; i++) _playerCard(i),
            if (ps.length < 4)
              TextButton.icon(
                onPressed: () => setState(() {
                  final used = ps.map((e) => e.token).toSet();
                  final tk = _tokens.firstWhere((t) => !used.contains(t), orElse: () => _tokens[ps.length]);
                  ps.add(_Setup('Jugador ${ps.length + 1}', tk));
                }),
                icon: const Icon(Icons.person_add),
                label: const Text('Añadir jugador'),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _start,
              icon: const Icon(Icons.play_arrow),
              label: const Padding(padding: EdgeInsets.all(10), child: Text('Empezar una vida nueva', style: TextStyle(fontSize: 17))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playerCard(int i) {
    final s = ps[i];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          Row(children: [
            InkWell(
              onTap: () => setState(() {
                final used = ps.map((e) => e.token).toSet();
                var k = _tokens.indexOf(s.token);
                for (var n = 0; n < _tokens.length; n++) {
                  k = (k + 1) % _tokens.length;
                  if (!used.contains(_tokens[k])) break;
                }
                s.token = _tokens[k];
              }),
              child: CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white,
                child: Text(s.token, style: const TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: s.name,
                enabled: !s.bot,
                maxLength: 14,
                decoration: InputDecoration(
                  labelText: s.bot ? 'Jugador de la PC' : 'Escribe tu nombre',
                  counterText: '',
                  suffixIcon: const Icon(Icons.edit, size: 18),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            if (ps.length > 1)
              IconButton(onPressed: () => setState(() => ps.removeAt(i)), icon: const Icon(Icons.close)),
          ]),
          Row(children: [
            Text('🎂 Edad: ${s.age} años', style: const TextStyle(fontWeight: FontWeight.w700)),
            Expanded(
              child: Slider(
                value: s.age.toDouble(),
                min: 20,
                max: 50,
                divisions: 30,
                label: '${s.age}',
                onChanged: (x) => setState(() {
                  s.age = x.round();
                  if (s.age < 22) s.edu = 0;
                  if (s.age < 24 && s.edu > 1) s.edu = 1;
                }),
              ),
            ),
          ]),
          if (s.age >= 22)
            Row(children: [
              const Text('🎓 Estudios: '),
              DropdownButton<int>(
                value: s.edu,
                items: [
                  const DropdownMenuItem(value: 0, child: Text('Bachiller')),
                  const DropdownMenuItem(value: 1, child: Text('Técnico')),
                  if (s.age >= 24) const DropdownMenuItem(value: 2, child: Text('Universitario')),
                ],
                onChanged: (x) => setState(() => s.edu = x ?? s.edu),
              ),
            ]),
          Row(children: [
            const Text('🤖 Lo juega la PC'),
            Switch(
              value: s.bot,
              onChanged: (v) => setState(() {
                s.bot = v;
                if (v && s.name.text.startsWith('Jugador')) s.name.text = 'Robot ${i + 1}';
                if (!v && s.name.text.startsWith('Robot')) s.name.text = 'Jugador ${i + 1}';
              }),
            ),
            if (s.bot)
              DropdownButton<String>(
                value: s.style,
                items: [for (final e in _styleNames.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => setState(() => s.style = v ?? s.style),
              ),
          ]),
        ]),
      ),
    );
  }
}

// ======================================================================
// Juego
// ======================================================================

class VidaPlayPage extends StatefulWidget {
  final VGame game;
  const VidaPlayPage({super.key, required this.game});
  @override
  State<VidaPlayPage> createState() => _VidaPlayPageState();
}

class _VidaPlayPageState extends State<VidaPlayPage> {
  VGame get g => widget.game;
  String _greeted = '';
  String _lesson = '';
  bool _wasDanger = false;

  int get _humans => g.ps.where((p) => !p.bot).length;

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

  void _toast(String t) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 3)));
  }

  void _do(String id) {
    final err = g.apply('a:$id');
    if (err.isNotEmpty) {
      _toast(err);
      return;
    }
    Sfx.play(id.startsWith('mv:') || id.startsWith('pay') ? 'coin' : 'click');
    setState(() {});
    _save();
  }

  void _end() {
    final p = g.me;
    final nw0 = g.netWorth(p);
    g.apply('end');
    final nw1 = g.netWorth(p);
    Sfx.play(p.freedomAge != null ? 'win' : (nw1 >= nw0 ? 'coin' : 'oops'));
    setState(() => _lesson = '');
    _save();
  }

  void _choose(String opt) {
    final ev = g.me.pending;
    if (ev == null) return;
    final err = g.apply('e:$opt');
    if (err.isNotEmpty) {
      _toast(err);
      return;
    }
    Sfx.play('pop');
    setState(() => _lesson = ev.lesson);
    _save();
  }

  void _next() {
    final err = g.apply('next');
    if (err.isNotEmpty) {
      _toast(err);
      return;
    }
    _lesson = '';
    _save();
    if (g.over) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => VidaEndPage(g: g)));
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (g.over) return const SizedBox();
    final p = g.me;
    final key = '${g.year}-${g.cur}';
    if (_humans > 1 && g.phase == 'plan' && _greeted != key) {
      return Theme(data: _vtheme, child: Scaffold(body: _handoff(p, key)));
    }
    return Theme(
      data: _vtheme,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('¿Salir de la partida?'),
              content: const Text('Tu progreso queda guardado y podrás continuar desde el menú.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Seguir jugando')),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Salir')),
              ],
            ),
          );
          if (ok == true && mounted) Navigator.of(context).pop();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text('${p.token} ${p.name} · ${p.age} años', style: const TextStyle(fontSize: 17)),
            actions: [
              IconButton(
                tooltip: 'Mi historia',
                icon: const Icon(Icons.menu_book),
                onPressed: () => _showStory(p),
              ),
              IconButton(
                tooltip: 'Cómo jugar',
                icon: const Icon(Icons.help_outline),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VidaHelpPage())),
              ),
            ],
          ),
          body: g.phase == 'plan' ? _plan(p) : _report(p),
        ),
      ),
    );
  }

  void _showStory(VPlayer p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Theme(
        data: _vtheme,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder: (c, sc) => ListView(
            controller: sc,
            padding: const EdgeInsets.all(16),
            children: [
              Text('📖 La historia de ${p.name}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              for (final s in p.story) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $s')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _handoff(VPlayer p, String key) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(p.token, style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 8),
            Text('Turno de ${p.name}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Text('${p.age} años · Año ${g.year + 1}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 6),
            const Text('Pasa el teléfono a esta persona.', textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => setState(() => _greeted = key),
              child: const Padding(padding: EdgeInsets.all(10), child: Text('Estoy listo/a', style: TextStyle(fontSize: 17))),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String t, {bool red = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: red ? const Color(0xFFD50000) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: red ? Border.all(color: const Color(0xFF7F0000), width: 1.5) : null,
        ),
        child: Text(t,
            style: TextStyle(
                fontSize: 13,
                fontWeight: red ? FontWeight.w900 : FontWeight.w600,
                color: red ? Colors.white : null)),
      );

  Widget _meter(String label, double v, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(width: 84, child: Text(label, style: const TextStyle(fontSize: 12.5))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: (v / 100).clamp(0.0, 1.0), minHeight: 9, color: c, backgroundColor: Colors.black12),
            ),
          ),
          SizedBox(width: 34, child: Text(' ${v.round()}', style: const TextStyle(fontSize: 12.5))),
        ]),
      );

  Widget _plan(VPlayer p) {
    final inc = g.incomeMonth(p);
    final exp = g.expenseMonth(p);
    final pay = g.loanPayments(p);
    final flow = inc - exp - pay;
    final nw = g.netWorth(p);
    final debt = g.debt(p);
    final passive = g.passiveMonth(p);
    final need = g.freedomNeed(p);
    final danger = flow < 0 || g.badDebt(p) || (p.cash + p.savings + p.invest) < 0.5 * exp;
    if (danger && !_wasDanger) HapticFeedback.heavyImpact();
    _wasDanger = danger;
    final acts = g.actions(p);
    final groups = <String, List<VAction>>{};
    for (final a in acts) {
      groups.putIfAbsent(a.group, () => []).add(a);
    }
    final job = p.studyLeft > 0
        ? '🎓 Estudiando ${p.studying == 'uni' ? 'en la universidad' : 'una carrera técnica'} · faltan ${p.studyLeft} año${p.studyLeft == 1 ? '' : 's'}'
        : '💼 ${vJobs[p.edu][p.level]} (${vEduNames[p.edu].toLowerCase()})';
    final home = p.ownsHome
        ? '🔑 Vivienda propia'
        : '🏠 ${vHousingNames[['padres', 'cuarto', 'depto', 'casa'].indexOf(p.housing)]}';
    final kids = g.kidsAtHome(p);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Text('Año ${g.year + 1} de ${vEndAge - p.startAge} · te quedan ${vEndAge - p.age} años',
            style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          _chip('💵 ${vMoney(p.cash)}', red: p.cash < 1),
          _chip('🏦 ${vMoney(p.savings)}'),
          _chip('📈 ${vMoney(p.invest)}'),
          _chip('💳 Debes ${vMoney(debt)}', red: debt > 1 && g.badDebt(p)),
          _chip('⚖️ ${vMoney(nw)}${nw < 0 ? ' · EN NÚMEROS ROJOS' : ''}', red: nw < 0),
        ]),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(job, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(home),
              if (p.partner) Text('❤️ ${p.married ? 'Casado/a' : 'En pareja'}${kids > 0 ? ' · 👶 $kids hijo${kids == 1 ? '' : 's'}' : ''}'),
              if (!p.partner && kids > 0) Text('👶 $kids hijo${kids == 1 ? '' : 's'}'),
              if (p.car > 0) Text('🚗 Auto ${p.car == 1 ? 'usado' : 'nuevo'} (${vMoney(p.carValue)})'),
              if (p.bizCap > 0) Text('🏪 Negocio propio (${vMoney(p.bizCap)} de capital${p.bizMgr ? ', con administrador' : ''})'),
              for (final r in p.rentals) Text('🏢 ${vRentalName[r.id]} (${vMoney(r.value)})'),
              if (p.insHealth) const Text('🛡️ Seguro de salud'),
              const SizedBox(height: 4),
              _meter('Salud', p.health, Colors.green),
              _meter('Ánimo', p.happy, Colors.amber[800]!),
              if (p.partner) _meter('Pareja', p.bond.toDouble(), Colors.pink),
            ]),
          ),
        ),
        if (danger)
          _Danger(lines: [
            if (flow < 0) 'Cada mes gastas ${vMoney(-flow)} más de lo que ganas. Estás perdiendo dinero.',
            if (g.badDebt(p))
              'Tienes deudas caras (tarjeta/consumo): los intereses te comen ${vMoney(g.interestMonth(p))} al mes.',
            if ((p.cash + p.savings + p.invest) < 0.5 * exp) 'Casi no tienes colchón: un imprevisto te mete en deudas.',
          ]),
        const SizedBox(height: 6),
        _flowCard(p, inc, exp, pay, flow),
        const SizedBox(height: 6),
        Card(
          color: g.freedomOk(p) ? const Color(0xFFDFF5E1) : Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('🏝️ Camino a la libertad financiera', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: (passive / need).clamp(0.0, 1.0), minHeight: 12, color: Colors.teal, backgroundColor: Colors.black12),
              ),
              const SizedBox(height: 4),
              Text('Ingresos pasivos: ${vMoney(passive)} de ${vMoney(need)} al mes (${(100 * passive / need).clamp(0, 999).toStringAsFixed(0)}%).',
                  style: const TextStyle(fontSize: 13)),
              const Text(
                'Meta: que lo que ganas sin trabajar (intereses, inversiones, rentas) cubra tus gastos + intereses + 40%, sin deudas de tarjeta ni consumo.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              if (g.badDebt(p)) const Text('❌ Aún tienes deudas de tarjeta o consumo.', style: TextStyle(fontSize: 12.5, color: Colors.red)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        const Text('Tus decisiones de este año', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        for (final e in groups.entries)
          Card(
            child: ExpansionTile(
              key: PageStorageKey<String>('vg-${e.key}'),
              initiallyExpanded: e.key.startsWith('💰'),
              title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
              children: [for (final a in e.value) _actionTile(a)],
            ),
          ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _end,
          icon: const Icon(Icons.fast_forward),
          label: Padding(
            padding: const EdgeInsets.all(10),
            child: Text('Terminar el año ${p.age} ▶', style: const TextStyle(fontSize: 17)),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _actionTile(VAction a) => ListTile(
        dense: true,
        enabled: a.ok,
        title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.desc, style: const TextStyle(fontSize: 12.5)),
          if (!a.ok && a.why.isNotEmpty) Text('⛔ ${a.why}', style: TextStyle(fontSize: 12.5, color: Colors.red[800], fontWeight: FontWeight.w700)),
        ]),
        trailing: a.cost > 0 ? Text(vMoney(a.cost), style: const TextStyle(fontWeight: FontWeight.w800)) : null,
        onTap: a.ok ? () => _do(a.id) : null,
      );

  Widget _flowCard(VPlayer p, double inc, double exp, double pay, double flow) {
    Widget row(String a, double v, {bool bold = false, bool neg = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(a, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w800 : null)),
            Text('${neg ? '-' : ''}${vMoney(v)}',
                style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w800 : null, color: _red(neg || (bold && v < 0)))),
          ]),
        );
    final dec = (g.grossSalary(p) + vSbu * g.sf(p)) / 12;
    return Card(
      child: ExpansionTile(
        key: const PageStorageKey<String>('vflow'),
        initiallyExpanded: true,
        title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('📊 Cada mes (promedio)', style: TextStyle(fontWeight: FontWeight.w800)),
          Text('${flow >= 0 ? '+' : ''}${vMoney(flow)}',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: flow < 0 ? Colors.red[800] : Colors.green[800])),
        ]),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        children: [
          row('💼 Sueldo neto (sin IESS 9,45%)', g.netSalary(p)),
          row('🎁 Décimos 13.º y 14.º (promedio)', dec),
          if (g.partnerIncome(p) > 0) row('❤️ Aporte de tu pareja', g.partnerIncome(p)),
          if (p.bizCap > 0) row('🏪 Ganancia del negocio', g.bizProfit(p)),
          if (p.rentals.isNotEmpty) row('🏢 Arriendos (netos)', g.rentalNet(p)),
          if (p.savings > 0) row('🏦 Intereses del ahorro', p.savings * vSaveRate / 12),
          const Divider(height: 8),
          row('Entra', inc, bold: true),
          row('🧾 Gastos de vida', exp, neg: true),
          if (pay > 0) row('💳 Cuotas de deudas', pay, neg: true),
          const Divider(height: 8),
          row('Te queda', flow, bold: true),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- informe
  Widget _report(VPlayer p) {
    final ev = p.pending;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('📅 Terminó el año: ahora tienes ${p.age} años', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final l in p.report)
                Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(l, style: const TextStyle(fontSize: 14, height: 1.3))),
            ]),
          ),
        ),
        if (p.freedomAge != null)
          Card(
            color: const Color(0xFFFFF4CC),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                '🏝️ ¡LIBERTAD FINANCIERA a los ${p.freedomAge} años!\n\nTus ingresos pasivos (${vMoney(g.passiveMonth(p))} al mes) cubren con holgura tus gastos. Tu vida laboral ya es opcional.',
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.35),
              ),
            ),
          ),
        if (p.freedomAge == null && p.age >= vEndAge)
          Card(
            color: const Color(0xFFFFEBEE),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text('🎂 Llegaste a los 60 sin lograr la libertad financiera. Veamos cómo te fue en el resumen final.',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        if (ev != null)
          Card(
            color: const Color(0xFFE3F2FD),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ev.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(ev.text, style: const TextStyle(fontSize: 14.5, height: 1.35)),
                const SizedBox(height: 10),
                for (final o in ev.opts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonal(
                        onPressed: () => _choose(o.id),
                        child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(o.label, textAlign: TextAlign.center)),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        if (ev == null && _lesson.isNotEmpty)
          Card(
            color: const Color(0xFFF3E5F5),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('💡 $_lesson', style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
            ),
          ),
        if (ev == null) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _next,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                  p.done ? 'Ver el resultado' : (_humans > 1 ? 'Pasar al siguiente jugador ▶' : 'Seguir viviendo ▶'),
                  style: const TextStyle(fontSize: 17)),
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Danger extends StatefulWidget {
  final List<String> lines;
  const _Danger({required this.lines});
  @override
  State<_Danger> createState() => _DangerState();
}

class _DangerState extends State<_Danger> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color.lerp(const Color(0xFFB71C1C), const Color(0xFFFF1744), t),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [BoxShadow(color: Colors.red.withValues(alpha: 0.35 + 0.45 * t), blurRadius: 6 + 14 * t)],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('🚨 ¡ALERTA: NÚMEROS ROJOS!', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
            for (final l in widget.lines)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text('• $l', style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 4),
            const Text('Piensa: recorta gastos, paga deudas caras o busca más ingresos antes de terminar el año.',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, fontStyle: FontStyle.italic)),
          ]),
        );
      },
    );
  }
}

// ======================================================================
// Final
// ======================================================================

class VidaEndPage extends StatelessWidget {
  final VGame g;
  const VidaEndPage({super.key, required this.g});

  String _why() {
    final order = g.standings();
    final w = g.ps[order.first];
    if (w.freedomAge != null) {
      final others = [for (final p in g.ps) if (p != w && p.freedomAge != null) p];
      return '🏝️ ${w.name} ganó: logró la LIBERTAD FINANCIERA a los ${w.freedomAge} años.\n\n'
          'Eso significa que sus ingresos pasivos (intereses, inversiones, rentas y negocios administrados) llegaron a ${vMoney(g.passiveMonth(w))} al mes, '
          'cubriendo con 40% de holgura sus gastos e intereses, sin deudas de tarjeta ni consumo. '
          '${others.isNotEmpty ? 'También lo lograron: ${others.map((e) => '${e.name} (${e.freedomAge} años)').join(', ')}. Gana quien lo consiguió más joven.' : 'Los demás se ordenan por patrimonio.'}';
    }
    return '📊 Nadie logró la libertad financiera, así que gana quien terminó con más patrimonio: ${w.name} con ${vMoney(g.netWorth(w))}.\n\n'
        'La libertad financiera exige ingresos pasivos de al menos ${vMoney(g.freedomNeed(w))} al mes (gastos + intereses + 40%) y cero deudas de tarjeta o consumo.';
  }

  @override
  Widget build(BuildContext context) {
    final order = g.standings();
    const medals = ['🥇', '🥈', '🥉', '4️⃣'];
    return Theme(
      data: _vtheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('🏆 Resultado final'), automaticallyImplyLeading: false),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              color: const Color(0xFFE8F5E9),
              child: Padding(padding: const EdgeInsets.all(14), child: Text(_why(), style: const TextStyle(fontSize: 14.5, height: 1.4))),
            ),
            const SizedBox(height: 4),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('📈 Patrimonio a lo largo de la vida', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  SizedBox(height: 170, child: CustomPaint(painter: _ChartPainter(g), size: Size.infinite)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 10, children: [
                    for (var i = 0; i < g.ps.length; i++)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 12, height: 12, color: _pcol[i % 4]),
                        const SizedBox(width: 4),
                        Text(g.ps[i].name, style: const TextStyle(fontSize: 12)),
                      ]),
                  ]),
                ]),
              ),
            ),
            for (var k = 0; k < order.length; k++) _summary(g.ps[order[k]], k, medals[min(k, 3)]),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Padding(padding: EdgeInsets.all(10), child: Text('Volver al menú', style: TextStyle(fontSize: 17))),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _summary(VPlayer p, int k, String medal) {
    final nw = g.netWorth(p);
    final facts = <String>[
      '${p.freedomAge != null ? '🏝️ Libertad financiera a los ${p.freedomAge} años' : '🎂 Terminó a los ${p.age} años sin libertad financiera'}.',
      '⚖️ Patrimonio: ${vMoney(nw)} · 💳 Deudas: ${vMoney(g.debt(p))}',
      '💼 ${vJobs[p.edu][p.level]} (${vEduNames[p.edu].toLowerCase()})',
      '🏠 ${p.ownsHome ? 'Vivienda propia' : vHousingNames[['padres', 'cuarto', 'depto', 'casa'].indexOf(p.housing)]}'
          '${p.rentals.isNotEmpty ? ' · 🏢 ${p.rentals.length} propiedad${p.rentals.length == 1 ? '' : 'es'} en renta' : ''}'
          '${p.bizCap > 0 ? ' · 🏪 negocio' : ''}',
      '❤️ ${p.partner ? (p.married ? 'Casado/a' : 'En pareja') : 'Sin pareja'} · 👶 ${p.kidsBorn} hijo${p.kidsBorn == 1 ? '' : 's'}',
      '🙂 Ánimo ${p.happy.round()} · 💪 Salud ${p.health.round()}',
      '📈 Ingresos pasivos: ${vMoney(g.passiveMonth(p))} al mes (necesarios ${vMoney(g.freedomNeed(p))}).',
      if (p.cardCount > 0) '💳 Cayó en deuda de tarjeta ${p.cardCount} vez/veces.',
    ];
    return Card(
      child: ExpansionTile(
        initiallyExpanded: k == 0,
        leading: Text(medal, style: const TextStyle(fontSize: 26)),
        title: Text('${p.token} ${p.name}${p.bot ? ' 🤖' : ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(p.freedomAge != null ? '¡Libertad a los ${p.freedomAge}! · ${vMoney(nw)}' : 'Patrimonio ${vMoney(nw)}',
            style: TextStyle(color: _red(nw < 0), fontWeight: nw < 0 ? FontWeight.w800 : null)),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final f in facts) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(f)),
          const Divider(),
          ExpansionTile(
            title: const Text('Ver toda su historia', style: TextStyle(fontWeight: FontWeight.w700)),
            children: [for (final s in p.story) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $s', style: const TextStyle(fontSize: 13)))],
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final VGame g;
  _ChartPainter(this.g);

  @override
  void paint(Canvas canvas, Size size) {
    var lo = 0.0, hi = 1.0;
    var n = 1;
    for (final p in g.ps) {
      for (final v in p.history) {
        lo = min(lo, v);
        hi = max(hi, v);
      }
      n = max(n, p.history.length);
    }
    if (hi - lo < 1) hi = lo + 1;
    double x(int i) => n <= 1 ? 0 : size.width * i / (n - 1);
    double y(double v) => size.height - size.height * (v - lo) / (hi - lo);
    final axis = Paint()..color = Colors.black26..strokeWidth = 1;
    canvas.drawLine(Offset(0, y(0)), Offset(size.width, y(0)), axis);
    for (var k = 0; k < g.ps.length; k++) {
      final h = g.ps[k].history;
      if (h.length < 2) continue;
      final path = Path()..moveTo(x(0), y(h[0]));
      for (var i = 1; i < h.length; i++) {
        path.lineTo(x(i), y(h[i]));
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = _pcol[k % 4]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

// ======================================================================
// Ayuda
// ======================================================================

class VidaHelpPage extends StatelessWidget {
  const VidaHelpPage({super.key});

  static const List<List<String>> _rules = [
    ['🎯 Objetivo', 'Lograr la LIBERTAD FINANCIERA antes de los 60 años: que tus ingresos pasivos (intereses del ahorro, inversiones, rentas y negocios administrados por otro) cubran tus gastos + intereses de deudas + 40% de holgura (mínimo \$1.200 de hoy), y que no tengas deudas de tarjeta ni de consumo. Si nadie lo logra, gana quien tenga más patrimonio.'],
    ['🧭 Cómo empieza', 'Eliges tu edad (20 a 50) y tus estudios. A los 20 empiezas de cero: sueldo básico de Ecuador (\$470) con IESS descontado, sin ahorros y viviendo con tus padres. Con más edad empiezas con la situación típica: más sueldo, algo de ahorro, a veces deuda de tarjeta, pareja e hijos. Los décimos tercero y cuarto llegan en diciembre y septiembre. La partida termina a los 60.'],
    ['📅 Cada año', 'Decides en qué gastas tu tiempo y tu dinero: estudiar, capacitarte, mudarte, ahorrar, invertir, pagar deudas, formar una familia, abrir un negocio, comprar propiedades… Al terminar el año se simulan los 12 meses, sube el costo de vida (3% anual) y la vida te lanza un imprevisto u oportunidad.'],
    ['💵 Dinero', 'Efectivo: no rinde. Ahorro (banco): ~5% al año, siempre disponible. Inversión: ~7,5% promedio, pero cada año puede subir o bajar mucho (todos los jugadores viven el mismo mercado). Lo que te falte para pagar el mes se toma de tus ahorros, luego de tus inversiones y, si no hay, de la tarjeta (28% anual).'],
    ['💳 Deudas', 'Tarjeta 28%, consumo 16%, auto 12%, hipoteca ~9,5-10,5%. Las deudas caras son el mayor enemigo de la libertad. Se pagan primero las de mayor interés.'],
    ['🏠 Vivienda', 'Con tus padres es barato pero no con pareja y a largo plazo pesa en el ánimo. Alquilar sube con la inflación. Comprar exige entrada y una cuota que no supere el 45% de tus ingresos; la vivienda propia ahorra el arriendo pero cuesta mantenimiento.'],
    ['🏢 Propiedades y negocio', 'Arrendar da ingresos pasivos, pero con vacíos, reparaciones y a veces inquilinos que no pagan. Un negocio rinde más pero es riesgoso y te quita tiempo; con administrador pasa a ser ingreso pasivo.'],
    ['❤️ Relaciones', 'La pareja comparte gastos y a veces ingresos, pero la relación se cuida con tiempo y dinero. Los hijos cuestan unos \$220 al mes durante 18 años. El ánimo y la salud también cuentan: el dinero sin salud no vale tanto.'],
    ['🚨 Números rojos', 'Cuando tus gastos superan tus ingresos o tienes deudas caras, la pantalla se pone en alerta roja. ¡Es hora de actuar!'],
    ['👥 Varios jugadores', 'Cada quien vive su vida; se pasan el teléfono. Todos viven el mismo mercado y la misma inflación. Gana quien logre antes la libertad financiera. Puedes añadir jugadores controlados por la PC.'],
    ['💾 Guardado', 'La partida se guarda sola; si sales, puedes continuarla desde el menú.'],
  ];

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _vtheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Cómo jugar')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final r in _rules)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r[0], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(r[1], style: const TextStyle(fontSize: 14, height: 1.35)),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

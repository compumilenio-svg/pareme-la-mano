// Pruebas de "Camino a la Libertad Financiera" (tablero con dados).
import 'dart:io';
import '../lib/tablero/engine.dart';

int fails = 0;
void check(bool ok, String what) {
  if (!ok) {
    fails++;
    stdout.writeln('FALLÓ: $what');
  }
}

TGame mk(int seed, {int n = 3, int humans = 0, int rounds = 40}) {
  const st = ['equilibrado', 'ahorrador', 'arriesgado', 'equilibrado'];
  return TGame([
    for (var i = 0; i < n; i++) TPlayer('J${i + 1}', bot: i >= humans, style: st[i % 4]),
  ], rounds: rounds, seed: seed);
}

void invariants(TGame g, String tag) {
  for (var i = 0; i < g.ps.length; i++) {
    final p = g.ps[i];
    check(p.cash >= 0, '$tag: efectivo negativo ${p.cash}');
    check(p.savings >= 0, '$tag: ahorro negativo');
    check(p.stock >= 0 && p.crypto >= 0, '$tag: inversión negativa');
    check(p.pos >= 0 && p.pos < tBoard, '$tag: posición fuera del tablero');
    check(p.credit >= 300 && p.credit <= 850, '$tag: crédito fuera de rango ${p.credit}');
    for (final l in p.loans) {
      check(l.principal > 0, '$tag: deuda no positiva');
    }
    for (final s in p.props) {
      check(g.owner[s] == i, '$tag: dueño de inmueble inconsistente');
    }
    for (final s in p.biz.keys) {
      check(g.owner[s] == i, '$tag: dueño de negocio inconsistente');
      check((p.biz[s] ?? 0) <= 2, '$tag: demasiados empleados');
    }
    check(g.netWorth(p).abs() < 1000000, '$tag: patrimonio absurdo');
    check(p.jail >= 0 && p.jail <= 3, '$tag: cárcel fuera de rango');
  }
  for (final e in g.owner.entries) {
    final p = g.ps[e.value];
    check(p.props.contains(e.key) || p.biz.containsKey(e.key), '$tag: casilla con dueño que no la tiene');
  }
}

/// Política simple para un humano de prueba.
void humanTurn(TGame g) {
  if (g.phase == 'setup') {
    g.rollRole();
    return;
  }
  g.roll();
  if (g.phase == 'move') {
    var pick = 'sum';
    for (final o in ['sum', 'a', 'b']) {
      if (!g.me.employed && tSquares[g.destFor(o)].kind == 'job') pick = o;
    }
    g.move(pick);
  }
  var n = 0;
  while (g.pending != null && n++ < 6) {
    final pd = g.pending!;
    var pick = 'end';
    for (final o in pd.opts) {
      if (!o.enabled) continue;
      if (['job', 'study', 'buy', 'build', 'hire', 'dep25', 'loan500', 'ins_salud', 'taxfull'].contains(o.id)) {
        pick = o.id;
        break;
      }
    }
    if (!g.choose(pick)) g.choose('end');
  }
  if (g.pending != null) g.choose('end');
  g.endTurn();
}

void main() {
  // --- Catálogo del tablero
  check(tSquares.length == tBoard, 'el tablero debe tener $tBoard casillas');
  check(tSquares[0].kind == 'start' && tSquares[9].kind == 'jail' && tSquares[27].kind == 'gojail', 'esquinas');
  for (final k in ['job', 'gig', 'bank', 'loan', 'edu', 'prop', 'biz', 'event', 'stock', 'crypto', 'ins', 'tax', 'import', 'market', 'car']) {
    check(tSquares.any((s) => s.kind == k), 'falta casilla $k');
  }
  for (final s in tSquares.where((s) => s.ownable)) {
    check(s.cost > 0 && s.income > 0 && s.landing > 0, 'casilla ${s.name}: números inválidos');
  }
  check(tEvents.length >= 15, 'faltan eventos');
  for (final e in tEvents) {
    check(e.lesson.length > 20 && e.desc.length > 10, 'evento ${e.id} incompleto');
  }
  check(tSquares[1].kind == 'job', 'el empleo debe estar justo después de la salida');

  // --- Elegir rol
  {
    final g = mk(1, n: 2, humans: 2);
    check(!g.chooseRole('xx'), 'rol inválido se rechaza');
    check(g.chooseRole('ent'), 'elegir emprendedor');
    check(g.me.role == '' && g.cur == 1, 'pasa al siguiente jugador');
    check(g.chooseRole('emp'), 'elegir empleado');
    check(g.ps[0].role == 'ent' && g.ps[0].cash == 1500 && g.ps[0].debt == 1500, 'emprendedor elegido: dinero y deuda');
    check(g.ps[1].role == 'emp' && g.ps[1].employed && g.ps[1].cash == 0, 'empleado elegido: trabajo y sin dinero');
    check(g.phase == 'roll', 'empieza el juego');
    final h = mk(1, n: 2, humans: 2);
    for (final a in g.journal) {
      h.apply(a);
    }
    check(h.ps[0].role == 'ent' && h.ps[1].role == 'emp', 'el diario reproduce los roles elegidos');
  }

  // --- Inicio sin dinero
  {
    final g = mk(1, n: 2, humans: 2);
    check(g.phase == 'setup' && g.round == 1, 'se empieza eligiendo rol');
    check(g.me.cash == 0 && g.me.debt == 0, 'se empieza sin dinero');
    while (g.phase == 'setup') {
      g.rollRole();
    }
    check(g.phase == 'roll' && g.cur == 0, 'tras los roles empieza el juego');
    for (final p in g.ps) {
      check(p.role == 'emp' || p.role == 'ent', 'cada jugador tiene rol');
      if (p.roleDie <= 3) {
        check(p.role == 'emp' && p.employed && p.cash == 0 && p.debt == 0, 'empleado: con trabajo, sin dinero ni deuda');
      } else {
        check(p.role == 'ent' && !p.employed && p.cash == 1500 && p.debt == 1500, 'emprendedor: dinero y deuda');
      }
    }
    var emps = 0, ents = 0;
    for (var s = 1; s <= 60; s++) {
      final h = mk(s, n: 2, humans: 2);
      while (h.phase == 'setup') {
        h.rollRole();
      }
      for (final p in h.ps) {
        if (p.role == 'emp') {
          emps++;
        } else {
          ents++;
        }
      }
    }
    check(emps > 30 && ents > 30, 'los dos roles deben salir ($emps/$ents)');
  }

  // --- Mecánicas tipo Monopoly: renta, monopolio, casas/hotel, hipoteca, cárcel
  {
    TGame fresh() {
      final g = mk(3, n: 2, humans: 2);
      while (g.phase == 'setup') {
        g.rollRole();
      }
      g.ps[0].cash = 5000;
      g.ps[1].cash = 5000;
      return g;
    }

    void giveTo(TGame g, int pi, int sq) {
      g.owner[sq] = pi;
      if (tSquares[sq].kind == 'prop') {
        g.ps[pi].props.add(sq);
      } else {
        g.ps[pi].biz[sq] = 0;
      }
    }

    // Caer en propiedad ajena: se paga renta
    var g = fresh();
    giveTo(g, 1, 3);
    g.ps[0].pos = 1;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    g.move('a');
    check(g.ps[0].cash == 5000 - 160 && g.ps[1].cash == 5000 + 160, 'se paga renta al dueño (${g.ps[0].cash})');
    check(g.pending != null && g.pending!.kind == 'rent', 'aviso de renta pagada');
    g.choose('end');

    // Monopolio: renta doble
    g = fresh();
    for (final s in [3, 11, 30]) {
      giveTo(g, 1, s);
    }
    check(g.rentOf(3) == 320, 'monopolio duplica la renta (${g.rentOf(3)})');
    // Construir casas y hotel (parejo)
    g.cur = 1;
    g.phase = 'decide';
    g.ps[1].pos = 3;
    g.pending = null;
    g.d1 = 0;
    g.d2 = 0;
    g.ps[1].pos = 1;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    check(g.pending != null && g.pending!.kind == 'own', 'cayó en su propiedad');
    check(g.choose('build') && g.level[3] == 1, 'construye una casa');
    check(g.rentOf(3) == (160 * tRentMult[1]).round(), 'renta con 1 casa');
    check(!g.canBuild(g.ps[1], 3), 'construcción pareja: no otra casa antes que en las demás');
    check(g.canBuild(g.ps[1], 11), 'sí puede construir en las otras del grupo');
    for (final s in [3, 11, 30]) {
      g.level[s] = 4;
    }
    g.ps[1].pos = 3;
    g.pending = null;
    g.phase = 'decide';
    g.ps[1].cash = 5000;
    g.ps[1].pos = 1;
    g.cur = 1;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    check(g.choose('build') && g.level[3] == 5, 'construye hotel');
    check(g.rentOf(3) == (160 * 15).round(), 'renta de hotel');
    check(g.netWorth(g.ps[1]) > 0, 'patrimonio con hotel');

    // Hipoteca: sin renta mientras tanto
    g = fresh();
    giveTo(g, 0, 19);
    g.ps[0].pos = 17;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    final c0 = g.ps[0].cash;
    check(g.choose('pledge') && g.mortgaged.contains(19), 'hipotecar');
    check(g.ps[0].cash > c0 && g.rentOf(19) == 0, 'hipoteca da dinero y quita la renta');
    g.ps[0].pos = 17;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    check(g.choose('unpledge') && !g.mortgaged.contains(19), 'deshipotecar');

    // Cárcel: ve a la cárcel, y se sale pagando o con dobles
    g = fresh();
    g.ps[0].pos = 25;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    g.move('a');
    check(g.ps[0].pos == 9 && g.ps[0].jail == 3, 'va a la cárcel');
    g.phase = 'roll';
    g.cur = 0;
    final cj = g.ps[0].cash;
    check(g.payJail() && g.ps[0].jail == 0 && g.ps[0].cash == cj - tJailFee && g.pot >= tJailFee, 'pagar fianza');
    g.ps[0].jail = 3;
    var turns = 0;
    while (g.ps[0].jail > 0 && turns++ < 5) {
      g.phase = 'roll';
      g.cur = 0;
      g.roll();
      if (g.phase == 'move') break;
    }
    check(g.ps[0].jail == 0 && turns <= 3, 'se sale de la cárcel en máximo 3 intentos ($turns)');

    // Quiebra por renta: las propiedades pasan al acreedor
    g = fresh();
    giveTo(g, 1, 30);
    g.level[30] = 5;
    g.ps[0].cash = 0;
    g.ps[0].loans.add(TLoan(5900, 0.02, 'banco'));
    g.ps[0].pos = 28;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    check(g.ps[0].bankrupt >= 1, 'quiebra por renta impagable');
    check(g.owner.values.every((v) => v == 1) || g.owner.isEmpty || g.ps[1].props.contains(30), 'el acreedor conserva sus bienes');
  }

  // --- Partidas completas solo con robots
  var jobs = 0, owners = 0, ended = 0, bankr = 0, freedoms = 0, loansTaken = 0;
  final nets = <int>[];
  for (var seed = 1; seed <= 150; seed++) {
    final n = 2 + seed % 3;
    final rounds = [25, 40, 60][seed % 3];
    final g = TGame([
      for (var i = 0; i < n; i++)
        TPlayer('B${i + 1}', bot: true, style: const ['equilibrado', 'ahorrador', 'arriesgado'][i % 3]),
    ], rounds: rounds, seed: seed);
    var guard = 0;
    while (!g.over && guard++ < 400) {
      g.runBots();
      if (g.round % 5 == 0) invariants(g, 'bots seed $seed');
    }
    check(g.over, 'seed $seed: la partida debe terminar');
    invariants(g, 'bots seed $seed final');
    ended++;
    for (final p in g.ps) {
      if (p.employed) jobs++;
      if (p.props.isNotEmpty || p.biz.isNotEmpty) owners++;
      bankr += p.bankrupt;
      if (p.loans.isNotEmpty || p.credit != 600) loansTaken++;
      nets.add(g.netWorth(p));
    }
    if (g.freedom != null) freedoms++;
    check(g.standings().length == n, 'clasificación');
    check(g.awards().length >= n - 0, 'premios para todos (${g.awards().length}/$n)');
  }
  nets.sort();
  final med = nets[nets.length ~/ 2];
  stdout.writeln('Tablero: $ended partidas · empleados al final $jobs · con activos $owners · quiebras $bankr · libertad $freedoms · con deudas/crédito $loansTaken · mediana patrimonio $med · mín ${nets.first} · máx ${nets.last}');
  check(jobs > 100, 'los robots deben conseguir empleo');
  check(owners > 100, 'los robots deben comprar activos');
  check(med > 500 && med < 200000, 'mediana de patrimonio razonable ($med)');
  check(bankr < ended, 'las quiebras deben ser poco frecuentes ($bankr)');

  // --- Humano con política simple + repetición de las acciones registradas
  for (var seed = 1; seed <= 25; seed++) {
    final a = mk(seed, n: 3, humans: 1, rounds: 25);
    final acts = <String>[];
    var guard = 0;
    while (!a.over && guard++ < 400) {
      a.runBots();
      if (a.over) break;
      a.journal.clear();
      humanTurn(a);
      acts.addAll(a.journal);
      a.journal.clear();
    }
    invariants(a, 'humano seed $seed');
    final b = mk(seed, n: 3, humans: 1, rounds: 25);
    b.runBots();
    var bad = 0;
    for (final act in acts) {
      if (!b.apply(act)) bad++;
      if (act == 'end' || act == 'r') b.runBots();
    }
    check(bad == 0, 'seed $seed: acciones no repetibles ($bad)');
    check(a.over == b.over && a.round == b.round, 'seed $seed: repetición debe terminar igual');
    for (var i = 0; i < 3; i++) {
      check(a.netWorth(a.ps[i]) == b.netWorth(b.ps[i]), 'seed $seed: patrimonio distinto jugador $i');
      check(a.ps[i].cash == b.ps[i].cash && a.ps[i].pos == b.ps[i].pos, 'seed $seed: efectivo/posición distintos $i');
    }
  }

  // --- Determinismo
  {
    final x = mk(5, rounds: 25), y = mk(5, rounds: 25);
    while (!x.over) {
      x.runBots();
    }
    while (!y.over) {
      y.runBots();
    }
    check(x.netWorth(x.ps[0]) == y.netWorth(y.ps[0]), 'determinismo');
  }

  if (fails == 0) {
    stdout.writeln('Tablero: todas las pruebas pasaron.');
  } else {
    stdout.writeln('Tablero: $fails fallos.');
    exit(1);
  }
}

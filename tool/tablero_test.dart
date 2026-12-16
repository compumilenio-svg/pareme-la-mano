// Pruebas de "Magnate" (tablero con dados, Ecuador/USD).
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
    check(p.poliza >= 0, '$tag: póliza negativa');
    check(p.skip >= 0 && p.skip <= 2, '$tag: turnos perdidos fuera de rango');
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

  // --- Elegir rol y crédito inicial
  {
    final g = mk(1, n: 2, humans: 2);
    check(!g.chooseRole('xx'), 'rol inválido se rechaza');
    check(!g.chooseRole('emp', 2000), 'el empleado no puede pedir más de \$1.500');
    check(!g.chooseRole('ent', 5001), 'el emprendedor no puede pedir más de \$5.000');
    check(g.chooseRole('ent', 2500), 'elegir emprendedor con microcrédito');
    check(g.me.role == '' && g.cur == 1, 'pasa al siguiente jugador');
    check(g.chooseRole('emp', 0), 'elegir empleado sin crédito');
    check(g.ps[0].role == 'ent' && g.ps[0].cash == 2500 && g.ps[0].debt == 2500 && !g.ps[0].employed, 'emprendedor: microcrédito, sin sueldo');
    check(g.ps[0].loans.first.rate > 0.0083 && g.ps[0].loans.first.rate < 0.0084, 'microcrédito 10% anual');
    check(g.ps[1].role == 'emp' && g.ps[1].employed && g.ps[1].cash == 0 && g.ps[1].debt == 0, 'empleado: trabajo, \$0 y sin deuda');
    check(g.phase == 'roll', 'empieza el juego');
    final h = mk(1, n: 2, humans: 2);
    for (final a in g.journal) {
      h.apply(a);
    }
    check(h.ps[0].role == 'ent' && h.ps[1].role == 'emp' && h.ps[0].cash == 2500, 'el diario reproduce roles y crédito');
    final e = mk(1, n: 1, humans: 1);
    check(e.chooseRole('emp', 1500) && e.ps[0].cash == 1500 && e.ps[0].loans.first.rate > 0.0133 && e.ps[0].loans.first.rate < 0.0134, 'crédito de consumo 16% anual');
  }

  // --- Inicio sin dinero (robots eligen rol y crédito)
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
      check(p.cash == p.debt, 'el dinero inicial viene del crédito');
      if (p.role == 'emp') {
        check(p.employed && p.debt <= 1500, 'empleado: con trabajo y crédito ≤ 1.500');
      } else {
        check(!p.employed && p.debt <= 5000, 'emprendedor: crédito ≤ 5.000');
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
      g.chooseRole('emp', 0);
      g.chooseRole('ent', 0);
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

    // Cárcel con reverso por rol: el empleado paga multa y pierde 2 turnos
    g = fresh();
    g.ps[0].pos = 25;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    final cj = g.ps[0].cash;
    g.move('a');
    check(g.ps[0].pos == 9 && g.ps[0].skip == 2, 'el empleado va a la cárcel y pierde 2 turnos');
    check(g.pending != null && g.pending!.kind == 'jailemp', 'tarjeta de detención del empleado');
    check(g.ps[0].cash == cj - 250 - 120, 'multa \$250 + abogado \$120 (${g.ps[0].cash})');
    check(g.ps[0].suspend == 2, 'suspensión de sueldo por 2 meses');
    g.choose('end');
    var lost = 0;
    for (var k = 0; k < 2; k++) {
      g.phase = 'roll';
      g.cur = 0;
      g.roll();
      if (g.ps[0].skip < 2 - k) lost++;
    }
    check(lost == 2 && g.ps[0].skip == 0, 'pierde exactamente 2 turnos');

    // El emprendedor elige: fianza \$600 o cumplir (multa 20% del patrimonio)
    g = fresh();
    g.cur = 1;
    g.ps[1].pos = 25;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    final ce = g.ps[1].cash;
    g.move('a');
    check(g.pending != null && g.pending!.kind == 'jailent', 'tarjeta de detención del emprendedor');
    check(g.choose('jbail') && g.ps[1].cash == ce - tBail && g.ps[1].skip == 0, 'fianza: sale de inmediato');
    g = fresh();
    g.cur = 1;
    g.ps[1].pos = 25;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    g.move('a');
    final nwBefore = g.netWorth(g.ps[1]);
    final cashBefore = g.ps[1].cash;
    g.choose('end');
    check(g.ps[1].skip == 2 && g.ps[1].cash == cashBefore - (nwBefore * 0.2).round(), 'cumplir: multa del 20% del patrimonio y 2 turnos');

    // Mall: smartphone da estatus; negocios VIP lo exigen
    g = fresh();
    g.ps[0].pos = 31;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    g.move('a');
    check(g.pending != null && g.pending!.kind == 'mall', 'catálogo del centro comercial');
    final cm = g.ps[0].cash;
    check(g.choose('mall_phone') && g.ps[0].phone && g.ps[0].status == 1 && g.ps[0].cash == cm - tPhonePrice, 'compra de smartphone');
    check(!g.ps[0].hasHome, 'sin vivienda propia todavía');
    g.ps[0].pos = 28;
    g.cur = 0;
    g.d1 = 1;
    g.phase = 'move';
    g.move('a'); // casilla 29: Agencia de Marketing (VIP 1)
    check(g.pending != null && g.pending!.kind == 'buy' && g.pending!.opts.firstWhere((o) => o.id == 'buy').enabled, 'con estatus 1 se puede comprar la Agencia (VIP)');
    g.choose('end');
    g.ps[0].pos = 30;
    g.cur = 0;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a'); // casilla 32: Franquicia (VIP 2)
    check(g.pending != null && !g.pending!.opts.firstWhere((o) => o.id == 'buy').enabled, 'con estatus 1 NO se puede comprar la Franquicia (VIP 2)');
    g.choose('end');
    // Departamento financiado: vivienda propia sin arriendo
    g.ps[0].cash = 20000;
    g.ps[0].pos = 31;
    g.cur = 0;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    final dc = g.ps[0].cash;
    check(g.choose('mall_depf') && g.ps[0].depto && g.ps[0].homeFirst == 1 && g.ps[0].hasHome, 'departamento financiado = vivienda propia');
    check(g.ps[0].cash == dc - (tDepto * 0.2).round() && g.ps[0].debt >= tDepto * 0.8 - 1, 'entrada del 20% y deuda del 80%');
    check(g.ps[0].status == 3, 'estatus 1 (teléfono) + 2 (departamento)');

    // Dado de mercado en la bolsa: +50% o -40%
    g = fresh();
    g.ps[0].pos = 10;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    final px0 = g.stockPx;
    g.move('a');
    final ratio = g.stockPx / px0;
    check((ratio - 1.5).abs() < 0.001 || (ratio - 0.6).abs() < 0.001, 'dado de mercado: +50% o -40% (x$ratio)');

    // Publicidad: redes duplica y radio/TV triplica el cobro
    g = fresh();
    giveTo(g, 0, 6);
    g.ps[0].pos = 4;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    g.move('a');
    check(g.pending != null && g.pending!.kind == 'own', 'cayó en su negocio');
    check(g.rentOf(6) == 70, 'renta base de la tienda');
    check(g.choose('ads1') && g.rentOf(6) == 140, 'redes sociales duplican el cobro');
    g.ps[0].pos = 4;
    g.phase = 'move';
    g.cur = 0;
    g.d1 = 2;
    g.move('a');
    check(g.choose('ads2') && g.rentOf(6) == 210, 'radio/TV triplica el cobro');

    // Fin de mes: el empleado paga IESS 9,45%
    g = fresh();
    g.ps[0].pos = 34;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    final cs = g.ps[0].cash;
    g.move('a');
    check(g.ps[0].cash == cs + (tSalary - (tSalary * tIess).round()), 'sueldo \$470 menos IESS (${g.ps[0].cash - cs})');

    // Despido / Quiebra según el rol
    g = fresh();
    giveTo(g, 1, 6);
    g.ps[0].pos = 19;
    g.d1 = 2;
    g.d2 = 0;
    g.phase = 'move';
    g.move('a');
    check(!g.ps[0].employed && g.pending != null && g.pending!.kind == 'crisis', 'el empleado es despedido');
    g.choose('end');
    g.cur = 1;
    g.ps[1].pos = 19;
    g.d1 = 2;
    g.phase = 'move';
    g.move('a');
    check(g.ps[1].biz.isEmpty && !g.owner.containsKey(6) && g.pending != null && g.pending!.kind == 'crisis', 'el negocio del emprendedor quiebra');
    g.choose('end');

    // Contador tributario: reduce el impuesto a la mitad
    g = fresh();
    g.ps[0].taxBase = 2000;
    final d0 = g.taxDue(g.ps[0]);
    g.ps[0].accountant = true;
    check(g.taxDue(g.ps[0]) == (d0 / 2).round(), 'el contador reduce el impuesto a la mitad');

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

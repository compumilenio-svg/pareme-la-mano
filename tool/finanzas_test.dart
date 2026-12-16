// Pruebas de "Imperio de Negocios" (educación financiera).
import 'dart:io';
import '../lib/finanzas/engine.dart';

int fails = 0;
void check(bool ok, String what) {
  if (!ok) {
    fails++;
    stdout.writeln('FALLÓ: $what');
  }
}

Finanzas newGame({int n = 3, int len = 24, bool coop = false, int seed = 1, bool allBots = true}) {
  const styles = ['equilibrado', 'ahorrador', 'arriesgado', 'equilibrado'];
  final ps = <Player>[
    for (var i = 0; i < n; i++) Player('J${i + 1}', bot: allBots || i > 0, style: styles[i % 4]),
  ];
  return Finanzas(ps, length: len, coop: coop, seed: seed);
}

void playAll(Finanzas g) {
  var guard = 0;
  while (!g.over && guard++ < 5000) {
    g.runBots();
    if (!g.over && !g.me.bot) g.endTurn();
  }
}

void main() {
  // --- Catálogos coherentes
  for (final b in bizTypes) {
    check(b.cost > 0 && b.base > b.fixed, 'negocio ${b.id}: debe dar ganancia base');
    check(b.perStaff > wageAmt, 'negocio ${b.id}: un empleado debe rendir más que su sueldo');
  }
  check(gEvents.length >= 18, 'faltan eventos');
  for (final id in ['calma', 'bull', 'crash', 'pandemia', 'inflacion', 'incendio']) {
    check(gEvents.any((e) => e.id == id), 'falta evento $id');
  }
  for (final e in gEvents) {
    check(e.lesson.length > 20 && e.desc.length > 10, 'evento ${e.id}: texto incompleto');
  }
  check(glossaryTerms.every((t) => t.contains('|')), 'glosario mal formado');

  // --- Calendario: siempre hay caída de bolsa y pandemia
  for (final len in [12, 24, 36]) {
    for (var seed = 1; seed <= 30; seed++) {
      final g = newGame(len: len, seed: seed);
      check(g.sched.values.contains('crash'), 'len $len seed $seed: sin crash');
      check(g.sched.values.contains('pandemia'), 'len $len seed $seed: sin pandemia');
      check(g.sched.keys.every((m) => m >= 1 && m <= len), 'len $len seed $seed: mes fuera de rango');
    }
  }

  // --- Partidas completas de robots: invariantes
  var finished = 0, positive = 0, total = 0, bankrupts = 0, jails = 0, audits = 0, maxNet = 0;
  final nets = <int>[];
  for (final len in [12, 24, 36]) {
    for (var seed = 1; seed <= 40; seed++) {
      final g = newGame(n: 4, len: len, seed: seed, coop: seed % 2 == 0);
      playAll(g);
      check(g.over, 'len $len seed $seed: no terminó');
      if (g.over) finished++;
      for (final p in g.ps) {
        total++;
        final nw = g.netWorth(p);
        check(p.cash >= 0, 'len $len seed $seed ${p.name}: efectivo negativo ${p.cash}');
        check(p.savings >= 0 && p.goods >= 0 && p.props >= 0, 'valores negativos');
        check(p.history.length == len + 1, 'historial ${p.history.length} != ${len + 1}');
        check(p.credit >= 300 && p.credit <= 850, 'puntaje fuera de rango ${p.credit}');
        check(p.biz.length <= 4, 'más de 4 negocios');
        for (final l in p.loans) {
          check(l.principal > 0, 'préstamo en cero sin borrar');
        }
        if (nw > 0) positive++;
        bankrupts += p.bankrupt;
        jails += p.jailEver;
        if (p.evadedEver > 0) audits++;
        if (len == 24) nets.add(nw);
        if (nw > maxNet) maxNet = nw;
      }
      final aw = g.awards();
      for (var i = 0; i < g.ps.length; i++) {
        check(aw.any((a) => a.player == i), 'len $len seed $seed: el jugador $i no tiene premio');
      }
      check(g.winner >= 0 && g.winner < g.ps.length, 'ganador inválido');
    }
  }
  check(finished == 120, 'no terminaron todas las partidas: $finished');
  check(positive * 10 >= total * 7, 'demasiados jugadores terminan en negativo: $positive/$total');
  check(maxNet < 3000000, 'patrimonio absurdo: $maxNet');
  nets.sort();
  final median = nets[nets.length ~/ 2];
  stdout.writeln('Robots (24 meses): mediana de patrimonio $median, máx $maxNet, '
      'quiebras $bankrupts, cárceles $jails, evasores $audits, positivos $positive/$total');
  check(median > 2000, 'los robots casi no progresan (mediana $median)');
  check(median < 1000000, 'los robots se enriquecen demasiado (mediana $median)');

  // --- Determinismo
  final a = newGame(seed: 7);
  final b = newGame(seed: 7);
  playAll(a);
  playAll(b);
  check(a.ps.map((p) => a.netWorth(p)).join(',') == b.ps.map((p) => b.netWorth(p)).join(','),
      'misma semilla debe dar el mismo resultado');

  // --- Acciones humanas
  {
    final g = newGame(n: 2, allBots: false, seed: 3);
    check(!g.me.bot, 'el primero debe ser humano');
    check(g.actions == actionsPerMonth, 'acciones iniciales');
    final cash0 = g.me.cash;
    final r = g.takeGig();
    check(r.ok && g.me.cash > cash0, 'trabajo extra debe dar dinero');
    check(!g.takeGig().ok, 'solo un trabajo extra por mes');
    check(g.actions == actionsPerMonth - 1, 'trabajo extra gasta 1 acción');
    // sin dinero para un negocio
    check(!g.buyBiz('restaurante').ok, 'no se puede comprar sin dinero');
    check(bizTypes.isNotEmpty, 'catálogo');
    // ahorro
    check(g.deposit(500).ok && g.me.savings == 500, 'depósito');
    check(!g.deposit(999999).ok, 'depósito mayor al efectivo');
    check(g.withdraw(200).ok && g.me.savings == 300, 'retiro');
    // seguros
    check(g.toggleIns('salud').ok && g.me.ins.contains('salud'), 'contratar seguro');
    check(g.toggleIns('salud').ok && !g.me.ins.contains('salud'), 'cancelar seguro');
    // préstamo con límite
    final lim = g.creditLimit(g.me);
    check(lim > 0, 'debe haber límite de crédito');
    check(!g.borrow(lim + 100).ok, 'préstamo sobre el límite');
    check(g.borrow(1000).ok && g.debtTotal(g.me) == 1000, 'préstamo');
    check(g.actions == 0, 'préstamo gasta acción');
    check(!g.takeGig().ok, 'sin acciones no se puede actuar');
    final r2 = g.repay(0, 400);
    check(r2.ok && g.debtTotal(g.me) == 600, 'pago de deuda (gratis)');
    // turno del 2º humano
    check(!g.endTurn(), 'terminar turno del 1º no resuelve el mes');
    check(g.cur == 1 && g.actions == actionsPerMonth, 'turno del 2º');
    check(g.endTurn(), 'terminar turno del último resuelve el mes');
    check(g.month == 2, 'avanza el mes');
    check(g.lastEvent != null, 'hay evento del mes');
    check(g.me.report.isNotEmpty, 'hay reporte del mes');
  }

  // --- Negocios, contratar y rentabilidad
  {
    final g = newGame(n: 1, allBots: false, seed: 5);
    g.me.cash = 20000;
    check(g.buyBiz('tienda', name: '  Tienda Doña Rosa  ').ok, 'abrir tienda');
    check(g.me.biz[0].name == 'Tienda Doña Rosa', 'el negocio lleva el nombre elegido');
    check(g.hire(0).ok, 'contratar');
    check(g.me.biz[0].staff == 1, 'empleado contratado');
    check(g.bizNetEstimate(g.me, g.me.biz[0]) > 0, 'una tienda con 1 empleado debería dar ganancia estimada');
    g.actions = 1;
    check(g.fire(0).ok && g.me.biz[0].staff == 0, 'despedir cuesta indemnización');
  }

  // --- Bolsa: comprar y vender cobra comisión
  {
    final g = newGame(n: 1, allBots: false, seed: 6);
    g.me.cash = 5000;
    final before = g.me.cash;
    check(g.buyStock('IDX', 10).ok, 'comprar acciones');
    check(g.me.hold['IDX'] == 10, 'acciones en cartera');
    check(g.sellStock('IDX', 10).ok, 'vender acciones');
    check(g.me.cash < before, 'comprar y vender el mismo día pierde por comisión');
    check(!g.sellStock('IDX', 1).ok, 'no se puede vender lo que no se tiene');
  }

  // --- Importación: llega en 2 meses
  {
    final g = newGame(n: 1, allBots: false, seed: 8);
    g.me.cash = 9000;
    check(g.importPrice() < g.localPrice(), 'importar es más barato que comprar local');
    check(g.importGoods(50).ok, 'importar');
    check(g.me.goods == 0 && g.me.transit.isNotEmpty, 'la mercadería está en camino');
    g.endTurn();
    g.endTurn();
    // mes 2 -> 3: llega
    var guard = 0;
    while (g.me.transit.isNotEmpty && guard++ < 6) {
      g.endTurn();
    }
    check(g.me.goods == 50, 'llegaron las 50 unidades (${g.me.goods})');
  }

  // --- Propiedades con hipoteca
  {
    final g = newGame(n: 1, allBots: false, seed: 9);
    g.me.cash = 5000;
    check(g.buyProp().ok, 'comprar departamento con hipoteca');
    check(g.me.props == 1 && g.me.loans.any((l) => l.kind == 'hipoteca'), 'hipoteca creada');
    check(g.netWorth(g.me) > 0, 'patrimonio positivo');
  }

  // --- Gastos personales, vivienda, auto y gustos
  {
    final g = newGame(n: 1, allBots: false, seed: 13);
    check(g.expenseTotal(g.me) == livingAmt, 'gastos base = ${g.expenseTotal(g.me)}');
    check(g.expenseItems(g.me).length >= 5, 'gastos detallados');
    check(g.expenseItems(g.me).any((e) => e.label.startsWith('Arriendo')), 'se paga arriendo');
    g.me.cash = 60000;
    g.actions = 2;
    check(g.buyProp(kind: 'casa', live: true).ok, 'comprar casa para vivir');
    check(!g.expenseItems(g.me).any((e) => e.label.startsWith('Arriendo')), 'viviendo en casa propia no hay arriendo');
    check(g.expenseTotal(g.me) < livingAmt, 'vivir en casa propia baja los gastos');
    check(g.rentIncome(g.me) == 0, 'la casa donde vives no da renta');
    check(g.toggleLive(0).ok && g.rentIncome(g.me) > 0, 'al rentarla da renta');
    g.actions = 2;
    check(g.buyCar().ok && g.me.carValue == carPrice, 'comprar auto');
    check(g.expenseItems(g.me).any((e) => e.label.startsWith('Auto')), 'el auto genera gastos');
    check(!g.buyCar().ok, 'solo un auto');
    g.actions = 2;
    final w0 = g.me.cash;
    check(g.buyWant('ropa').ok && g.me.cash == w0 - 150 && g.me.joy >= 4, 'comprar ropa');
    check(g.netWorth(g.me) > 0, 'patrimonio positivo');
    g.endTurn();
    check(g.me.carValue < carPrice, 'el auto pierde valor');
    g.actions = 2;
    check(g.sellCar().ok && g.me.carValue == 0, 'vender auto');
    check(g.sellProp(0).ok && g.me.estates.isEmpty, 'vender casa');
    // auto financiado
    final g2 = newGame(n: 1, allBots: false, seed: 14);
    g2.me.cash = 3000;
    check(g2.buyCar(finance: true).ok && g2.me.loans.any((l) => l.kind == 'auto'), 'auto financiado');
  }

  // --- Impuestos: evadir tiene riesgo; muchos intentos producen auditorías
  {
    var audited = 0, jailed = 0;
    for (var seed = 1; seed <= 200; seed++) {
      final g = newGame(n: 1, allBots: false, len: 12, seed: seed);
      final p = g.me;
      p.cash = 50000;
      p.taxBase = 6000;
      // llegar a un mes de impuestos
      while (!g.taxMonth) {
        g.endTurn();
      }
      p.taxBase = 6000;
      g.setTax(false);
      g.endTurn();
      if (p.fines > 0 || p.credit < 560) audited++;
      if (p.jailEver > 0) jailed++;
    }
    check(audited > 20 && audited < 120, 'frecuencia de auditorías rara: $audited/200');
    check(jailed > 0, 'evadir mucho debe llevar a la cárcel alguna vez');
  }

  // --- Quiebra
  {
    final g = newGame(n: 1, allBots: false, seed: 11);
    g.me.loans.add(Loan(200000, 0.02, 'banco'));
    g.endTurn();
    check(g.me.bankrupt == 1, 'debe quebrar con una deuda gigante');
    check(g.me.cash >= 0 && g.me.loans.isEmpty, 'tras la quiebra no quedan deudas');
    check(g.me.credit == 300 || g.me.credit >= 300, 'puntaje tras quiebra');
    check(g.creditLimit(g.me) == 0, 'sin crédito tras la quiebra');
    check(!g.borrow(500).ok, 'nadie presta tras la quiebra');
  }

  // --- Cooperativo
  {
    final g = newGame(n: 3, coop: true, allBots: false, seed: 12);
    final c1 = g.ps[1].cash;
    check(g.giveTo(1, 300).ok && g.ps[1].cash == c1 + 300, 'regalo al equipo');
    final g2 = newGame(n: 2, coop: false, allBots: false, seed: 12);
    check(!g2.giveTo(1, 100).ok, 'regalar solo en cooperativo');
    check(g.teamGoal == 42000, 'meta del equipo');
  }

  // --- En línea: repetir turnos registrados da exactamente el mismo resultado
  {
    Finanzas mk() => Finanzas([
          Player('A'),
          Player('B'),
          Player('Ana', bot: true, style: 'ahorrador'),
        ], length: 12, seed: 77);
    final a = mk();
    final log = <List<String>>[]; // por turno: [slot, acciones...]
    var guard = 0;
    while (!a.over && guard++ < 200) {
      a.runBots();
      if (a.over) break;
      final slot = a.cur;
      a.journal.clear();
      a.takeGig();
      if (slot == 0) a.buyBiz('servicios', name: 'Mi|Negocio');
      a.deposit(100);
      log.add(['$slot', ...a.journal]);
      a.journal.clear();
      a.endTurn();
    }
    final b = mk();
    b.runBots();
    for (final t in log) {
      check(b.cur == int.parse(t[0]), 'replay: turno del jugador correcto');
      for (final act in t.skip(1)) {
        b.apply(act);
      }
      b.journal.clear();
      b.endTurn();
      b.runBots();
    }
    check(a.over && b.over, 'replay: ambos terminan');
    for (var i = 0; i < 3; i++) {
      check(a.netWorth(a.ps[i]) == b.netWorth(b.ps[i]), 'replay: patrimonio igual jugador $i');
      check(a.ps[i].cash == b.ps[i].cash, 'replay: efectivo igual jugador $i');
    }
    check(log.any((t) => t.skip(1).isNotEmpty), 'replay: se registraron acciones');
  }

  if (fails == 0) {
    stdout.writeln('Finanzas: todas las pruebas pasaron.');
  } else {
    stdout.writeln('Finanzas: $fails fallos.');
    exit(1);
  }
}

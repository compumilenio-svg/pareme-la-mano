// Pruebas de "Vida" (simulador de libertad financiera, Ecuador/USD).
import 'dart:convert';
import 'dart:io';
import '../lib/vida/engine.dart';

int fails = 0;
void check(bool ok, String what) {
  if (!ok) {
    fails++;
    stdout.writeln('FALLÓ: $what');
  }
}

bool finite(double x) => !x.isNaN && !x.isInfinite;

void invariants(VGame g, String tag) {
  for (final p in g.ps) {
    check(finite(p.cash) && finite(p.savings) && finite(p.invest), '$tag: dinero no finito');
    check(p.cash >= -0.01, '$tag: efectivo negativo ${p.cash}');
    check(p.savings >= -0.01 && p.invest >= -0.01, '$tag: ahorro/inversión negativos');
    check(p.age >= vStartAge && p.age <= vEndAge, '$tag: edad fuera de rango ${p.age}');
    check(p.health >= 0 && p.health <= 100 && p.happy >= 0 && p.happy <= 100, '$tag: salud/ánimo fuera de rango');
    check(p.bond >= 0 && p.bond <= 100, '$tag: vínculo fuera de rango');
    for (final l in p.loans) {
      check(l.principal > 0 && finite(l.principal), '$tag: deuda no positiva');
    }
    check(finite(g.netWorth(p)), '$tag: patrimonio no finito');
    check(p.level >= 0 && p.level <= 4 && p.edu >= 0 && p.edu <= 2, '$tag: nivel/estudios fuera de rango');
    if (!p.partner) check(!p.married, '$tag: casado sin pareja');
  }
}

VGame mk(int seed, {List<VSetup>? setups}) => VGame(
    seed,
    setups ??
        const [
          VSetup('Ana', '🙂'),
          VSetup('Beto', '😎', bot: true, style: 'ahorrador'),
        ]);

void main() {
  // --- Formato de dinero
  check(vMoney(1234567) == '\$1.234.567', 'formato de dinero');
  check(vMoney(-755) == '-\$755', 'dinero negativo');

  // --- Empezar a otra edad
  final ga = VGame(11, const [VSetup('Luis', '😎', age: 35, edu: 2)]);
  final pa = ga.me;
  check(pa.age == 35 && pa.startAge == 35 && pa.edu == 2, 'empieza a los 35 con estudios');
  check(pa.level >= 2, 'a los 35 ya tiene carrera: nivel ${pa.level}');
  check(pa.savings > 500, 'a los 35 tiene algunos ahorros');
  check((ga.pf(pa) - 1).abs() < 1e-9, 'los precios de partida son los de hoy');
  check(ga.netSalary(pa) > ga.netSalary(mk(1).me), 'sueldo mayor que a los 20');
  check(pa.story.isNotEmpty && pa.story.first.contains('35'), 'historia inicial con la edad');
  invariants(ga, 'edad 35');
  var gg = 0;
  while (!ga.over && gg++ < 40) {
    ga.apply('end');
    final e = ga.me.pending;
    if (e != null) ga.apply('e:${e.opts.first.id}');
    ga.apply('next');
  }
  check(ga.over && ga.me.age <= vEndAge, 'termina a los 60 como máximo');
  invariants(ga, 'edad 35 final');
  final gj = VGame(12, const [VSetup('Eva', '🙂', age: 20, edu: 2)]);
  check(gj.me.edu == 0, 'a los 20 no se puede empezar con universidad');

  // --- Estado inicial
  final g0 = mk(1);
  final p0 = g0.me;
  check(g0.phase == 'plan' && !g0.over, 'empieza en planificación');
  check(p0.age == 20 && p0.cash == 0, 'empieza a los 20 sin dinero');
  check(g0.netSalary(p0) > 400 && g0.netSalary(p0) < 450, 'sueldo básico neto ≈ 426');
  check(g0.expenseMonth(p0) > 250 && g0.expenseMonth(p0) < 450, 'gastos iniciales razonables ${g0.expenseMonth(p0)}');
  check(!g0.freedomOk(p0), 'no hay libertad al inicio');

  // --- Acciones: disponibilidad y errores
  check(g0.apply('a:no_existe') != '', 'acción inexistente se rechaza');
  check(g0.apply('a:house:padres') != '', 'no puedes mudarte a donde ya vives');
  check(g0.apply('a:buy:depto') != '', 'sin dinero no se compra vivienda');
  check(g0.apply('a:study_uni') == '', 'iniciar universidad');
  check(g0.me.studyLeft == 4 && g0.me.studying == 'uni', 'estudio activo');
  check(g0.apply('a:train') != '', 'sin dinero no hay curso');
  check(g0.apply('e:x') != '', 'sin evento no se puede elegir');
  check(g0.apply('next') != '', 'no se puede pasar sin terminar el año');

  // --- Un año completo
  final cash0 = g0.me.cash;
  check(g0.apply('end') == '', 'terminar el año');
  check(g0.phase == 'report', 'fase de informe');
  check(g0.me.report.isNotEmpty, 'informe con líneas');
  check(g0.me.age == 21, 'cumples años');
  check(g0.me.cash > cash0 || g0.me.savings > 0 || g0.me.loans.isNotEmpty, 'el año mueve dinero');
  invariants(g0, 'año 1');
  // resolver evento si lo hay
  final ev = g0.me.pending;
  if (ev != null) check(g0.apply('e:${ev.opts.first.id}') == '', 'resolver evento');
  check(g0.me.pending == null, 'evento resuelto');

  // --- Ahorrar y mover dinero
  final g1 = mk(2, setups: const [VSetup('Ana', '🙂')]);
  g1.me.cash = 1000;
  check(g1.apply('a:mv:cash:sav:300') == '', 'ahorrar 300');
  check((g1.me.savings - 300).abs() < 0.01 && (g1.me.cash - 700).abs() < 0.01, 'ahorro movido');
  check(g1.apply('a:mv:cash:inv:all') == '', 'invertir todo');
  check(g1.me.cash < 0.01 && g1.me.invest > 699, 'inversión movida');
  check(g1.apply('a:mv:inv:sav:all') == '', 'pasar a ahorro');
  check(g1.me.invest < 0.01, 'sin inversión');

  // --- Deuda de tarjeta cuando faltan fondos
  final g2 = mk(3, setups: const [VSetup('Ana', '🙂')]);
  g2.me.life = 3;
  g2.me.housing = 'casa';
  g2.apply('end');
  check(g2.me.loans.any((l) => l.kind == 'tarjeta') || g2.me.bankrupt > 0, 'vivir por encima de tus medios genera deuda de tarjeta o insolvencia');
  check(g2.me.bankrupt > 0 || g2.badDebt(g2.me), 'badDebt detecta tarjeta');
  invariants(g2, 'tarjeta');

  // --- Compra de vivienda con hipoteca
  final g3 = mk(4, setups: const [VSetup('Ana', '🙂')]);
  g3.me.edu = 2;
  g3.me.level = 4;
  g3.me.cash = 30000;
  check(g3.apply('a:buy:depto') == '', 'comprar departamento');
  check(g3.me.ownsHome && g3.me.loans.any((l) => l.kind == 'hipoteca'), 'hipoteca creada');
  check(g3.apply('a:house:cuarto') != '', 'con vivienda propia no se alquila');
  g3.apply('end');
  invariants(g3, 'hipoteca');
  final ev3 = g3.me.pending;
  if (ev3 != null) g3.apply('e:${ev3.opts.first.id}');
  g3.apply('next');
  check(g3.apply('a:sell_home') == '' && !g3.me.ownsHome, 'vender vivienda');
  check(!g3.me.loans.any((l) => l.ref == 'home'), 'se paga la hipoteca al vender');

  // --- Estudios: graduarse sube el sueldo base
  final g4 = mk(5, setups: const [VSetup('Ana', '🙂')]);
  g4.apply('a:study_tec');
  var guard = 0;
  while (g4.me.studyLeft > 0 && guard++ < 5) {
    g4.apply('end');
    final e = g4.me.pending;
    if (e != null) g4.apply('e:${e.opts.first.id}');
    g4.apply('next');
  }
  check(g4.me.edu == 1 && g4.me.studyLeft == 0, 'te gradúas del técnico');

  // --- Todos los eventos, con todas las opciones
  for (final id in vEventIds) {
    for (var oi = 0; oi < 4; oi++) {
      final g = mk(100 + oi, setups: const [VSetup('Ana', '🙂')]);
      final p = g.me;
      p.cash = 8000;
      p.savings = 3000;
      p.invest = 2000;
      p.car = 1;
      p.carValue = 5000;
      p.partner = true;
      p.bond = 20;
      p.married = false;
      p.housing = 'depto';
      p.rentals.add(VRental('cuarto', 15000, 100));
      p.loans.add(VLoan('hipoteca', 9000, 0.105, 100, ref: 'r:cuarto'));
      final ev = g.buildEvent(p, id);
      check(ev != null, 'el evento $id debe poder construirse');
      if (ev == null) continue;
      check(ev.opts.isNotEmpty, 'evento $id con opciones');
      if (oi >= ev.opts.length) continue;
      p.pending = ev;
      g.phase = 'report';
      final r = g.apply('e:${ev.opts[oi].id}');
      check(r == '', 'evento $id opción ${ev.opts[oi].id}: $r');
      invariants(g, 'evento $id/${ev.opts[oi].id}');
    }
  }

  // --- Guardar y reanudar reproduce la misma partida
  final gs = mk(7, setups: const [
    VSetup('Ana', '🙂'),
    VSetup('Beto', '😎', bot: true, style: 'arriesgado'),
  ]);
  for (var k = 0; k < 6; k++) {
    if (gs.over) break;
    if (!gs.me.bot) {
      gs.apply('a:mv:cash:sav:all');
      gs.apply('end');
      final e = gs.me.pending;
      if (e != null) gs.apply('e:${e.opts.last.id}');
      gs.apply('next');
    }
  }
  final saved = jsonEncode(gs.toJson());
  final gl = VGame.fromJson(jsonDecode(saved) as Map<String, dynamic>);
  check(gl.journal.length == gs.journal.length, 'el diario se reproduce completo');
  check(gl.ps[0].age == gs.ps[0].age && gl.ps[1].age == gs.ps[1].age, 'misma edad al reanudar');
  check((gl.netWorth(gl.ps[0]) - gs.netWorth(gs.ps[0])).abs() < 0.01, 'mismo patrimonio al reanudar');
  check((gl.netWorth(gl.ps[1]) - gs.netWorth(gs.ps[1])).abs() < 0.01, 'mismo patrimonio del robot al reanudar');
  check(gl.cur == gs.cur && gl.phase == gs.phase, 'mismo turno al reanudar');

  // --- Partidas completas solo con robots
  var insolv = 0, ended = 0, freedoms = 0, cards = 0, partners = 0, homeOwners = 0, landlords = 0, bizOwners = 0;
  final freeAge = <int>[];
  final nets = <double>[];
  final byStyle = <String, List<int>>{'equilibrado': [0, 0], 'ahorrador': [0, 0], 'arriesgado': [0, 0]};
  for (var seed = 1; seed <= 150; seed++) {
    final n = 1 + seed % 4;
    final g = VGame(seed, [
      for (var i = 0; i < n; i++)
        VSetup('B${i + 1}', '🤖',
            bot: true,
            style: const ['equilibrado', 'ahorrador', 'arriesgado'][(i + seed) % 3],
            age: 20 + (seed * 7 + i * 5) % 31,
            edu: (seed + i) % 3),
    ]);
    var guard = 0;
    while (!g.over && guard++ < 100) {
      g.runBots();
    }
    check(g.over, 'seed $seed: la partida debe terminar');
    invariants(g, 'bots seed $seed');
    ended++;
    for (final p in g.ps) {
      check(p.done, 'seed $seed: todos terminan');
      nets.add(g.netWorth(p));
      byStyle[p.style]![1]++;
      if (p.freedomAge != null) {
        freedoms++;
        freeAge.add(p.freedomAge!);
        byStyle[p.style]![0]++;
      }
      if (p.bankrupt > 0) insolv++;
      if (p.cardCount > 0) cards++;
      if (p.partner) partners++;
      if (p.ownsHome) homeOwners++;
      if (p.rentals.isNotEmpty) landlords++;
      if (p.bizCap > 0) bizOwners++;
    }
    check(g.standings().length == n, 'clasificación');
    // el diario reproduce la partida
    if (seed % 10 == 0) {
      final r = VGame.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
      check(r.over, 'seed $seed: reanudar una partida terminada');
      for (var i = 0; i < n; i++) {
        check((r.netWorth(r.ps[i]) - g.netWorth(g.ps[i])).abs() < 0.01, 'seed $seed: la repetición da el mismo patrimonio');
      }
    }
  }
  nets.sort();
  freeAge.sort();
  final med = nets[nets.length ~/ 2];
  stdout.writeln('Vida: $ended partidas · jugadores ${nets.length} · libertad $freedoms'
      ' (equilibrado ${byStyle['equilibrado']![0]}/${byStyle['equilibrado']![1]}, ahorrador ${byStyle['ahorrador']![0]}/${byStyle['ahorrador']![1]}, arriesgado ${byStyle['arriesgado']![0]}/${byStyle['arriesgado']![1]})'
      ' · edad mediana de libertad ${freeAge.isEmpty ? '-' : freeAge[freeAge.length ~/ 2]}'
      ' · insolventes $insolv · con tarjeta $cards · con pareja $partners · dueños de vivienda $homeOwners · con rentas $landlords · con negocio $bizOwners'
      ' · mediana patrimonio ${med.round()} · mín ${nets.first.round()} · máx ${nets.last.round()}');
  check(nets.first > -600000, 'las deudas no pueden crecer sin límite (mín ${nets.first.round()})');
  check(freedoms >= 1, 'al menos alguien debe lograr la libertad financiera');
  check(freedoms < nets.length * 0.8, 'la libertad financiera no puede ser casi automática');

  if (fails > 0) {
    stdout.writeln('Vida: $fails pruebas fallaron.');
    exit(1);
  }
  stdout.writeln('Vida: todas las pruebas pasaron.');
}

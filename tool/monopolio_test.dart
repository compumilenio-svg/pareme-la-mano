// Pruebas del motor de "Dueños de Ecuador" (solo Dart, sin Flutter).
import 'dart:math';
import '../lib/monopolio/engine.dart';

int fails = 0;
void check(bool ok, String msg) {
  if (!ok) {
    fails++;
    print('FALLÓ: $msg');
  }
}

void invariants(MGame g, String tag) {
  var h = 0, ho = 0;
  for (final e in g.houses.entries) {
    if (e.value == 5) {
      ho++;
    } else {
      h += e.value;
    }
  }
  check(h + g.housesLeft == mHousesTotal, '$tag casas: $h + ${g.housesLeft}');
  check(ho + g.hotelsLeft == mHotelsTotal, '$tag hoteles: $ho + ${g.hotelsLeft}');
  for (var i = 0; i < g.ps.length; i++) {
    final p = g.ps[i];
    if (p.alive) {
      check(p.cash >= 0, '$tag efectivo negativo ${p.name}: ${p.cash}');
      check(p.pos >= 0 && p.pos < 40, '$tag posición');
    } else {
      check(g.propsOf(i).isEmpty, '$tag quebrado con propiedades');
    }
  }
  for (final e in g.owner.entries) {
    check(g.ps[e.value].alive, '$tag dueño muerto en ${e.key}');
  }
  for (final e in g.houses.entries) {
    if (e.value > 0) {
      final s = mSquares[e.key];
      check(g.ownsGroup(g.owner[e.key] ?? -1, s.group), '$tag casas sin color completo ${s.name}');
      check(!g.mort.contains(e.key), '$tag casas en hipotecada');
    }
  }
}

void main() {
  // Tablero
  check(mSquares.length == 40, '40 casillas');
  var price = 0;
  for (final s in mSquares) {
    if (s.kind == 'prop') {
      check(s.rent.length == 6 && s.hc > 0, 'datos ${s.name}');
    }
    price += s.price;
  }
  check(mGroup('marron').length == 2 && mGroup('azul').length == 2, 'grupos extremos');
  check(mGroup('trans').length == 4 && mGroup('util').length == 2, 'transportes y servicios');
  check(mSquares.where((s) => s.kind == 'prop').length == 22, '22 propiedades');
  check(mSquares[30].kind == 'gojail' && mSquares[10].kind == 'jail' && mSquares[20].kind == 'park', 'esquinas');

  // Unitarias
  final g0 = MGame(7, const [MSetup('A', '🚗'), MSetup('B', '🎩')]);
  check(g0.apply('end').isNotEmpty, 'no se termina el turno antes de tirar');
  check(g0.apply('buy').isNotEmpty, 'no se compra sin estar en una casilla libre');
  check(g0.apply('b:1').isNotEmpty, 'no se construye sin propiedades');
  check(g0.apply('zzz').isNotEmpty, 'comando desconocido');
  check(g0.apply('roll').isEmpty, 'tirar');
  check(g0.apply('roll').isNotEmpty, 'no se tira dos veces');

  // Guardado / reanudado
  for (var seed = 1; seed <= 20; seed++) {
    final g = MGame(seed, const [MSetup('A', '🚗', bot: true), MSetup('B', '🎩', bot: true, style: 'agresivo'), MSetup('C', '🐕', bot: true, style: 'prudente')], maxRounds: 30);
    g.runBots();
    final j = g.toJson();
    final r = MGame.fromJson(j);
    check(r.over == g.over, 'replay over seed $seed');
    check(r.round == g.round, 'replay round seed $seed');
    for (var i = 0; i < g.ps.length; i++) {
      check(r.ps[i].cash == g.ps[i].cash && r.ps[i].pos == g.ps[i].pos && r.ps[i].alive == g.ps[i].alive, 'replay jugador $i seed $seed');
    }
    check(r.owner.length == g.owner.length, 'replay propiedades seed $seed');
  }

  // Partidas completas de robots
  var games = 0, finished = 0, byBankrupt = 0, builds = 0, jails = 0, maxRound = 0;
  final rng = Random(99);
  const styles = ['equilibrado', 'agresivo', 'prudente'];
  for (var k = 0; k < 120; k++) {
    final n = 2 + rng.nextInt(4);
    final setups = [for (var i = 0; i < n; i++) MSetup('J$i', '🚗', bot: true, style: styles[rng.nextInt(3)])];
    final rounds = k % 3 == 0 ? 0 : 60;
    final g = MGame(1000 + k, setups, maxRounds: rounds);
    var steps = 0;
    while (!g.over && steps++ < 60000) {
      final c = g.botCommand();
      if (c == null) break;
      final e = g.apply(c);
      if (e.isNotEmpty) {
        check(false, 'robot comando inválido "$c" (${g.phase}): $e');
        break;
      }
      if (steps % 50 == 0) invariants(g, 'partida $k paso $steps');
      if (c.startsWith('b:')) builds++;
    }
    invariants(g, 'partida $k final');
    games++;
    if (g.over) {
      finished++;
      check(g.winner != null, 'ganador definido partida $k');
      if (g.ps.where((p) => p.alive).length <= 1) byBankrupt++;
    } else {
      check(rounds == 0, 'partida $k de rondas limitadas no terminó');
    }
    for (final l in g.log) {
      if (l.contains('cárcel')) jails++;
    }
    maxRound = max(maxRound, g.round);
    final st = g.standings();
    check(st.length == g.ps.length && st.toSet().length == g.ps.length, 'clasificación completa partida $k');
  }
  check(builds > 0, 'los robots construyen alguna vez');
  check(finished >= games * 0.9, 'terminan las partidas ($finished/$games)');
  print('Monopolio: $games partidas, $finished terminadas ($byBankrupt por quiebra), $builds construcciones, ronda máxima $maxRound, cárcel (en últimos logs) $jails');
  if (fails > 0) {
    print('Monopolio: $fails fallos');
    throw Exception('Fallaron $fails pruebas');
  }
  print('Monopolio: todas las pruebas pasaron');
}

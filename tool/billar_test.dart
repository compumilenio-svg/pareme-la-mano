// Pruebas del motor de billar: física, efecto, troneras y reglas.
import 'dart:io';
import 'dart:math';
import '../lib/billar/engine.dart';

int fails = 0;
void check(bool ok, String what) {
  if (!ok) {
    fails++;
    stdout.writeln('FALLÓ: $what');
  }
}

bool sane(BillarGame g) {
  for (final b in g.balls) {
    if (b.out) continue;
    if (b.x.isNaN || b.y.isNaN) return false;
    if (b.x < bR - 1e-6 || b.x > tW - bR + 1e-6) return false;
    if (b.y < bR - 1e-6 || b.y > tH - bR + 1e-6) return false;
  }
  for (var i = 0; i < g.balls.length; i++) {
    for (var j = i + 1; j < g.balls.length; j++) {
      final a = g.balls[i], c = g.balls[j];
      if (a.out || c.out) continue;
      final d = sqrt((a.x - c.x) * (a.x - c.x) + (a.y - c.y) * (a.y - c.y));
      if (d < 2 * bR - 3) return false;
    }
  }
  return true;
}

/// Velocidad de la blanca justo después de golpear una bola de frente.
double cueVxAfterHit(double sy) {
  final g = BillarGame.empty(modeRot, 2);
  g.cue
    ..x = 300
    ..y = 250;
  g.place(1, 400, 250);
  g.shotCount = 1;
  g.inHand = false;
  g.begin(ShotParams(angle: 0, power: 0.5, sy: sy));
  var i = 0;
  while (g.ev.hits == 0 && i++ < 3000) {
    g.advance(1 / 240);
  }
  return g.cue.vx;
}

void main() {
  // --- Armado de mesas ---
  for (final m in [modeB8, modeRot, modeCar]) {
    final g = BillarGame.create(m, 4, 11);
    final on = g.balls.where((b) => !b.out && b.id != 0).length;
    final want = m == modeCar ? 2 : 15;
    check(on == want, '${modeNames[m]}: $want bolas en la mesa (hay $on)');
    check(sane(g), '${modeNames[m]}: mesa armada sin choques ni fuera de límites');
    if (m == modeCar) {
      check(!g.inHand, 'Carambola: no hay bola en mano');
      check(!g.cue.out && !g.balls[1].out, 'Carambola: las 3 bolas están en la mesa');
    } else {
      check(g.inHand && g.kitchenOnly, '${modeNames[m]}: la salida es con bola en mano en la cocina');
      check(g.validCuePos(250, 250), '${modeNames[m]}: se puede poner la blanca en la cocina');
      check(!g.validCuePos(600, 250), '${modeNames[m]}: no se puede poner la blanca fuera de la cocina en la salida');
    }
  }
  {
    final g = BillarGame.create(modeB8, 2, 5);
    check(!g.balls[8].out, 'Bola 8: la 8 está en la mesa');
  }

  // --- Efecto: arriba sigue, abajo retrocede ---
  {
    final follow = cueVxAfterHit(0.8);
    final draw = cueVxAfterHit(-0.8);
    final mid = cueVxAfterHit(0);
    check(follow > 150, 'efecto arriba: la blanca sigue (vx=$follow)');
    check(draw < -150, 'efecto abajo: la blanca retrocede (vx=$draw)');
    check(mid > -60 && mid < 80, 'sin efecto: la blanca casi se detiene (vx=$mid)');
  }

  // --- Troneras ---
  {
    final g = BillarGame.empty(modeRot, 2);
    g.cue
      ..x = 200
      ..y = 200;
    g.place(1, 80, 80);
    g.place(15, 800, 400);
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: -3 * pi / 4, power: 0.5));
    check(g.balls[1].out, 'bola a la tronera de esquina');
    check(g.turn == 0 && !g.inHand, 'Rotación: meter la bola legal mantiene el turno (${g.msg})');
  }
  {
    // tronera lateral: bola en el centro de la banda de arriba
    final g = BillarGame.empty(modeRot, 2);
    g.cue
      ..x = 500
      ..y = 300;
    g.place(1, 500, 150);
    g.place(15, 800, 400);
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: -pi / 2, power: 0.5));
    check(g.balls[1].out, 'bola a la tronera lateral');
  }

  // --- Reglas Bola 8 ---
  {
    final g = BillarGame.empty(modeB8, 2);
    g.cue
      ..x = 200
      ..y = 200;
    g.place(3, 80, 80);
    g.place(10, 800, 400);
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: -3 * pi / 4, power: 0.5));
    check(g.groups[0] == 0 && g.groups[1] == 1, 'Bola 8: meter una lisa asigna lisas al equipo (${g.groups})');
    check(g.turn == 0, 'Bola 8: sigue tirando el mismo jugador');
  }
  {
    final g = BillarGame.empty(modeB8, 2);
    g.cue
      ..x = 200
      ..y = 200;
    g.place(8, 80, 80);
    g.place(10, 800, 400);
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: -3 * pi / 4, power: 0.5));
    check(g.over && g.winner == 1, 'Bola 8: tocar primero la 8 con mesa abierta es falta; meterla pierde');
  }
  {
    final g = BillarGame.empty(modeB8, 2);
    g.cue
      ..x = 200
      ..y = 200;
    g.place(8, 80, 80);
    g.place(12, 800, 400);
    g.groups[0] = 0;
    g.groups[1] = 1;
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: -3 * pi / 4, power: 0.5));
    check(g.over && g.winner == 0, 'Bola 8: con todas las lisas fuera, meter la 8 gana (${g.msg})');
  }
  {
    final g = BillarGame.empty(modeB8, 2);
    g.cue
      ..x = 200
      ..y = 250;
    g.place(12, 400, 250);
    g.place(2, 800, 100);
    g.groups[0] = 0;
    g.groups[1] = 1;
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: 0, power: 0.3));
    check(g.turn == 1 && g.inHand, 'Bola 8: tocar primero una bola del rival es falta');
  }

  // --- Rotación ---
  {
    final g = BillarGame.empty(modeRot, 2);
    g.cue
      ..x = 200
      ..y = 200;
    g.place(5, 80, 80);
    g.place(9, 800, 400);
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: -3 * pi / 4, power: 0.5));
    check(g.scores[0] == 5 && g.turn == 0, 'Rotación: la bola 5 vale 5 puntos (${g.scores})');
  }
  {
    final g = BillarGame.empty(modeRot, 2);
    g.cue
      ..x = 200
      ..y = 250;
    g.place(3, 600, 100);
    g.place(9, 400, 250);
    g.scores[0] = 4;
    g.shotCount = 1;
    g.inHand = false;
    g.simulate(const ShotParams(angle: 0, power: 0.3));
    check(g.scores[0] == 3 && g.turn == 1 && g.inHand, 'Rotación: la falta resta 1 y pasa el turno (${g.scores})');
  }

  // --- Carambola ---
  {
    // la blanca roza la roja y se desvía hacia la amarilla
    BillarGame setup(int rails, int turn) {
      final g = BillarGame.empty(modeCar, 2);
      g.carRails = rails;
      g.turn = turn;
      final shooter = turn;
      final other = 1 - turn;
      g.place(shooter, 300, 300);
      g.place(2, 500, 300 - bR);
      g.place(other, 553, 430);
      return g;
    }

    final libre = setup(0, 0);
    libre.simulate(const ShotParams(angle: 0, power: 0.5));
    check(libre.scores[0] == 1 && libre.turn == 0, 'Carambola libre: tocar las dos bolas da punto y sigue (${libre.msg})');

    final tres = setup(3, 0);
    tres.simulate(const ShotParams(angle: 0, power: 0.5));
    check(tres.scores[0] == 0 && tres.turn == 1, 'Tres bandas: sin 3 bandas no hay punto y pasa el turno (${tres.msg})');

    final eq = setup(0, 1);
    eq.simulate(const ShotParams(angle: 0, power: 0.5));
    check(eq.scores[1] == 1 && eq.turn == 1, 'Carambola: el equipo B tira con la bola amarilla (${eq.msg})');

    // fallo: solo toca la roja
    final miss = BillarGame.empty(modeCar, 2);
    miss.carRails = 0;
    miss.place(0, 300, 250);
    miss.place(2, 500, 250);
    miss.place(1, 800, 100);
    miss.simulate(const ShotParams(angle: 0, power: 0.4));
    check(miss.scores[0] == 0 && miss.turn == 1, 'Carambola: tocar solo una bola no da punto');

    // llegar a la meta gana
    final win = setup(0, 0);
    win.scores[0] = win.carTarget - 1;
    win.simulate(const ShotParams(angle: 0, power: 0.5));
    check(win.over && win.winner == 0, 'Carambola: al llegar a la meta gana el equipo (${win.msg})');

    // tres bandas con una banda real: rebota en 3 bandas y toca las dos bolas
    final bank = BillarGame.empty(modeCar, 2);
    bank.carRails = 3;
    bank.place(0, 200, 250);
    bank.place(2, 700, 250);
    bank.place(1, 760, 250);
    bank.simulate(const ShotParams(angle: 0, power: 0.4));
    check(bank.scores[0] == 0, 'Tres bandas: tocar las dos bolas de frente no cuenta');
    check(sane(bank), 'Carambola: mesa coherente');
  }

  // --- Determinismo y serialización ---
  {
    final a = BillarGame.create(modeB8, 4, 7);
    final b = BillarGame.create(modeB8, 4, 7);
    const p = ShotParams(angle: 0.01, power: 1, sx: 0.3, sy: -0.2);
    a.simulate(p);
    b.simulate(p);
    check(a.toMap().toString() == b.toMap().toString(), 'la misma jugada da el mismo resultado');
    final c = BillarGame.fromMap(a.toMap());
    check(c.toMap().toString() == a.toMap().toString(), 'guardar y cargar no cambia nada');
    check(sane(a), 'después de la salida la mesa es coherente');
  }

  // --- Partidas al azar: nunca se rompe ---
  {
    final rnd = Random(3);
    for (final m in [modeB8, modeRot, modeCar]) {
      for (var game = 0; game < 4; game++) {
        final g = BillarGame.create(m, game.isEven ? 2 : 4, game + 1, rails: game < 2 ? 0 : 3);
        var shots = 0;
        while (!g.over && shots < 60) {
          final p = ShotParams(
            angle: rnd.nextDouble() * 2 * pi,
            power: 0.2 + rnd.nextDouble() * 0.8,
            sx: rnd.nextDouble() * 1.2 - 0.6,
            sy: rnd.nextDouble() * 1.2 - 0.6,
          );
          g.simulate(p);
          shots++;
          check(sane(g), '${modeNames[m]} #$game tiro $shots: mesa coherente');
          check(g.turn >= 0 && g.turn < g.n, 'turno válido');
          if (fails > 10) break;
        }
        // la blanca siempre queda en la mesa y libre
        check(!g.cue.out, '${modeNames[m]}: la blanca está en la mesa');
      }
    }
  }

  // --- La mesa se detiene ---
  {
    final g = BillarGame.create(modeRot, 2, 2);
    g.begin(const ShotParams(angle: 0, power: 1));
    var t = 0.0;
    while (!g.advance(1 / 60) && t < 60) {
      t += 1 / 60;
    }
    check(t < 40, 'el tiro más fuerte termina en menos de 40 s (t=${t.toStringAsFixed(1)})');
    g.resolve();
  }

  // --- Línea de mira ---
  {
    final g = BillarGame.empty(modeRot, 2);
    g.cue
      ..x = 100
      ..y = 250;
    g.place(1, 500, 250);
    final l = g.aimLine(0, 100, 250);
    check(l[2] == 1 && (l[0] - (500 - 2 * bR)).abs() < 0.01, 'la mira marca la bola tocada');
    final r = g.aimLine(pi, 100, 250);
    check(r[2] == -1, 'la mira marca la banda');
  }

  if (fails > 0) {
    stdout.writeln('$fails fallos');
    exit(1);
  }
  stdout.writeln('Billar: motor OK');
}

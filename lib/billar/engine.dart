// Motor del billar: física determinista (con efecto), troneras y reglas de
// Bola 8, Rotación y Carambola para 2 o 4 jugadores en equipos.
// Sin dependencias de Flutter para poder probarlo con `dart run`.
import 'dart:math';

const double tW = 1000; // largo de la mesa (unidades)
const double tH = 500; // ancho de la mesa
const double bR = 12.5; // radio de bola
const double cornerR = 30; // radio de captura de tronera de esquina
const double sideR = 27; // radio de captura de tronera lateral

/// Centros de las 6 troneras.
const List<List<double>> pocketCenters = [
  [0, 0],
  [tW / 2, -4],
  [tW, 0],
  [0, tH],
  [tW / 2, tH + 4],
  [tW, tH],
];

double pocketRadius(int i) => (i == 1 || i == 4) ? sideR : cornerR;

const int modeB8 = 0;
const int modeRot = 1;
const int modeCar = 2;

const List<String> modeNames = ['Bola 8', 'Rotación', 'Carambola'];
const List<String> modeInfo = [
  'Lisas (1-7) contra rayadas (9-15). Mete todas las tuyas y al final la 8.',
  'Siempre toca primero la más baja. Cada bola vale su número; gana quien llegue a 61.',
  'Sin troneras, con 3 bolas: la blanca, la amarilla y la roja. Cada equipo tira con su bola y suma un punto si toca las otras dos en el mismo tiro.',
];

// ---- Constantes de física ----
const double _fricA = 70; // desaceleración constante
const double _fricK = 0.55; // desaceleración proporcional a la velocidad
const double _eBall = 0.96; // rebote entre bolas
const double _eRail = 0.78; // rebote en banda
const double _subDt = 1 / 240;
const double _stopSpeed = 3;
const double maxShotSpeed = 1800;

class Ball {
  final int id;
  double x, y, vx = 0, vy = 0;
  bool out = false;
  double st = 0; // efecto de arriba/abajo (equivalente en velocidad)
  double ss = 0; // efecto lateral
  Ball(this.id, this.x, this.y);

  double get speed => sqrt(vx * vx + vy * vy);
}

/// Parámetros de un tiro.
class ShotParams {
  final double angle; // radianes (pantalla: x derecha, y abajo)
  final double power; // 0..1
  final double sx; // punto de golpe lateral  -1..1 (derecha +)
  final double sy; // punto de golpe vertical -1..1 (arriba +)
  final double? cx; // posición de la blanca si hay bola en mano
  final double? cy;
  final double powMul; // modelo de taco: potencia
  final double ctrlMul; // modelo de taco: control del efecto
  const ShotParams({
    required this.angle,
    required this.power,
    this.sx = 0,
    this.sy = 0,
    this.cx,
    this.cy,
    this.powMul = 1,
    this.ctrlMul = 1,
  });

  Map<String, dynamic> toMap() => {
        'a': angle,
        'p': power,
        'sx': sx,
        'sy': sy,
        'cx': cx ?? -1,
        'cy': cy ?? -1,
        'pm': powMul,
        'cm': ctrlMul,
      };

  static ShotParams fromMap(Map<String, dynamic> m) {
    double d(String k, double def) => (m[k] as num?)?.toDouble() ?? def;
    final cx = d('cx', -1), cy = d('cy', -1);
    return ShotParams(
      angle: d('a', 0),
      power: d('p', 0.5).clamp(0.0, 1.0).toDouble(),
      sx: d('sx', 0).clamp(-1.0, 1.0).toDouble(),
      sy: d('sy', 0).clamp(-1.0, 1.0).toDouble(),
      cx: cx < 0 ? null : cx,
      cy: cy < 0 ? null : cy,
      powMul: d('pm', 1).clamp(0.5, 1.5).toDouble(),
      ctrlMul: d('cm', 1).clamp(0.5, 1.5).toDouble(),
    );
  }
}

/// Lo que pasó durante un tiro (para aplicar las reglas y para los sonidos).
class ShotEvents {
  int first = -1; // primera bola tocada por la blanca
  final List<int> pocketed = []; // bolas (no blanca) metidas, en orden
  bool cueOut = false;
  bool rail = false; // alguna bola tocó banda después del primer contacto
  int hits = 0; // choques entre bolas (para sonido)
  int rails = 0; // golpes a banda (para sonido)
  int pockets = 0; // bolas metidas (para sonido)
  final Set<int> touched = {}; // bolas distintas tocadas por la bola del tirador
  int cueRails = 0; // bandas tocadas por la bola del tirador
  int railsAtSecond = -1; // bandas tocadas hasta tocar la segunda bola
}

class BillarGame {
  final int mode;
  final int n; // jugadores: 2 o 4
  final List<Ball> balls;
  int turn = 0; // índice de jugador (0..n-1); equipo = turn % 2
  final List<int> groups = [-1, -1]; // Bola 8: 0 lisas, 1 rayadas, -1 abierta
  final List<int> scores = [0, 0]; // Rotación
  bool inHand = true; // bola blanca en mano
  int shotCount = 0;
  bool over = false;
  int winner = -1; // equipo ganador
  String msg = '';
  ShotEvents ev = ShotEvents();
  int _lowBefore = 1;
  bool _active = false;
  bool _wasBreak = false;
  int carRails = 3; // Carambola: bandas necesarias antes de la 2.ª bola (0 = libre)

  BillarGame._(this.mode, this.n, this.balls);

  static int ballCount(int mode) => mode == modeCar ? 3 : 16;
  int get teams => 2;
  int teamOf(int slot) => slot % 2;
  int get team => teamOf(turn);
  int get cueId => mode == modeCar ? team : 0; // bola del tirador
  int get carTarget => carRails == 0 ? 10 : 5;
  Ball get cue => balls[cueId];
  bool get shotActive => _active;
  bool get kitchenOnly => shotCount == 0 && inHand;

  /// Juego vacío (todas las bolas fuera), útil para pruebas.
  static BillarGame empty(int mode, int n) {
    final count = ballCount(mode);
    final bs = [for (var i = 0; i < count; i++) Ball(i, 0, 0)..out = true];
    final g = BillarGame._(mode, n, bs);
    bs[0]
      ..out = false
      ..x = tW * 0.25
      ..y = tH / 2;
    if (mode == modeCar) g.inHand = false;
    return g;
  }

  /// Partida nueva con las bolas en triángulo/rombo.
  static BillarGame create(int mode, int n, int seed, {int rails = 3}) {
    final g = empty(mode, n);
    if (mode == modeCar) {
      g.carRails = rails;
      g.place(0, tW * 0.25, tH * 0.38);
      g.place(1, tW * 0.25, tH * 0.62);
      g.place(2, tW * 0.75, tH / 2);
      return g;
    }
    final rnd = Random(seed);
    const ax = tW * 0.70;
    const dx = bR * 1.7320508 + 0.15;
    const dy = bR * 2 + 0.15;
    final pos = <List<double>>[]; // posiciones (fila, índice)
    {
      for (var r = 0; r < 5; r++) {
        for (var k = 0; k <= r; k++) {
          pos.add([ax + r * dx, tH / 2 + (k - r / 2) * dy]);
        }
      }
      // índices de fila: r0:0, r1:1-2, r2:3-5, r3:6-9, r4:10-14
      final order = List<int>.filled(15, 0);
      if (mode == modeB8) {
        final low = [1, 2, 3, 4, 5, 6, 7]..shuffle(rnd);
        final high = [9, 10, 11, 12, 13, 14, 15]..shuffle(rnd);
        order[4] = 8; // centro de la fila 3
        order[10] = low.removeLast(); // esquinas de atrás: una lisa y una rayada
        order[14] = high.removeLast();
        final rest = [...low, ...high]..shuffle(rnd);
        var q = 0;
        for (var i = 0; i < 15; i++) {
          if (i == 4 || i == 10 || i == 14) continue;
          order[i] = rest[q++];
        }
      } else {
        final rest = [for (var i = 2; i <= 15; i++) i]..shuffle(rnd);
        order[0] = 1;
        for (var i = 1; i < 15; i++) {
          order[i] = rest[i - 1];
        }
      }
      for (var i = 0; i < 15; i++) {
        g.place(order[i], pos[i][0], pos[i][1]);
      }
    }
    return g;
  }

  void place(int id, double x, double y) {
    final b = balls[id];
    b
      ..x = x
      ..y = y
      ..vx = 0
      ..vy = 0
      ..st = 0
      ..ss = 0
      ..out = false;
  }

  // ------------------------------------------------------------ utilidades

  int get lowestOnTable {
    for (var i = 1; i < balls.length; i++) {
      if (!balls[i].out) return i;
    }
    return -1;
  }

  int remainingOfGroup(int g) {
    var c = 0;
    for (var i = 1; i < balls.length; i++) {
      if (i == 8 || balls[i].out) continue;
      if (groupOf(i) == g) c++;
    }
    return c;
  }

  static int groupOf(int id) => id < 8 ? 0 : 1; // la 8 no cuenta

  bool isFree(double x, double y, {int ignore = -1}) {
    if (x < bR || x > tW - bR || y < bR || y > tH - bR) return false;
    for (final b in balls) {
      if (b.out || b.id == ignore) continue;
      final dx = b.x - x, dy = b.y - y;
      if (dx * dx + dy * dy < (2 * bR + 0.5) * (2 * bR + 0.5)) return false;
    }
    return true;
  }

  /// ¿Se puede colocar la blanca aquí (bola en mano)?
  bool validCuePos(double x, double y) {
    if (kitchenOnly && x > tW * 0.25) return false;
    return isFree(x, y, ignore: cueId);
  }

  /// Punto libre más cercano a (x, y) buscando en espiral.
  List<double> _nearestFree(double x, double y, {int ignore = -1}) {
    if (isFree(x, y, ignore: ignore)) return [x, y];
    for (var r = 6.0; r < 400; r += 6) {
      for (var a = 0; a < 24; a++) {
        final ang = a * pi / 12;
        final px = x + cos(ang) * r, py = y + sin(ang) * r;
        if (isFree(px, py, ignore: ignore)) return [px, py];
      }
    }
    return [x, y];
  }

  /// Vuelve a poner la 8 en la mesa cerca del punto de pirámide.
  void _respot(int id) {
    final p = _nearestFree(tW * 0.70, tH / 2, ignore: id);
    place(id, p[0], p[1]);
  }

  // ------------------------------------------------------------------ tiro

  /// Prepara el tiro. Con bola en mano usa la posición pedida si es válida.
  void begin(ShotParams p) {
    if (over || _active) return;
    final c = cue;
    if (inHand && p.cx != null && p.cy != null) {
      c.out = false;
      if (validCuePos(p.cx!, p.cy!)) {
        c
          ..x = p.cx!
          ..y = p.cy!;
      }
    }
    c.out = false;
    _lowBefore = lowestOnTable;
    _wasBreak = shotCount == 0;
    ev = ShotEvents();
    final v0 = (60 + p.power * (maxShotSpeed - 60)) * p.powMul;
    c.vx = cos(p.angle) * v0;
    c.vy = sin(p.angle) * v0;
    c.st = p.sy * v0 * 0.9 * p.ctrlMul;
    c.ss = p.sx * v0 * 0.9 * p.ctrlMul;
    _active = true;
  }

  /// Avanza la simulación `dt` segundos. Devuelve true cuando todo está quieto.
  bool advance(double dt) {
    if (!_active) return true;
    var rem = dt;
    while (rem > 1e-9) {
      final h = rem < _subDt ? rem : _subDt;
      _sub(h);
      rem -= h;
    }
    for (final b in balls) {
      if (!b.out && b.speed > 0) return false;
    }
    return true;
  }

  void _sub(double h) {
    final cid = cueId;
    // 1) mover y aplicar rozamiento
    for (final b in balls) {
      if (b.out) continue;
      b.x += b.vx * h;
      b.y += b.vy * h;
      final s = b.speed;
      if (s > 0) {
        final ds = (_fricA + _fricK * s) * h;
        if (s <= ds || s < _stopSpeed) {
          b.vx = 0;
          b.vy = 0;
        } else {
          final f = (s - ds) / s;
          b.vx *= f;
          b.vy *= f;
        }
      }
      if (b.id == cid) {
        b.st *= (1 - 1.3 * h);
        b.ss *= (1 - 0.9 * h);
      }
    }
    // 2) troneras (la carambola no tiene)
    for (final b in (mode == modeCar ? const <Ball>[] : balls)) {
      if (b.out) continue;
      for (var i = 0; i < pocketCenters.length; i++) {
        final dx = b.x - pocketCenters[i][0], dy = b.y - pocketCenters[i][1];
        final r = pocketRadius(i);
        if (dx * dx + dy * dy < r * r) {
          b.out = true;
          b.vx = 0;
          b.vy = 0;
          ev.pockets++;
          if (b.id == cid) {
            ev.cueOut = true;
          } else {
            ev.pocketed.add(b.id);
          }
          break;
        }
      }
    }
    // 3) bandas
    for (final b in balls) {
      if (b.out) continue;
      var hit = false;
      double nx = 0, ny = 0; // normal hacia afuera (hacia la banda)
      if (b.x < bR) {
        b.x = bR;
        if (b.vx < 0) {
          b.vx = -b.vx * _eRail;
          hit = true;
          nx = -1;
        }
      } else if (b.x > tW - bR) {
        b.x = tW - bR;
        if (b.vx > 0) {
          b.vx = -b.vx * _eRail;
          hit = true;
          nx = 1;
        }
      }
      if (b.y < bR) {
        b.y = bR;
        if (b.vy < 0) {
          b.vy = -b.vy * _eRail;
          hit = true;
          ny = -1;
        }
      } else if (b.y > tH - bR) {
        b.y = tH - bR;
        if (b.vy > 0) {
          b.vy = -b.vy * _eRail;
          hit = true;
          ny = 1;
        }
      }
      if (hit) {
        ev.rails++;
        if (b.id == cid) ev.cueRails++;
        if (ev.first >= 0) ev.rail = true;
        if (b.id == cid && b.ss.abs() > 1) {
          // efecto lateral: empuja a lo largo de la banda
          final kick = b.ss * 0.22;
          b.vx += -ny * kick;
          b.vy += nx * kick;
          b.ss *= 0.4;
        }
      }
    }
    // 4) choques entre bolas
    final len = balls.length;
    for (var i = 0; i < len; i++) {
      final a = balls[i];
      if (a.out) continue;
      for (var j = i + 1; j < len; j++) {
        final c = balls[j];
        if (c.out) continue;
        final dx = c.x - a.x, dy = c.y - a.y;
        final d2 = dx * dx + dy * dy;
        const minD = 2 * bR;
        if (d2 >= minD * minD) continue;
        var d = sqrt(d2);
        double nx, ny;
        if (d < 1e-6) {
          nx = 1;
          ny = 0;
          d = 0;
        } else {
          nx = dx / d;
          ny = dy / d;
        }
        final rel = (a.vx - c.vx) * nx + (a.vy - c.vy) * ny;
        if (rel > 0) {
          Ball? cb;
          if (a.id == cid) cb = a;
          if (c.id == cid) cb = c;
          double ux = 0, uy = 0;
          if (cb != null) {
            final s = cb.speed;
            if (s > 1e-6) {
              ux = cb.vx / s;
              uy = cb.vy / s;
            }
            final other = (cb == a) ? c.id : a.id;
            if (ev.first < 0) ev.first = other;
            if (ev.touched.add(other) && ev.touched.length == 2) {
              ev.railsAtSecond = ev.cueRails;
            }
          }
          final imp = (1 + _eBall) * 0.5 * rel;
          a.vx -= imp * nx;
          a.vy -= imp * ny;
          c.vx += imp * nx;
          c.vy += imp * ny;
          if (cb != null && (ux != 0 || uy != 0)) {
            final k = cb.st * 0.45;
            cb.vx += ux * k;
            cb.vy += uy * k;
            cb.st *= 0.25;
          }
          ev.hits++;
        } else if ((a.id == cid || c.id == cid) && ev.first < 0) {
          ev.first = a.id == cid ? c.id : a.id;
        }
        // separar
        final ov = (minD - d) / 2 + 0.001;
        a.x -= nx * ov;
        a.y -= ny * ov;
        c.x += nx * ov;
        c.y += ny * ov;
      }
    }
  }

  /// Simula el tiro completo y aplica las reglas (para pruebas y el servidor).
  void simulate(ShotParams p) {
    begin(p);
    var t = 0.0;
    while (!advance(1 / 60) && t < 90) {
      t += 1 / 60;
    }
    resolve();
  }

  // ---------------------------------------------------------------- reglas

  /// Aplica las reglas al terminar el tiro.
  void resolve() {
    if (!_active) return;
    _active = false;
    for (final b in balls) {
      b.vx = 0;
      b.vy = 0;
      b.st = 0;
      b.ss = 0;
      if (!b.out) {
        b.x = b.x.clamp(bR, tW - bR).toDouble();
        b.y = b.y.clamp(bR, tH - bR).toDouble();
      }
    }
    final tm = team;
    final pocketed = List<int>.of(ev.pocketed);
    final first = ev.first;
    var foul = false;
    String why = '';
    final notes = <String>[];

    if (mode == modeB8) {
      final own = groups[tm];
      if (first < 0) {
        foul = true;
        why = 'no tocó ninguna bola';
      } else if (!_wasBreak) {
        if (own < 0) {
          if (first == 8) {
            foul = true;
            why = 'tocó primero la 8';
          }
        } else {
          final left = remainingOfGroupBefore(own, pocketed);
          if (left > 0) {
            if (first == 8 || groupOf(first) != own) {
              foul = true;
              why = 'tocó primero una bola que no es suya';
            }
          } else if (first != 8) {
            foul = true;
            why = 'debía tocar primero la 8';
          }
        }
      }
      if (!foul && ev.cueOut) {
        foul = true;
        why = 'metió la blanca';
      }
      if (!foul && pocketed.isEmpty && !ev.rail) {
        foul = true;
        why = 'ninguna bola tocó banda';
      }
      _resolve8(tm, pocketed, foul, why, notes);
    } else if (mode == modeCar) {
      _resolveCar(tm, notes);
    } else {
      // Rotación
      if (first < 0) {
        foul = true;
        why = 'no tocó ninguna bola';
      } else if (first != _lowBefore) {
        foul = true;
        why = 'debía tocar primero la $_lowBefore';
      }
      if (ev.cueOut) {
        foul = true;
        why = 'metió la blanca';
      }
      if (!foul && pocketed.isEmpty && !ev.rail) {
        foul = true;
        why = 'ninguna bola tocó banda';
      }
      _resolveRot(tm, pocketed, foul, why, notes);
    }
    shotCount++;
    if (cue.out) {
      cue.out = false;
      final p = _nearestFree(tW * 0.25, tH / 2, ignore: cueId);
      cue
        ..x = p[0]
        ..y = p[1];
    }
    msg = notes.join(' ');
  }

  int remainingOfGroupBefore(int g, List<int> pocketedNow) {
    var c = remainingOfGroup(g);
    for (final id in pocketedNow) {
      if (id != 8 && groupOf(id) == g) c++;
    }
    return c;
  }

  void _endTurn(bool foul) {
    inHand = foul;
    turn = (turn + 1) % n;
  }

  void _finish(int winTeam, String note, List<String> notes) {
    over = true;
    winner = winTeam;
    notes.add(note);
  }

  void _resolve8(int tm, List<int> pocketed, bool foul, String why, List<String> notes) {
    if (foul) notes.add('Falta: $why.');
    final eightIn = pocketed.contains(8);
    if (eightIn) {
      if (_wasBreak) {
        _respot(8);
        notes.add('La 8 volvió a la mesa.');
      } else {
        final own = groups[tm];
        var ownNow = 0;
        for (final id in pocketed) {
          if (id != 8 && own >= 0 && groupOf(id) == own) ownNow++;
        }
        final cleared = own >= 0 && remainingOfGroup(own) == 0;
        if (!foul && cleared && ownNow == 0) {
          _finish(tm, '¡Metió la 8 y gana el equipo ${tm == 0 ? "A" : "B"}!', notes);
        } else {
          _finish(1 - tm, 'Metió la 8 antes de tiempo: gana el otro equipo.', notes);
        }
        inHand = false;
        return;
      }
    }
    // Asignar grupos en mesa abierta
    if (!foul && groups[tm] < 0 && !_wasBreak) {
      for (final id in pocketed) {
        if (id == 8) continue;
        final g = groupOf(id);
        groups[tm] = g;
        groups[1 - tm] = 1 - g;
        notes.add(
            'El equipo ${tm == 0 ? "A" : "B"} juega con ${g == 0 ? "lisas" : "rayadas"}.');
        break;
      }
    }
    var ownPocketed = false;
    if (!foul) {
      if (_wasBreak) {
        ownPocketed = pocketed.any((id) => id != 8);
      } else {
        final own = groups[tm];
        ownPocketed = pocketed.any((id) => id != 8 && groupOf(id) == own);
      }
    }
    if (ownPocketed) {
      inHand = false;
      if (notes.isEmpty) notes.add('¡Bien! Sigue tirando.');
    } else {
      _endTurn(foul);
      if (foul) notes.add('Bola en mano para el rival.');
    }
  }

  void _resolveCar(int tm, List<String> notes) {
    final both = ev.touched.length >= 2;
    final railsOk = carRails == 0 || ev.railsAtSecond >= carRails;
    inHand = false;
    if (both && railsOk) {
      scores[tm]++;
      notes.add('¡Carambola! +1 punto.');
      if (scores[tm] >= carTarget) {
        _finish(tm, 'Llegó a $carTarget puntos: gana el equipo ${tm == 0 ? "A" : "B"}.', notes);
        return;
      }
      notes.add('Sigue tirando.');
    } else {
      if (both) {
        notes.add('Tocó las dos bolas, pero antes de la segunda faltaron bandas (se necesitan $carRails).');
      } else {
        notes.add('Sin carambola.');
      }
      turn = (turn + 1) % n;
    }
  }

  void _resolveRot(int tm, List<int> pocketed, bool foul, String why, List<String> notes) {
    if (foul) {
      notes.add('Falta: $why (−1 punto).');
      scores[tm] = max(0, scores[tm] - 1);
    } else {
      var pts = 0;
      for (final id in pocketed) {
        pts += id;
      }
      scores[tm] += pts;
      if (pts > 0) notes.add('+$pts puntos.');
    }
    var anyLeft = false;
    for (var i = 1; i < balls.length; i++) {
      if (!balls[i].out) {
        anyLeft = true;
        break;
      }
    }
    if (scores[0] >= 61 || scores[1] >= 61 || !anyLeft) {
      final w = scores[0] == scores[1] ? tm : (scores[0] > scores[1] ? 0 : 1);
      _finish(w, 'Fin: A ${scores[0]} · B ${scores[1]}.', notes);
      inHand = false;
      return;
    }
    if (!foul && pocketed.isNotEmpty) {
      inHand = false;
    } else {
      _endTurn(foul);
      if (foul) notes.add('Bola en mano para el rival.');
    }
  }

  // --------------------------------------------------------- serialización

  Map<String, dynamic> toMap() {
    final b = <double>[];
    for (final ball in balls) {
      b
        ..add(double.parse(ball.x.toStringAsFixed(3)))
        ..add(double.parse(ball.y.toStringAsFixed(3)))
        ..add(ball.out ? 1.0 : 0.0);
    }
    return {
      'm': mode,
      'n': n,
      't': turn,
      'g': List<int>.of(groups),
      's': List<int>.of(scores),
      'h': inHand ? 1 : 0,
      'k': shotCount,
      'o': over ? 1 : 0,
      'w': winner,
      'msg': msg,
      'c': carRails,
      'b': b,
    };
  }

  static BillarGame fromMap(Map<String, dynamic> m) {
    final mode = (m['m'] as num).toInt();
    final g = BillarGame.empty(mode, (m['n'] as num).toInt());
    g.turn = (m['t'] as num).toInt();
    final gr = List<num>.from(m['g'] as List);
    g.groups[0] = gr[0].toInt();
    g.groups[1] = gr[1].toInt();
    final sc = List<num>.from(m['s'] as List);
    g.scores[0] = sc[0].toInt();
    g.scores[1] = sc[1].toInt();
    g.inHand = (m['h'] as num) == 1;
    g.shotCount = (m['k'] as num).toInt();
    g.over = (m['o'] as num) == 1;
    g.winner = (m['w'] as num).toInt();
    g.msg = (m['msg'] as String?) ?? '';
    g.carRails = (m['c'] as num?)?.toInt() ?? 3;
    final b = List<num>.from(m['b'] as List);
    for (var i = 0; i < g.balls.length && i * 3 + 2 < b.length; i++) {
      final ball = g.balls[i];
      ball
        ..x = b[i * 3].toDouble()
        ..y = b[i * 3 + 1].toDouble()
        ..out = b[i * 3 + 2] == 1
        ..vx = 0
        ..vy = 0;
    }
    return g;
  }

  // ------------------------------------------------------- línea de puntería

  /// Recorre la línea de mira desde la blanca y devuelve el punto de impacto:
  /// [x, y, idBolaTocada (-1 si banda), xFantasma, yFantasma, xSalidaBola, ySalidaBola].
  List<double> aimLine(double angle, double cx, double cy) {
    final dx = cos(angle), dy = sin(angle);
    var bestT = 1e9;
    var hitId = -1;
    // bolas
    for (final b in balls) {
      if (b.out || b.id == cueId) continue;
      final px = b.x - cx, py = b.y - cy;
      final proj = px * dx + py * dy;
      if (proj <= 0) continue;
      final perp2 = px * px + py * py - proj * proj;
      const r2 = 4 * bR * bR;
      if (perp2 >= r2) continue;
      final t = proj - sqrt(r2 - perp2);
      if (t >= 0 && t < bestT) {
        bestT = t;
        hitId = b.id;
      }
    }
    // bandas
    var tw = 1e9;
    if (dx > 1e-9) tw = min(tw, (tW - bR - cx) / dx);
    if (dx < -1e-9) tw = min(tw, (bR - cx) / dx);
    if (dy > 1e-9) tw = min(tw, (tH - bR - cy) / dy);
    if (dy < -1e-9) tw = min(tw, (bR - cy) / dy);
    if (tw < bestT) {
      bestT = max(0, tw);
      hitId = -1;
    }
    final gx = cx + dx * bestT, gy = cy + dy * bestT;
    var ox = 0.0, oy = 0.0;
    if (hitId >= 0) {
      final b = balls[hitId];
      final nx = b.x - gx, ny = b.y - gy;
      final l = sqrt(nx * nx + ny * ny);
      if (l > 1e-6) {
        ox = nx / l;
        oy = ny / l;
      }
    }
    return [gx, gy, hitId.toDouble(), gx, gy, ox, oy];
  }
}

/// Modelos de taco: nombre, potencia, control del efecto y largo de la mira.
class CueModel {
  final String name;
  final double power;
  final double control;
  final double guide; // multiplicador de la línea de mira (largo)
  final int body; // colores (ver arte)
  const CueModel(this.name, this.power, this.control, this.guide, this.body);
}

const List<CueModel> cueModels = [
  CueModel('Clásico', 1.0, 1.0, 1.0, 0),
  CueModel('Ébano', 1.1, 0.9, 1.0, 1),
  CueModel('Carbono', 1.0, 1.15, 1.0, 2),
  CueModel('Dorado', 1.05, 1.05, 1.2, 3),
  CueModel('Neón', 0.95, 1.0, 1.6, 4),
  CueModel('Fantasma', 0.9, 1.2, 1.3, 5),
];

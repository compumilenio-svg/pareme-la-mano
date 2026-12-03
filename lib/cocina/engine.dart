// Motor de "Cocina divertida": valida cada acción del niño contra la receta.
import 'catalog.dart';
import 'model.dart';

/// Resultado de una acción: sirve para mostrar el mensaje y elegir el sonido.
class Res {
  final bool ok;
  final String msg;
  final String kind; // place add pour lift cut turn take wash step done early bad info burn
  const Res(this.ok, this.msg, this.kind);
}

String describe(Step s, [Map<String, String> q = const {}]) {
  final mine = (s.k == SK.put && itemOf(s.a)?.kind == Kind.ing) ? q[s.a] : null;
  if (s.say.isNotEmpty) return mine == null ? s.say : '${s.say} ($mine)';
  switch (s.k) {
    case SK.put:
      if (isStation(s.b)) {
        return 'Pon ${mine ?? dn(s.a)} en ${stationName(s.b)}';
      }
      return 'Echa ${mine ?? dn(s.a)} en ${dn(s.b)}';
    case SK.turn:
      if (s.a == 'horno') {
        return s.on ? 'Enciende el horno a ${s.n} °C' : 'Apaga el horno';
      }
      if (s.a == 'licuadora') {
        return s.on ? 'Enciende la licuadora' : 'Apaga la licuadora';
      }
      return s.on ? 'Enciende la hornilla' : 'Apaga la hornilla';
    case SK.tap:
      return 'Usa ${dn(s.a)}';
    case SK.wait:
      return 'Espera';
  }
}

class Cook {
  final Recipe r;
  final List<Step> steps;
  int idx = 0;
  bool washed = false;
  final Set<String> taken = {};
  final Map<String, String> where = {}; // objeto -> bandeja | tabla | mesa | recipiente
  final Map<String, String> placed = {}; // recipiente -> hornilla | horno | mesa
  final List<String> order = []; // orden de colocación de recipientes
  final Map<String, List<String>> contents = {};
  final Map<String, List<String>> loaded = {}; // utensilio -> lo que lleva
  final Set<String> lit = {};
  final Set<int> freeDone = {};
  int tapCount = 0;
  double waitT = 0;
  bool waitClosed = false;
  bool burnt = false;
  bool done = false;
  bool overcooked = false;
  int mistakes = 0;
  double time = 0;

  Cook(this.r) : steps = r.steps {
    idx = _nextRegular(-1);
    if (idx >= steps.length && _firstFree() == null) done = true;
  }

  // ------------------------------------------------------------ consultas
  Step? get cur => idx < steps.length ? steps[idx] : null;

  /// Siguiente paso obligatorio (los pasos "libres" se hacen cuando el niño quiera).
  int _nextRegular(int i) {
    var j = i + 1;
    while (j < steps.length && steps[j].free) {
      j++;
    }
    return j;
  }

  int? _firstFree() {
    for (var k = 0; k < steps.length; k++) {
      if (steps[k].free && !freeDone.contains(k)) return k;
    }
    return null;
  }

  /// Índice del paso que se espera ahora. Al terminar los pasos normales
  /// quedan los pasos libres que falten (por ejemplo, poner el plato).
  int get expIdx {
    if (idx >= steps.length) return _firstFree() ?? steps.length;
    return steps[idx].k == SK.wait ? _nextRegular(idx) : idx;
  }

  /// Paso que el niño debe hacer ahora (si hay una espera, el que la termina).
  Step? get exp {
    final e = expIdx;
    return e < steps.length ? steps[e] : null;
  }

  bool get waiting => cur != null && cur!.k == SK.wait && !waitClosed;

  double get doneRatio {
    final s = cur;
    if (s == null || s.k != SK.wait || waitClosed) return 0;
    return waitT / s.t2;
  }

  List<String> onStation(String st) => [for (final v in order) if (placed[v] == st) v];

  bool canUse(String id) {
    if (!taken.contains(id)) return false;
    final it = itemOf(id);
    if (it == null) return false;
    if (it.kind != Kind.ing) return true;
    final w = where[id];
    return w == 'bandeja' || w == 'tabla' || w == 'mesa';
  }

  bool heated(String vessel) {
    if (vessel.isEmpty) return true;
    if (placed[vessel] == 'horno') return lit.contains('horno');
    return lit.contains(vessel);
  }

  int get stars {
    var s = 3;
    if (mistakes >= 5) {
      s -= 2;
    } else if (mistakes >= 2) {
      s -= 1;
    }
    if (overcooked && s > 1) s -= 1;
    return s < 1 ? 1 : s;
  }

  double burnAt(Step s) => s.t2 + (s.t2 - s.t1) + 4.0;

  // --------------------------------------------------------------- tiempo
  void tick(double dt) {
    if (done || burnt || !washed) return;
    time += dt;
    final s = cur;
    if (s != null && s.k == SK.wait && !waitClosed) {
      if (heated(s.vessel)) waitT += dt;
      if (s.vessel.isNotEmpty && waitT > burnAt(s)) {
        burnt = true;
      }
    }
  }

  // -------------------------------------------------------------- acciones
  Res washHands() {
    if (washed) return const Res(true, 'Ya tienes las manos limpias 🧼', 'info');
    washed = true;
    taken.add('manos');
    return const Res(true, '¡Manos limpias! Ahora toma lo que necesitas.', 'wash');
  }

  Res take(String id) {
    if (!washed) return const Res(false, '¡Primero lávate las manos en el lavaplatos! 🧼', 'info');
    if (done || burnt) return const Res(false, '', 'info');
    final it = itemOf(id);
    if (it == null) return const Res(false, '', 'info');
    if (!r.needs.contains(id)) {
      return Res(false, 'No necesitas ${it.dn} para esta receta.', 'info');
    }
    if (taken.contains(id)) return Res(false, 'Ya tomaste ${it.dn}.', 'info');
    taken.add(id);
    if (it.kind == Kind.ing) where[id] = 'bandeja';
    return Res(true, 'Tomaste ${r.qty[id] ?? it.dn} ${it.emoji}', 'take');
  }

  Res _wrong() {
    mistakes++;
    final e = exp;
    return Res(false, e == null ? 'Ya terminaste.' : 'Todavía no. Ahora toca: ${describe(e, r.qty)}', 'bad');
  }

  /// Si el paso actual es una espera, comprueba que esté en su punto.
  Res? _gate() {
    final s = cur;
    if (s == null || s.k != SK.wait || waitClosed) return null;
    if (waitT < s.t1) {
      final msg = (s.vessel.isNotEmpty && !heated(s.vessel))
          ? 'Falta calor. Enciende el fuego primero. 🔥'
          : '¡Todavía no está listo! Espera un poquito. ⏳';
      return Res(false, msg, 'early');
    }
    if (waitT > s.t2) overcooked = true;
    waitClosed = true;
    return null;
  }

  Res? _locked() {
    if (!washed) return const Res(false, '¡Primero lávate las manos en el lavaplatos! 🧼', 'info');
    if (done || burnt) return const Res(false, '', 'info');
    return null;
  }

  void _advance() {
    final e = expIdx;
    if (idx < steps.length) {
      idx = _nextRegular(e);
    } else {
      freeDone.add(e);
    }
    waitT = 0;
    waitClosed = false;
    tapCount = 0;
    if (idx >= steps.length && _firstFree() == null) {
      done = true;
    }
  }

  int? _freeIndex(String a, String b) {
    final e = expIdx;
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      if (i != e && s.free && !freeDone.contains(i) && s.k == SK.put && s.a == a && s.b == b) {
        return i;
      }
    }
    return null;
  }

  /// Mueve algo: ingrediente, recipiente o utensilio hacia un lugar o recipiente.
  Res put(String a, String b) {
    final lk = _locked();
    if (lk != null) return lk;
    final ia = itemOf(a);
    if (ia == null) return const Res(false, '', 'info');
    if (!taken.contains(a)) return Res(false, 'Primero toma ${ia.dn}.', 'info');
    if (!canUse(a)) return Res(false, 'Ya usaste ${ia.dn}.', 'info');
    if (a == b) return const Res(false, '', 'info');
    final fi = _freeIndex(a, b);
    if (fi != null) {
      final r0 = _apply(a, b);
      if (r0.ok) freeDone.add(fi);
      return r0;
    }
    final e = exp;
    if (e == null) return const Res(false, '', 'info');
    if (e.k != SK.put || e.a != a || e.b != b) return _wrong();
    final g = _gate();
    if (g != null) return g;
    final res = _apply(a, b);
    if (!res.ok) {
      waitClosed = false;
      return res;
    }
    _advance();
    return done ? Res(true, '¡Receta terminada!', 'done') : res;
  }

  Res _apply(String a, String b) {
    final ia = itemOf(a)!;
    final bStation = isStation(b);
    if (ia.kind == Kind.vessel) {
      if (bStation) {
        if (b == 'hornilla' && onStation('hornilla').length >= 4) {
          return const Res(false, 'La estufa está llena.', 'info');
        }
        if (b == 'mesa' && onStation('mesa').length >= 4) {
          return const Res(false, 'La mesa está llena.', 'info');
        }
        placed[a] = b;
        order.remove(a);
        order.add(a);
        contents.putIfAbsent(a, () => []);
        return Res(true, 'Pusiste ${ia.dn} en ${stationName(b)}.', 'place');
      }
      // verter de un recipiente a otro
      final ib = itemOf(b);
      if (ib == null || ib.kind != Kind.vessel || placed[b] == null) {
        return Res(false, 'Primero pon ${dn(b)} en su lugar.', 'info');
      }
      final src = contents[a] ?? [];
      if (src.isEmpty) return Res(false, '${ia.dn} está vacío.', 'info');
      final dst = contents.putIfAbsent(b, () => []);
      for (final x in src) {
        dst.add(x);
        where[x] = b;
      }
      src.clear();
      return Res(true, 'Vertiste con cuidado en ${ib.dn}.', 'pour');
    }
    if (ia.kind == Kind.tool) {
      final ld = loaded[a] ?? [];
      if (ld.isEmpty) {
        final ib = itemOf(b);
        if (ib == null || ib.kind != Kind.vessel || placed[b] == null) {
          return Res(false, 'Con ${ia.dn} saca la comida de un recipiente.', 'info');
        }
        final src = contents[b] ?? [];
        final picked = <String>[];
        for (final x in src) {
          final ix = itemOf(x);
          if (ia.all || (ix != null && !ix.liquid && !ix.tiny)) picked.add(x);
        }
        if (picked.isEmpty) return Res(false, 'No hay nada que sacar con ${ia.dn}.', 'info');
        for (final x in picked) {
          src.remove(x);
        }
        loaded[a] = picked;
        return Res(true, 'Sacaste la comida con ${ia.dn}.', 'lift');
      }
      if (bStation) {
        for (final x in ld) {
          where[x] = b;
        }
        loaded[a] = [];
        return Res(true, 'La pusiste en ${stationName(b)}.', 'place');
      }
      final ib = itemOf(b);
      if (ib == null || ib.kind != Kind.vessel || placed[b] == null) {
        return Res(false, 'Primero pon ${dn(b)} en su lugar.', 'info');
      }
      final dst = contents.putIfAbsent(b, () => []);
      for (final x in ld) {
        dst.add(x);
        where[x] = b;
      }
      loaded[a] = [];
      return Res(true, 'Serviste en ${ib.dn}.', 'pour');
    }
    // ingrediente
    if (bStation) {
      where[a] = b;
      if (ia.reuse) where[a] = 'bandeja';
      return Res(true, 'Pusiste ${ia.dn} en ${stationName(b)}.', 'place');
    }
    final ib = itemOf(b);
    if (ib == null || ib.kind != Kind.vessel || placed[b] == null) {
      return Res(false, 'Primero pon ${dn(b)} en su lugar.', 'info');
    }
    contents.putIfAbsent(b, () => []).add(a);
    where[a] = ia.reuse ? 'bandeja' : b;
    final hot = heated(b) && (ia.kind == Kind.ing) && !ia.tiny;
    return Res(true, 'Agregaste ${ia.dn}.', hot ? 'sizzle' : 'add');
  }

  /// Enciende o apaga: x es el recipiente de la hornilla, 'horno' o 'licuadora'.
  Res turn(String x) {
    final lk = _locked();
    if (lk != null) return lk;
    if (x.isEmpty) {
      return const Res(false, 'Esa hornilla está vacía. Pon primero una olla o sartén.', 'info');
    }
    final isOn = lit.contains(x);
    final e = exp;
    if (e == null) return const Res(false, '', 'info');
    if (e.k != SK.turn || e.a != x || e.on == isOn) return _wrong();
    if (e.on && x != 'horno' && placed[x] == null) {
      return Res(false, 'Primero pon ${dn(x)} en su lugar.', 'info');
    }
    final g = _gate();
    if (g != null) return g;
    if (e.on) {
      lit.add(x);
    } else {
      lit.remove(x);
    }
    _advance();
    if (done) return const Res(true, '¡Receta terminada!', 'done');
    return Res(true, e.on ? 'Encendido 🔥' : 'Apagado', 'turn');
  }

  /// Usar un utensilio sobre la tabla o un recipiente (cortar, revolver, amasar...).
  Res tapOn(String tool, String target) {
    final lk = _locked();
    if (lk != null) return lk;
    final it = itemOf(tool);
    if (it == null) return const Res(false, '', 'info');
    if (!taken.contains(tool)) return Res(false, 'Primero toma ${it.dn}.', 'info');
    final e = exp;
    if (e == null) return const Res(false, '', 'info');
    if (e.k != SK.tap || e.a != tool || e.b != target) return _wrong();
    final g = _gate();
    if (g != null) return g;
    tapCount++;
    if (tapCount >= e.n) {
      _advance();
      return done ? const Res(true, '¡Receta terminada!', 'done') : Res(true, '¡Listo!', 'step');
    }
    return Res(true, '${e.n - tapCount} más…', tool == 'cuchillo' ? 'cut' : 'stir');
  }
}

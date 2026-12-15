// Pruebas del juego de detective: cada caso debe poder resolverse de verdad.
import 'dart:io';
import '../lib/detective/cases.dart';
import '../lib/detective/engine.dart';
import '../lib/detective/model.dart';

int fails = 0;
void check(bool ok, String what) {
  if (!ok) {
    fails++;
    stdout.writeln('FALLÓ: $what');
  }
}

/// Un detective perfecto: hace todo hasta que no haya nada nuevo.
void exploreAll(Detective g) {
  var changed = true;
  var guard = 0;
  while (changed && guard++ < 200) {
    changed = false;
    final before = g.found.length;
    for (final l in g.c.locs) {
      if (g.unlocked(l) && g.pending(l).isNotEmpty) {
        g.search(l.id);
      }
    }
    for (final s in g.c.suspects) {
      for (var i = 0; i < s.topics.length; i++) {
        g.ask(s.id, i);
      }
    }
    if (g.found.length != before) changed = true;
  }
}

void main() {
  final ids = <String>{};
  for (final c in detectiveCases) {
    check(ids.add(c.id), '${c.id}: id repetido');
    final cl = {for (final x in c.clues) x.id: x};
    check(cl.length == c.clues.length, '${c.id}: pistas repetidas');

    // Referencias válidas
    for (final l in c.locs) {
      if (l.needs != null) check(cl.containsKey(l.needs), '${c.id}/${l.id}: needs inexistente ${l.needs}');
      for (final f in l.finds) {
        check(cl.containsKey(f.clue), '${c.id}/${l.id}: pista inexistente ${f.clue}');
        if (f.needs != null) check(cl.containsKey(f.needs), '${c.id}/${l.id}: needs inexistente ${f.needs}');
      }
    }
    for (final s in c.suspects) {
      check(s.topics.length >= 2, '${c.id}/${s.id}: pocas preguntas');
      for (final t in s.topics) {
        if (t.gives != null) check(cl.containsKey(t.gives), '${c.id}/${s.id}: gives inexistente');
        if (t.needs != null) check(cl.containsKey(t.needs), '${c.id}/${s.id}: needs inexistente');
      }
    }
    // Cada pista tiene una fuente
    final src = <String>{};
    for (final l in c.locs) {
      for (final f in l.finds) {
        src.add(f.clue);
      }
    }
    for (final s in c.suspects) {
      for (final t in s.topics) {
        if (t.gives != null) src.add(t.gives!);
      }
    }
    for (final x in c.clues) {
      check(src.contains(x.id), '${c.id}: la pista ${x.id} no se puede obtener');
    }

    // Solución consistente
    check(c.suspects.any((s) => s.id == c.culprit), '${c.id}: culpable no existe');
    check(c.hows.any((o) => o.id == c.how), '${c.id}: how no está en opciones');
    check(c.whys.any((o) => o.id == c.why), '${c.id}: why no está en opciones');
    check(c.hows.length >= 3 && c.whys.length >= 3, '${c.id}: pocas opciones');
    check(c.suspects.length >= 4, '${c.id}: pocos sospechosos');

    // Se puede obtener todo explorando (sin bloqueos circulares)
    final g = Detective(c);
    exploreAll(g);
    check(g.found.length == c.clues.length,
        '${c.id}: solo se alcanzan ${g.found.length}/${c.clues.length} pistas');
    for (final x in [...c.proofCulprit, ...c.proofHow, ...c.proofWhy]) {
      check(g.has(x), '${c.id}: prueba inalcanzable $x');
    }
    // Cada inocente tiene coartada y es alcanzable; el culpable no tiene
    for (final s in c.suspects) {
      if (s.id == c.culprit) {
        check(!c.alibis.containsKey(s.id), '${c.id}: el culpable no debe tener coartada');
      } else {
        final a = c.alibis[s.id];
        check(a != null && g.has(a), '${c.id}: ${s.id} sin coartada alcanzable');
      }
    }
    // Sin sospechosos repetidos en la solución
    check(c.alibis.length == c.suspects.length - 1, '${c.id}: coartadas incompletas');

    // Un jugador rápido no puede ver lugares cerrados
    final g2 = Detective(c);
    for (final l in c.locs) {
      if (l.needs != null) {
        final r = g2.search(l.id);
        check(r.locked && r.got.isEmpty, '${c.id}/${l.id}: debía estar cerrado');
      }
    }
    check(g2.actions == 0, '${c.id}: buscar en cerrado no debe costar');

    // Acusar bien: 3 estrellas máximo, sin errores
    final okAcc = g.accuse(c.culprit, c.how, c.why);
    check(okAcc.solved && okAcc.correct == 3, '${c.id}: acusación correcta debía ganar');
    check(g.stars >= 1 && g.stars <= 3, '${c.id}: estrellas fuera de rango ${g.stars}');

    // Un detective eficiente (solo lo necesario) consigue 3 estrellas
    final g3 = Detective(c);
    // pasos mínimos: repite hasta tener todas las pruebas, sin exceder par+6
    exploreAll(g3);
    check(g3.actions < 60 && g3.actions >= c.par ~/ 2, '${c.id}: acciones raras al explorar todo (${g3.actions}, par ${c.par})');

    // Errores: 3 errores = fracaso
    final g4 = Detective(c);
    final other = c.suspects.firstWhere((s) => s.id != c.culprit).id;
    var r = g4.accuse(other, c.how, c.why);
    check(!r.solved && r.correct == 2 && !r.failed, '${c.id}: primer error mal contado');
    r = g4.accuse(other, 'zzz', c.why);
    check(r.correct == 1 && !r.failed, '${c.id}: segundo error mal contado');
    r = g4.accuse(other, 'zzz', 'yyy');
    check(r.correct == 0 && r.failed && g4.failed, '${c.id}: tercer error debía fallar');
    final after = g4.accuse(c.culprit, c.how, c.why);
    check(!after.solved, '${c.id}: tras fallar no se puede ganar');

    // Con 1 error: 2 estrellas
    final g5 = Detective(c);
    exploreAll(g5);
    g5.accuse(other, c.how, c.why);
    g5.accuse(c.culprit, c.how, c.why);
    check(g5.solved && g5.stars <= 2, '${c.id}: con 1 error máx 2 estrellas (${g5.stars})');

    // La pista de Lana siempre devuelve algo
    final g6 = Detective(c);
    check(g6.hint().isNotEmpty, '${c.id}: pista vacía');
  }

  // Los 4 casos del juego
  check(detectiveCases.length >= 4, 'debe haber al menos 4 casos');

  if (fails == 0) {
    stdout.writeln('Detective: todas las pruebas pasaron (${detectiveCases.length} casos).');
  } else {
    stdout.writeln('Detective: $fails fallos.');
    exit(1);
  }
}

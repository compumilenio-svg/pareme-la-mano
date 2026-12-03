// Pruebas de "Cocina divertida": un cocinero automático hace todas las recetas.
import 'dart:io';
import '../lib/cocina/catalog.dart';
import '../lib/cocina/engine.dart';
import '../lib/cocina/model.dart';
import '../lib/cocina/recipes.dart';

int fails = 0;
void check(bool ok, String what) {
  if (!ok) {
    fails++;
    stdout.writeln('FALLÓ: $what');
  }
}

/// Hace la receta completa sin errores. Devuelve el motor al final.
Cook bot(Recipe r, {double fraction = 0.5}) {
  final c = Cook(r);
  c.washHands();
  for (final id in r.needs) {
    final x = c.take(id);
    check(x.ok, '${r.id}: tomar $id (${x.msg})');
  }
  // pasos libres primero (platos, vasos)
  for (var i = 0; i < r.steps.length; i++) {
    final s = r.steps[i];
    if (s.free) {
      final x = c.put(s.a, s.b);
      check(x.ok, '${r.id}: paso libre ${s.a}->${s.b} (${x.msg})');
    }
  }
  var guard = 0;
  while (!c.done && !c.burnt && guard++ < 400) {
    final cur = c.cur;
    if (cur != null && cur.k == SK.wait) {
      final goal = cur.t1 + (cur.t2 - cur.t1) * fraction;
      var g2 = 0;
      while (c.waitT < goal && g2++ < 100000) {
        c.tick(0.05);
      }
    }
    final e = c.exp;
    if (e == null) break;
    Res x;
    switch (e.k) {
      case SK.put:
        x = c.put(e.a, e.b);
        break;
      case SK.turn:
        x = c.turn(e.a);
        break;
      case SK.tap:
        x = const Res(true, '', 'step');
        for (var k = 0; k < e.n; k++) {
          x = c.tapOn(e.a, e.b);
        }
        break;
      case SK.wait:
        x = const Res(false, 'espera inesperada', 'bad');
        break;
    }
    if (!x.ok) {
      check(false, '${r.id}: acción rechazada ${describe(e)} (${x.msg})');
      break;
    }
  }
  return c;
}

void main() {
  check(kRecipes.length >= 30, 'al menos 30 recetas (hay ${kRecipes.length})');
  final ids = <String>{};
  for (final r in kRecipes) {
    check(ids.add(r.id), 'id repetido ${r.id}');
    for (final id in r.needs) {
      check(itemOf(id) != null, '${r.id}: no existe $id en el catálogo');
      if (itemOf(id)?.kind == Kind.ing) {
        check(r.qty.containsKey(id), '${r.id}: falta la cantidad de $id');
      }
    }
    for (final s in r.steps) {
      if (s.k == SK.wait) check(s.t2 > s.t1 && s.t1 >= 0, '${r.id}: tiempos de espera');
    }
  }
  for (final r in kRecipes) {
    final c = bot(r);
    check(c.done, '${r.id}: no terminó');
    check(!c.burnt, '${r.id}: se quemó');
    check(c.stars == 3, '${r.id}: estrellas ${c.stars}');
    check(c.mistakes == 0, '${r.id}: errores ${c.mistakes}');
    check(c.lit.isEmpty, '${r.id}: quedó algo encendido ${c.lit}');
    final served = c.where.values.any((w) => w == 'mesa') ||
        c.placed.values.any((p) => p == 'mesa') ||
        (c.contents.isNotEmpty);
    check(served, '${r.id}: nada servido');
  }

  // ---- pruebas negativas con el huevo frito
  final hf = kRecipes.firstWhere((r) => r.id == 'huevo_frito');
  {
    final c = Cook(hf);
    final x = c.take('huevos');
    check(!x.ok, 'sin lavarse las manos no se puede tomar');
    c.washHands();
    check(!c.take('canela').ok, 'no se toma lo que no se necesita');
    c.take('sarten');
    final y = c.turn('sarten');
    check(!y.ok && c.mistakes == 1, 'encender sin poner la sartén es un error');
  }
  {
    final c = Cook(hf);
    c.washHands();
    for (final id in hf.needs) {
      c.take(id);
    }
    c.put('plato', 'mesa');
    c.put('sarten', 'hornilla');
    c.turn('sarten');
    c.put('aceite', 'sarten');
    final z = c.put('huevos', 'sarten');
    check(!z.ok && z.kind == 'early', 'echar el huevo con el aceite frío se rechaza');
  }
  {
    // se pasa de tiempo -> se quema
    final c = Cook(hf);
    c.washHands();
    for (final id in hf.needs) {
      c.take(id);
    }
    c.put('plato', 'mesa');
    c.put('sarten', 'hornilla');
    c.turn('sarten');
    c.put('aceite', 'sarten');
    for (var i = 0; i < 2000 && !c.burnt; i++) {
      c.tick(0.05);
    }
    check(c.burnt, 'dejar el aceite mucho tiempo lo quema');
  }
  {
    // pasarse un poco quita una estrella pero no quema
    final c = bot(hf, fraction: 1.2);
    check(c.done && !c.burnt, 'pasarse un poco no quema');
    check(c.overcooked && c.stars < 3, 'pasarse un poco quita estrellas');
  }
  if (fails > 0) {
    stdout.writeln('$fails fallos');
    exit(1);
  }
  stdout.writeln('Cocina: ${kRecipes.length} recetas OK');
}

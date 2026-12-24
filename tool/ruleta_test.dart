// Pruebas de la lógica de la "Ruleta de retos" (solo Dart).
import 'dart:math';
import '../lib/ruleta/contenido.dart';

int fails = 0;
void check(bool ok, String msg) {
  if (!ok) {
    fails++;
    print('FALLÓ: $msg');
  }
}

void main() {
  // Contenido
  for (final c in rCategorias) {
    final m = rMazos[c.id];
    check(m != null && m.isNotEmpty, 'mazo ${c.id}');
    if (m == null) continue;
    final textos = <String>{};
    for (final k in m) {
      check(k.texto.trim().length > 8, 'texto corto en ${c.id}: ${k.texto}');
      check(textos.add(k.texto), 'repetida en ${c.id}: ${k.texto}');
      check(k.cat == c.id, 'categoría equivocada: ${k.texto}');
      check(!k.texto.contains('ambos') && !(k.respuesta ?? '').contains('ambos'), 'palabra prohibida');
    }
  }
  for (final k in rMazos['ecuador']!) {
    check((k.respuesta ?? '').isNotEmpty, 'trivia sin respuesta: ${k.texto}');
  }
  check(rMazos['retos']!.length >= 25 && rMazos['preguntas']!.length >= 25, 'suficientes cartas');

  // Baraja sin repetir
  final rng = Random(5);
  final b = RBaraja(rng);
  final n = rMazos['retos']!.length;
  final vistas = <String>{};
  for (var i = 0; i < n; i++) {
    check(vistas.add(b.sacar('retos').texto), 'baraja repitió antes de agotarse');
  }
  check(b.sacar('retos').texto.isNotEmpty, 'baraja se rebaraja');
  final cats = <String, int>{};
  for (var i = 0; i < 3000; i++) {
    final c = b.categoria(['retos', 'preguntas', 'comodin']);
    cats[c] = (cats[c] ?? 0) + 1;
  }
  check((cats['comodin'] ?? 0) < (cats['retos'] ?? 0), 'el comodín sale menos');
  check(b.categoria(['ecuador']) == 'ecuador', 'una sola categoría');

  // Geometría
  for (var np = 2; np <= 12; np++) {
    for (var i = 0; i < np; i++) {
      check(rPersonaEn(rAsiento(i, np), np) == i, 'asiento $i de $np');
    }
    var ang = 0.0;
    for (var t = 0; t < 500; t++) {
      final p = rng.nextInt(np);
      final nuevo = rAnguloFinal(ang, p, np, 4 + rng.nextInt(3), rng);
      check(nuevo > ang + 3 * rTau, 'da varias vueltas');
      check(rPersonaEn(nuevo, np) == p, 'termina en la persona $p de $np (ángulo ${nuevo % rTau})');
      ang = nuevo;
    }
  }
  check((rAsiento(0, 4) - pi).abs() < 1e-9, 'persona 0 abajo');

  // Reparto parejo
  for (var np = 2; np <= 8; np++) {
    final ya = <int>{};
    int? ult;
    final cuenta = List<int>.filled(np, 0);
    for (var t = 0; t < np * 10; t++) {
      final p = rElegir(np, rng, ya, ult);
      if (ya.length == np) ya.clear();
      check(!ya.contains(p), 'repitió dentro de la ronda con $np');
      ya.add(p);
      if (ya.length == np) ya.clear();
      check(p != ult, 'misma persona dos veces seguidas con $np');
      ult = p;
      cuenta[p]++;
    }
    check(cuenta.every((c) => c == 10), 'reparto igual con $np: $cuenta');
  }
  if (fails > 0) {
    print('Ruleta: $fails fallos');
    throw Exception('Fallaron $fails pruebas');
  }
  print('Ruleta: todas las pruebas pasaron');
}

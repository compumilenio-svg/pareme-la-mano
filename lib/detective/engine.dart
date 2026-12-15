// Motor del juego de detective (Dart puro).
import 'model.dart';

class SearchResult {
  final bool locked;
  final List<Find> got; // lo encontrado ahora
  final String msg;
  SearchResult(this.locked, this.got, this.msg);
}

class AskResult {
  final String answer;
  final Clue? clue;
  final bool locked;
  AskResult(this.answer, this.clue, this.locked);
}

class AccuseResult {
  final int correct; // 0..3
  final bool solved, failed;
  final int stars;
  AccuseResult(this.correct, this.solved, this.failed, this.stars);
}

class Detective {
  static const int maxWrong = 3;

  final CaseData c;
  final List<String> order = []; // pistas en el orden en que se hallaron
  final Set<String> found = {};
  final Set<String> _done = {};
  int actions = 0;
  int wrong = 0;
  int hints = 0;
  bool solved = false, failed = false;
  int stars = 0;

  Detective(this.c);

  bool has(String clueId) => found.contains(clueId);

  bool unlocked(Loc l) => l.needs == null || found.contains(l.needs);

  List<Find> pending(Loc l) => l.finds
      .where((f) => !found.contains(f.clue) && (f.needs == null || found.contains(f.needs)))
      .toList();

  void _add(String id) {
    if (found.add(id)) order.add(id);
  }

  /// Busca en un lugar. Cuesta 1 acción solo si se encuentra algo nuevo.
  SearchResult search(String locId) {
    final l = c.loc(locId);
    if (!unlocked(l)) return SearchResult(true, const [], l.lockedMsg);
    final p = pending(l);
    if (p.isEmpty) {
      return SearchResult(false, const [],
          'Lana huele cada rincón… por ahora no hay nada nuevo aquí. Quizá necesites otra pista.');
    }
    actions++;
    for (final f in p) {
      _add(f.clue);
    }
    return SearchResult(false, p, '');
  }

  /// Interroga a un sospechoso. Cuesta 1 acción la primera vez que obtiene una respuesta distinta.
  AskResult ask(String suspectId, int topic) {
    final s = c.suspect(suspectId);
    final t = s.topics[topic];
    final ok = t.needs == null || found.contains(t.needs);
    final key = '$suspectId:$topic:${ok ? 1 : 0}';
    if (_done.add(key)) actions++;
    if (!ok) return AskResult(t.aLocked, null, true);
    Clue? cl;
    if (t.gives != null) {
      _add(t.gives!);
      cl = c.clue(t.gives!);
    }
    return AskResult(t.a, cl, false);
  }

  /// ¿Hay algo nuevo por hacer con este sospechoso?
  bool newToAsk(Suspect s) {
    for (var i = 0; i < s.topics.length; i++) {
      final t = s.topics[i];
      final ok = t.needs == null || found.contains(t.needs);
      if (!_done.contains('${s.id}:$i:${ok ? 1 : 0}')) return true;
    }
    return false;
  }

  /// Pista de Lana: dice qué hacer ahora. Cuesta 2 acciones.
  String hint() {
    hints++;
    actions += 2;
    for (final l in c.locs) {
      if (unlocked(l) && pending(l).isNotEmpty) {
        return 'Lana mueve la nariz hacia ${l.emoji} ${l.name}: ahí aún hay algo por descubrir.';
      }
    }
    for (final s in c.suspects) {
      for (var i = 0; i < s.topics.length; i++) {
        final t = s.topics[i];
        final ok = t.needs == null || found.contains(t.needs);
        if (!_done.contains('${s.id}:$i:${ok ? 1 : 0}') && ok) {
          return 'Lana mira fijamente a ${s.emoji} ${s.name}: quizá deba preguntarle "${t.q}"';
        }
      }
    }
    for (final l in c.locs) {
      if (!unlocked(l)) {
        final n = c.clue(l.needs!).name;
        return 'Lana mira la puerta de ${l.emoji} ${l.name}: necesitas la pista "$n".';
      }
    }
    return 'Lana cree que ya tienes todo lo necesario. ¡Es hora de acusar!';
  }

  int get total => c.clues.length;

  /// Acusa. Devuelve cuántas partes (culpable, cómo, por qué) son correctas.
  AccuseResult accuse(String culprit, String how, String why) {
    if (solved || failed) return AccuseResult(0, solved, failed, stars);
    var ok = 0;
    if (culprit == c.culprit) ok++;
    if (how == c.how) ok++;
    if (why == c.why) ok++;
    if (ok == 3) {
      solved = true;
      var s = 3 - wrong;
      if (actions > c.par + 6) s -= 1;
      if (hints > 1) s -= 1;
      stars = s < 1 ? 1 : s;
      return AccuseResult(3, true, false, stars);
    }
    wrong++;
    if (wrong >= maxWrong) {
      failed = true;
      stars = 0;
    }
    return AccuseResult(ok, false, failed, 0);
  }
}

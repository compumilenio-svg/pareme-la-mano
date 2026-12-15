// Lana, la oveja detective: modelo de datos de los casos.
// Código Dart puro (sin Flutter) para poder probarlo en CI.

/// Una pista que se guarda en la libreta.
class Clue {
  final String id, emoji, name, text;
  Clue(this.id, this.emoji, this.name, this.text);
}

/// Algo que se encuentra al buscar en un lugar.
class Find {
  final String clue; // id de la pista que da
  final String story; // lo que cuenta Lana al encontrarla
  final String? needs; // pista previa necesaria para verla
  Find(this.clue, this.story, {this.needs});
}

class Loc {
  final String id, emoji, name, desc;
  final List<Find> finds;
  final String? needs; // pista necesaria para entrar
  final String lockedMsg;
  Loc(this.id, this.emoji, this.name, this.desc, this.finds,
      {this.needs, this.lockedMsg = 'Está cerrado. Aún no tienes motivo para entrar.'});
}

/// Una pregunta que se le puede hacer a un sospechoso.
class Topic {
  final String q, a;
  final String aLocked; // respuesta cuando aún no tienes la pista necesaria
  final String? gives; // pista que se obtiene
  final String? needs; // pista con la que se le "confronta"
  Topic(this.q, this.a,
      {this.aLocked = 'No tengo nada más que decir sobre eso.', this.gives, this.needs});
}

class Suspect {
  final String id, emoji, name, role, bio;
  final List<Topic> topics;
  Suspect(this.id, this.emoji, this.name, this.role, this.bio, this.topics);
}

class Opt {
  final String id, emoji, label;
  Opt(this.id, this.emoji, this.label);
}

class CaseData {
  final String id, title, emoji, intro, solution, howLabel, whyLabel;
  final int level; // 1 fácil, 2 medio, 3 difícil
  final int par; // acciones esperadas para 3 estrellas
  final List<Clue> clues;
  final List<Loc> locs;
  final List<Suspect> suspects;
  final String culprit, how, why;
  final List<Opt> hows, whys;
  // Pistas que demuestran cada parte de la solución (las usa la prueba).
  final List<String> proofCulprit, proofHow, proofWhy;
  // Pista que descarta a cada inocente.
  final Map<String, String> alibis;

  CaseData({
    required this.id,
    required this.title,
    required this.emoji,
    required this.level,
    required this.par,
    required this.intro,
    required this.solution,
    required this.clues,
    required this.locs,
    required this.suspects,
    required this.culprit,
    required this.how,
    required this.why,
    required this.hows,
    required this.whys,
    required this.proofCulprit,
    required this.proofHow,
    required this.proofWhy,
    required this.alibis,
    this.howLabel = '¿Cómo lo hizo?',
    this.whyLabel = '¿Por qué lo hizo?',
  });

  Clue clue(String id) => clues.firstWhere((c) => c.id == id);
  Loc loc(String id) => locs.firstWhere((l) => l.id == id);
  Suspect suspect(String id) => suspects.firstWhere((s) => s.id == id);
}

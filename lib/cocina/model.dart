// Modelo de "Cocina divertida": categorías, objetos, pasos y recetas.

enum Cat { desayuno, entrada, sopa, guarnicion, fuerte, jugo, postre }

const Map<Cat, String> catNames = {
  Cat.desayuno: 'Desayunos',
  Cat.entrada: 'Entradas',
  Cat.sopa: 'Sopas',
  Cat.guarnicion: 'Acompañantes',
  Cat.fuerte: 'Platos fuertes',
  Cat.jugo: 'Jugos y batidos',
  Cat.postre: 'Postres',
};

const Map<Cat, String> catEmoji = {
  Cat.desayuno: '🍳',
  Cat.entrada: '🥗',
  Cat.sopa: '🍲',
  Cat.guarnicion: '🍚',
  Cat.fuerte: '🍗',
  Cat.jugo: '🥤',
  Cat.postre: '🍰',
};

enum Kind { ing, vessel, tool }

/// Un objeto de la cocina: ingrediente, recipiente o utensilio.
class Item {
  final String id;
  final String name;
  final String art; // el, la, los, las
  final String emoji;
  final Kind kind;
  final String store; // refri, alacena, frutero, cajon, gabinete, fregadero
  final bool liquid; // líquidos: no se sacan con utensilios sólidos
  final bool tiny; // condimentos: no se ven en el recipiente
  final bool all; // el cucharón saca también los líquidos
  const Item(this.id, this.name, this.art, this.emoji, this.kind, this.store,
      {this.liquid = false, this.tiny = false, this.all = false});

  /// Se puede volver a usar sin tomarlo otra vez (sal, aceite, agua...).
  bool get reuse => liquid || tiny;
  String get dn => '$art $name';
}

/// Lugares donde se pone algo.
const Set<String> stations = {'hornilla', 'horno', 'tabla', 'mesa'};

bool isStation(String id) => stations.contains(id);

String stationName(String id) {
  switch (id) {
    case 'hornilla':
      return 'la hornilla';
    case 'horno':
      return 'el horno';
    case 'tabla':
      return 'la tabla de cortar';
    case 'mesa':
      return 'la mesa';
  }
  return id;
}

enum SK { put, turn, tap, wait }

/// Un paso de la receta.
class Step {
  final SK k;
  final String a; // objeto (o recipiente que se enciende)
  final String b; // destino
  final bool on; // turn: encender / apagar
  final int n; // tap: cuántos toques; turn horno: temperatura
  final double t1; // wait: desde cuándo está listo (segundos de juego)
  final double t2; // wait: hasta cuándo está en su punto
  final String say; // texto del paso
  final String real; // tiempo real aproximado
  final String vessel; // wait: recipiente que debe estar encendido ('' = sin fuego)
  final bool free; // se puede hacer antes, en cualquier momento (platos, vasos)
  const Step(this.k,
      {this.a = '',
      this.b = '',
      this.on = true,
      this.n = 1,
      this.t1 = 0,
      this.t2 = 0,
      this.say = '',
      this.real = '',
      this.vessel = '',
      this.free = false});
}

class Recipe {
  final String id;
  final String name;
  final String emoji;
  final Cat cat;
  final int level; // 1 fácil, 2 medio, 3 difícil
  final String tip;
  final List<Step> steps;
  final Map<String, String> qty; // cantidades exactas de cada ingrediente
  const Recipe(this.id, this.name, this.emoji, this.cat, this.level, this.tip, this.steps,
      {this.qty = const {}});

  /// Objetos que hay que tomar, en el orden en que se usan.
  List<String> get needs {
    final out = <String>[];
    void add(String id) {
      if (id.isEmpty || isStation(id) || id == 'manos') return;
      if (!out.contains(id)) out.add(id);
    }

    for (final s in steps) {
      switch (s.k) {
        case SK.put:
          add(s.a);
          add(s.b);
          break;
        case SK.tap:
          add(s.a);
          add(s.b);
          break;
        case SK.turn:
          add(s.a);
          break;
        case SK.wait:
          break;
      }
    }
    return out;
  }
}

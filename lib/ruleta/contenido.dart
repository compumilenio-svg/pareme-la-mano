// Contenido y lógica pura de la "Ruleta de retos" (sin Flutter, se prueba en tool/ruleta_test.dart).
import 'dart:math';

class RCat {
  final String id, nombre, emoji;
  final int color;
  const RCat(this.id, this.nombre, this.emoji, this.color);
}

const List<RCat> rCategorias = [
  RCat('retos', 'Retos', '🎯', 0xFFE53935),
  RCat('preguntas', 'Preguntas', '❓', 0xFF1E88E5),
  RCat('ecuador', 'Ecuador', '🇪🇨', 0xFFF9A825),
  RCat('mimica', 'Mímica', '🎭', 0xFF8E24AA),
  RCat('votacion', 'Votación', '🗳️', 0xFF00897B),
  RCat('comodin', 'Comodín', '🃏', 0xFFF4511E),
];

class RCard {
  final String cat, texto;
  final String? respuesta;
  const RCard(this.cat, this.texto, [this.respuesta]);
}

const List<String> _retos = [
  'Imita a un animal hasta que alguien adivine cuál es.',
  'Canta el coro de tu canción favorita.',
  'Baila 15 segundos sin música.',
  'Habla con acento costeño (o serrano) durante tu próxima ronda.',
  'Cuenta un chiste. Si nadie se ríe, repites.',
  'Di un trabalenguas rápido sin equivocarte: "Tres tristes tigres tragaban trigo en un trigal".',
  'Haz tu mejor cara de sorpresa y mantenla 10 segundos.',
  'Cuenta de 1 a 20 saltando en un pie.',
  'Imita a alguien de la mesa hasta que lo adivinen.',
  'Haz 10 sentadillas.',
  'Di tres cosas buenas de la persona que está a tu derecha.',
  'Inventa un eslogan publicitario para un objeto que veas en la mesa.',
  'Habla como locutor de noticias contando lo que pasó hoy.',
  'Cuenta tu anécdota más vergonzosa.',
  'Haz una declaración de amor exagerada a tu comida favorita.',
  'Camina como modelo de pasarela de un lado al otro.',
  'Di el abecedario al revés lo más lejos que puedas.',
  'Haz reír a alguien de la mesa en 20 segundos sin tocarlo.',
  'Inventa un baile nuevo y enséñaselo a los demás.',
  'Habla en voz de robot hasta tu próximo turno.',
  'Haz un aplauso con los ojos cerrados y los dos brazos arriba, sin soltar la risa.',
  'Cuenta qué harías si ganaras un millón de dólares mañana.',
  'Di tu nombre completo al revés.',
  'Imita el sonido de tres cosas: un carro, una licuadora y una gallina.',
  'Haz una pose de estatua durante 15 segundos.',
  'Recita un refrán ecuatoriano y explica qué significa.',
  'Dile algo bonito a la persona de enfrente, mirándola a los ojos.',
  'Cuenta un recuerdo de tu niñez que te dé risa.',
  'Haz tu mejor imitación de un bebé llorando de risa.',
  'Intercambia un accesorio (reloj, gorra, collar) con alguien hasta el final del juego.',
];

const List<String> _preguntas = [
  '¿Cuál es el mejor viaje que has hecho?',
  '¿Qué comida no podrías dejar de comer nunca?',
  '¿Cuál fue tu primer trabajo?',
  '¿Qué superpoder elegirías y por qué?',
  '¿A qué famoso te gustaría conocer?',
  '¿Cuál es tu mayor miedo gracioso (arañas, payasos, cucarachas…)?',
  '¿Qué canción te hace llorar o te da nostalgia?',
  '¿Qué harías si fueras presidente por un día?',
  '¿Cuál es tu mejor recuerdo de la escuela o el colegio?',
  '¿Qué cosa compraste que resultó ser una pérdida de plata?',
  '¿Cuál es tu película favorita y por qué?',
  '¿Qué te gustaría aprender si tuvieras tiempo libre?',
  '¿Con quién de la mesa te irías de viaje al fin del mundo?',
  '¿Cuál es la comida más rara que has probado?',
  '¿Qué sería lo primero que harías si te quedaras sin celular una semana?',
  '¿Qué apodo tenías de niño?',
  '¿Cuál es el mejor consejo que te han dado?',
  '¿Qué lugar de Ecuador recomendarías visitar sí o sí?',
  '¿Qué es lo más valiente que has hecho?',
  '¿Cuál es tu plan perfecto para un domingo?',
  '¿A qué época de la historia viajarías?',
  '¿Qué es lo que más te gusta de la gente de la mesa?',
  '¿Qué hábito te gustaría quitarte?',
  '¿Cuál fue tu mejor cumpleaños?',
  '¿Qué es lo más loco que harías por un millón de dólares?',
  '¿Cuál es la mentira piadosa que más has dicho?',
  '¿Qué cosa te da más risa y no sabes por qué?',
  '¿Si pudieras vivir en otro país, cuál sería?',
  '¿Qué cosa te gustaría que inventaran ya?',
  '¿Cuál es tu plato típico ecuatoriano favorito?',
];

const List<RCard> _ecuador = [
  RCard('ecuador', '¿Cuál es el pico más alto de Ecuador?', 'El Chimborazo (6.263 m).'),
  RCard('ecuador', '¿Cuál es la moneda oficial de Ecuador?', 'El dólar estadounidense.'),
  RCard('ecuador', '¿Cuántas provincias tiene Ecuador?', '24 provincias.'),
  RCard('ecuador', '¿En qué ciudad está el Malecón 2000?', 'En Guayaquil.'),
  RCard('ecuador', '¿Qué archipiélago ecuatoriano inspiró a Darwin?', 'Las islas Galápagos.'),
  RCard('ecuador', '¿Cuál es la capital de Manabí?', 'Portoviejo.'),
  RCard('ecuador', '¿Qué ciudad es conocida como la de las flores y las frutas?', 'Ambato.'),
  RCard('ecuador', '¿Cuál es la capital de la provincia de Imbabura?', 'Ibarra.'),
  RCard('ecuador', '¿Cuál es la capital de la provincia del Azuay?', 'Cuenca.'),
  RCard('ecuador', '¿Qué línea imaginaria divide la Tierra y pasa por Ecuador?', 'La línea ecuatorial.'),
  RCard('ecuador', '¿Qué océano baña la costa ecuatoriana?', 'El océano Pacífico.'),
  RCard('ecuador', '¿Cuál es la cordillera que atraviesa Ecuador de norte a sur?', 'Los Andes.'),
  RCard('ecuador', '¿Qué animal enorme y longevo es símbolo de Galápagos?', 'La tortuga gigante.'),
  RCard('ecuador', '¿De qué animal es el hornado?', 'De cerdo.'),
  RCard('ecuador', '¿Cuál es la ciudad más poblada del Ecuador?', 'Guayaquil.'),
  RCard('ecuador', '¿Qué sopa guayaquileña de pescado, yuca y cebolla es famosa para la resaca?', 'El encebollado.'),
  RCard('ecuador', '¿Qué ave aparece en el escudo nacional?', 'El cóndor.'),
  RCard('ecuador', '¿En qué año fue el Primer Grito de Independencia de Quito?', 'En 1809 (10 de agosto).'),
  RCard('ecuador', '¿Cómo se llama el famoso sombrero de paja toquilla que se teje en Montecristi?', 'Sombrero de paja toquilla (conocido como "Panama hat").'),
  RCard('ecuador', '¿Cuál es la capital de Ecuador?', 'Quito.'),
];

const List<String> _mimica = [
  'Actúa una película sin hablar hasta que la adivinen.',
  'Actúa un animal de Galápagos (tortuga, iguana, pingüino).',
  'Actúa a alguien cocinando una receta ecuatoriana.',
  'Actúa a alguien jugando fútbol y metiendo un golazo.',
  'Actúa a alguien tratando de armar un mueble sin instrucciones.',
  'Actúa a alguien bailando en una fiesta de pueblo.',
  'Actúa a una persona dando una caminata en el páramo con mucho frío.',
  'Actúa a un profesor regañando a la clase.',
  'Actúa a alguien tratando de subir al bus lleno en hora pico.',
  'Actúa a un bebé aprendiendo a caminar.',
  'Actúa a un cantante famoso en pleno concierto.',
  'Actúa a alguien atrapado en un ascensor.',
  'Actúa a una persona regateando en el mercado.',
  'Actúa a un superhéroe con un superpoder muy inútil.',
  'Actúa una profesión sin hablar y que los demás adivinen cuál es.',
  'Actúa a alguien que ve un fantasma por primera vez.',
  'Actúa una escena de la vida diaria del pasado, como lavar a mano en el río.',
  'Actúa a un mesero muy torpe llevando muchos platos.',
  'Actúa a un deportista olímpico: elige el deporte.',
  'Actúa a alguien que se queda dormido en plena reunión.',
];

const List<String> _votacion = [
  '¿Quién es más probable que se quede dormido en una fiesta? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que llegue tarde a su propia boda? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que gane la lotería y la pierda toda? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que se pierda en su propia ciudad? A la cuenta de tres, todos señalan.',
  '¿Quién es el mejor cocinero de la mesa? A la cuenta de tres, todos señalan.',
  '¿Quién es el más gracioso del grupo? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que llore viendo una película? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que se haga famoso? A la cuenta de tres, todos señalan.',
  '¿Quién baila mejor? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que olvide un cumpleaños? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que viva en otro país? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que se vuelva millonario? A la cuenta de tres, todos señalan.',
  '¿Quién tiene el peor sentido de orientación? A la cuenta de tres, todos señalan.',
  '¿Quién es el más puntual? A la cuenta de tres, todos señalan.',
  '¿Quién es el más tranquilo en una emergencia? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que adopte diez mascotas? A la cuenta de tres, todos señalan.',
  '¿Quién es el más dormilón? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que cante en el karaoke sin que se lo pidan? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que escriba un libro? A la cuenta de tres, todos señalan.',
  '¿Quién es más probable que se quede a vivir en una playa? A la cuenta de tres, todos señalan.',
];

const List<String> _comodin = [
  '🛡️ ¡Salvado! No haces nada esta vez.',
  '👉 Elige a otra persona para que haga el reto por ti.',
  '👥 Todos hacen el reto contigo: invéntalo tú.',
  '🔁 Tira otra vez a otra persona: gira de nuevo.',
  '👑 Eres el rey o la reina: pon un reto a quien quieras.',
  '🎁 Premio: elige a alguien para que te dé un aplauso de pie.',
  '🤝 Cambia de lugar con la persona que quieras.',
  '🗣️ Di un halago sincero a cada persona de la mesa.',
];

List<RCard> _mk(String cat, List<String> l) => [for (final t in l) RCard(cat, t)];

final Map<String, List<RCard>> rMazos = {
  'retos': _mk('retos', _retos),
  'preguntas': _mk('preguntas', _preguntas),
  'ecuador': List<RCard>.of(_ecuador),
  'mimica': _mk('mimica', _mimica),
  'votacion': _mk('votacion', _votacion),
  'comodin': _mk('comodin', _comodin),
};

RCat rCat(String id) => rCategorias.firstWhere((c) => c.id == id);

/// Baraja sin repetir: cada categoría tiene su mazo mezclado y solo se vuelve a mezclar al agotarse.
class RBaraja {
  final Random rng;
  final Map<String, List<RCard>> _pila = {};
  RBaraja(this.rng);

  RCard sacar(String cat) {
    var p = _pila[cat];
    if (p == null || p.isEmpty) {
      p = List<RCard>.of(rMazos[cat]!)..shuffle(rng);
      _pila[cat] = p;
    }
    return p.removeLast();
  }

  /// Elige una categoría al azar entre las activas; el comodín sale menos veces.
  String categoria(List<String> activas) {
    final pesos = [for (final c in activas) c == 'comodin' ? 1 : 4];
    final total = pesos.fold<int>(0, (a, b) => a + b);
    var r = rng.nextInt(total);
    for (var i = 0; i < activas.length; i++) {
      if (r < pesos[i]) return activas[i];
      r -= pesos[i];
    }
    return activas.last;
  }
}

// ---------------------------------------------------------------------
// Geometría de la ruleta. Ángulos en radianes, en sentido horario, 0 = arriba.
// La persona 0 se sienta abajo (junto a quien tiene el teléfono).
// ---------------------------------------------------------------------

const double rTau = 2 * pi;

double rNorm(double a) {
  final r = a % rTau;
  return r < 0 ? r + rTau : r;
}

/// Ángulo central de la persona [i] de [n].
double rAsiento(int i, int n) => rNorm(pi + rTau * i / n);

/// Persona a la que apunta la flecha con el ángulo [a].
int rPersonaEn(double a, int n) {
  final rel = rNorm(a - pi);
  return ((rel / (rTau / n)).round()) % n;
}

/// Ángulo final de la flecha: parte de [actual], da [vueltas] y termina dentro del sector de [persona].
double rAnguloFinal(double actual, int persona, int n, int vueltas, Random rng) {
  final holgura = (pi / n) * 0.7;
  final objetivo = rAsiento(persona, n) + (rng.nextDouble() * 2 - 1) * holgura;
  final falta = rNorm(objetivo - actual);
  return actual + vueltas * rTau + falta;
}

/// Elige quién sale. Con [parejo], nadie repite hasta que todos hayan salido; tampoco sale la misma persona dos veces seguidas.
int rElegir(int n, Random rng, Set<int> yaSalieron, int? ultima, {bool parejo = true}) {
  final todos = List<int>.generate(n, (i) => i);
  var cand = parejo ? todos.where((i) => !yaSalieron.contains(i)).toList() : todos;
  if (cand.isEmpty) cand = todos;
  if (n > 1 && ultima != null && cand.length > 1) {
    final sin = cand.where((i) => i != ultima).toList();
    if (sin.isNotEmpty) cand = sin;
  }
  return cand[rng.nextInt(cand.length)];
}

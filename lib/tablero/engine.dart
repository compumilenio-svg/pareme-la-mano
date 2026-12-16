// "Magnate": juego de tablero con dados (tipo Monopoly) ambientado en Ecuador (USD).
// Se empieza SIN dinero. Motor determinista (semilla) y puro Dart.
import 'dart:math';

const int tBoard = 36;
const int tSalary = 470; // Sueldo Básico Unificado (SBU) de Ecuador, por vuelta (mes)
const double tIess = 0.0945; // aporte personal al IESS (empleados)
const int tSubsidy = 200; // subsidio si no tienes empleo
const int tFood = 130;
const int tServices = 40;
const int tTransport = 40;
const int tCarCost = 110; // gasolina, matrícula y mantenimiento (auto usado) por vuelta
const int tCarCostNew = 180; // auto nuevo
const int tPhonePlan = 25; // plan del smartphone por mes
const int tPhonePrice = 800;
const int tCarUsed = 6000, tCarNew = 18000, tDepto = 45000, tCasa = 85000;
const double tSaveRate = 0.0058; // banco ≈ 7% anual
const double tPolizaRate = 0.0072; // póliza / cooperativa ≈ 9% anual
const int tAdsSocial = 200, tAdsMedia = 900, tAdsMediaMonthly = 60;
const int tContador = 300;
const int tBail = 600; // fianza del emprendedor
const int tRent = 130; // arriendo si no tienes vivienda propia
const int tCarPrice = 2800;
const int tEduCost = 400;
const int tGigPay = 220;
const int tImportCost = 600;
const int tStaffCost = 400; // costo de contratar
const int tStaffGain = 300; // lo que aporta un empleado al negocio por mes
const int tStaffWage = 230; // sueldo + décimos + IESS patronal por mes
const double tTaxRate = 0.15;
const Map<String, int> tPremium = {'salud': 35, 'negocio': 60, 'legal': 25};
const List<List<int>> tGroups = [
  [3, 11, 30],
  [19, 25],
  [6, 14, 22],
  [29, 32],
];
const List<String> tGroupNames = ['Residencial', 'Terrenos y oficinas', 'Negocios de barrio', 'Marketing y franquicias'];
const List<double> tRentMult = [1, 2.5, 5, 8, 11, 15];
const int tJailFee = 150;
int tGroupOf(int sq) => tGroups.indexWhere((g) => g.contains(sq));

const Map<String, List<String>> tRoleNotes = {
  'start': ['Tu sueldo llega aquí cada mes.', 'Aquí se liquidan las ganancias de tus negocios.'],
  'job': ['Pides un ascenso: tu sueldo sube \$40 (hasta 3 veces).', 'Si tu negocio no despega, puedes emplearte.'],
  'mall': ['Con tu sueldo fijo el banco financia casa y auto con 20% de entrada.', 'Con tus negocios tienes ingresos para pagar cuotas, pero cuida tu flujo de caja.'],
  'crisis': ['Te despiden: pierdes tu empleo y tu sueldo hasta conseguir otro.', 'Uno de tus negocios quiebra: lo pierdes (con seguro del negocio recuperas más).'],
  'jail': ['Te detienen por una infracción grave o un juicio de alimentos: multa y pierdes 2 turnos.', 'Te detienen por evasión al SRI o por no afiliar al IESS: multa o fianza.'],
  'gig': ['Horas extra: +\$220.', 'Cliente freelance: +\$300.'],
  'bank': ['Ahorra una parte de tu sueldo cada mes.', 'Guarda un colchón para los meses malos del negocio.'],
  'loan': ['Tu sueldo respalda el crédito (+\$800 de límite).', 'Tu negocio respalda el crédito (+\$800 de límite).'],
  'edu': ['Tu sueldo sube 20% por cada nivel.', 'Tus negocios ganan 10% más por cada nivel.'],
  'prop': ['Con sueldo fijo el banco pide solo 10% de entrada.', 'Entrada del 20% para comprar con crédito.'],
  'biz': ['Pagas el precio completo.', '15% de descuento: conoces el negocio.'],
  'tax': ['Tu empresa retiene el impuesto de tu sueldo: deduces 20% con seguro de salud o estudios.', 'Tú declaras tus ingresos y cobras IVA: evadir es tentador, pero muy arriesgado.'],
  'health': ['La seguridad social baja la consulta a \$60.', 'Sin seguro pagas \$150.'],
  'ins': ['El seguro de salud te cuesta solo \$15 al mes.', 'El seguro del negocio te protege de incendios y ciberataques.'],
  'event': ['Puede haber despidos o ascensos.', 'Puede irse un cliente o llegar un gran contrato.'],
};

const Map<String, String> tInsName = {'salud': '🩺 Seguro de salud', 'negocio': '🏢 Seguro del negocio', 'legal': '⚖️ Seguro legal'};

class TSq {
  final String kind, emoji, name, desc;
  final int cost, income, landing;
  const TSq(this.kind, this.emoji, this.name, this.desc, {this.cost = 0, this.income = 0, this.landing = 0});
  bool get ownable => kind == 'prop' || kind == 'biz';
}

const List<TSq> tSquares = [
  TSq('start', '🏁', 'SALIDA', 'Cada vez que pasas por aquí termina el mes: cobras sueldo, rentas y ganancias, y pagas gastos, intereses y seguros.'),
  TSq('job', '💼', 'Empleo', 'Aquí consigues un empleo con sueldo fijo cada mes. ¡Sin empleo solo recibes un pequeño subsidio!'),
  TSq('shop', '🛒', 'Supermercado', 'Compras extra del hogar. Los gastos pequeños y frecuentes también se acumulan.'),
  TSq('prop', '🏘️', 'Cuartos de renta', 'Un edificio de cuartos: los arriendas y cobras renta cada mes (ingreso pasivo).', cost: 2000, income: 70, landing: 160),
  TSq('event', '🎴', 'Evento', 'Sucede algo del mundo real: crisis, pandemia, premios, emergencias…'),
  TSq('bank', '🏦', 'Banco', 'Ahorra con un interés de ≈7% anual o saca tu dinero. El ahorro te protege de las emergencias.'),
  TSq('biz', '🏪', 'Tienda de barrio', 'Un negocio barato. Te da ganancias cada mes; puedes contratar empleados y pagar publicidad.', cost: 1200, income: 90, landing: 70),
  TSq('edu', '🎓', 'Educación', 'Estudiar cuesta, pero sube tu sueldo para siempre y mejora tu crédito.'),
  TSq('loan', '💳', 'Préstamo', 'Pide dinero prestado. Úsalo para invertir, no para gastar: los intereses se pagan cada mes.'),
  TSq('jail', '⛓️', 'Cárcel (de visita)', 'Solo estás de visita. Cuidado con la casilla "Ve a la cárcel": la tarjeta de tu rol dice el motivo y la multa.'),
  TSq('health', '🏥', 'Salud', 'Una consulta médica. Con seguro de salud casi no pagas.'),
  TSq('prop', '🏠', 'Casita de renta', 'Una casa pequeña para arrendar. Renta mejor que los cuartos.', cost: 3500, income: 120, landing: 280),
  TSq('stock', '📈', 'Bolsa de valores', 'Bolsa de Quito/Guayaquil. Al caer, el dado de mercado puede darte +50% o -40% en el precio.'),
  TSq('gig', '🛠️', 'Trabajo extra', 'Un trabajito por cuenta propia: dinero rápido sin empleo.'),
  TSq('biz', '🍲', 'Restaurante de encebollados', 'Mucha gente y mucho gasto. Rinde más, pero sufre en crisis.', cost: 2200, income: 160, landing: 120),
  TSq('event', '🎴', 'Evento', 'Sucede algo del mundo real.'),
  TSq('clothes', '👕', 'Ropa y gustos', 'Un gusto personal: da felicidad, pero no es una inversión.'),
  TSq('ins', '🛡️', 'Seguros', 'Contrata o cancela seguros de salud, negocio y legal. Cuestan poco al mes.'),
  TSq('rest', '🏖️', 'Descanso / Fondo común', 'Vacaciones. Además cobras el fondo común: lo que se juntó de impuestos y multas de todos.'),
  TSq('prop', '🌳', 'Terreno', 'Un terreno: renta poco, pero su precio sube con el tiempo.', cost: 1500, income: 30, landing: 100),
  TSq('import', '🚢', 'Importadora', 'Compra mercadería barata en el exterior para venderla luego en el Mercado.'),
  TSq('crisis', '📭', 'Despido / Quiebra', 'Una dura lección: si eres empleado te despiden y pierdes tu trabajo; si tienes un negocio, quiebra y lo pierdes. Un seguro del negocio ayuda a recuperar algo.'),
  TSq('biz', '🛒', 'Tienda en línea', 'Vendes por internet. Cuidado con los ciberataques.', cost: 1600, income: 110, landing: 80),
  TSq('crypto', '₿', 'Criptomonedas', 'Muy riesgosas. Al caer, el dado de mercado puede darte +50% o -40% en el precio.'),
  TSq('car', '🚗', 'Concesionario', 'Compra un auto usado (\$6.000) o nuevo (\$18.000). Da estatus, pero pierde valor y cuesta mantenerlo cada mes.'),
  TSq('prop', '🏬', 'Oficinas', 'Edificio de oficinas: renta alta.', cost: 4500, income: 160, landing: 360),
  TSq('market', '📦', 'Mercado', 'Aquí vendes la mercadería que importaste.'),
  TSq('gojail', '🚔', 'Ve a la cárcel', 'Detención: pierdes 2 turnos y pagas una multa según tu rol (voltea la tarjeta para ver el motivo).'),
  TSq('event', '🎴', 'Evento', 'Sucede algo del mundo real.'),
  TSq('biz', '📣', 'Agencia de Marketing', 'Negocio VIP: necesitas 1 punto de Estatus (un smartphone, por ejemplo). Muy volátil.', cost: 3500, income: 150, landing: 200),
  TSq('prop', '🏝️', 'Cabaña de playa', 'Propiedad de lujo con renta alta.', cost: 6500, income: 220, landing: 520),
  TSq('tax', '🧾', 'SRI (Impuestos)', 'El SRI cobra impuesto a la renta (y el IVA del 15% va incluido en tus compras). Un Contador Tributario reduce el pago a la mitad. Evadir es un delito.'),
  TSq('biz', '☕', 'Franquicia de Cafetería', 'Negocio VIP: necesitas 2 puntos de Estatus (smartphone, auto, casa…). Ganancias estables.', cost: 3000, income: 170, landing: 150),
  TSq('mall', '🛍️', 'Centro comercial', 'Quicentro, Mall del Sol, San Marino: smartphone, auto, departamento o casa. Dan estatus, pero suben tus gastos mensuales.'),
  TSq('event', '🎴', 'Evento', 'Sucede algo del mundo real.'),
  TSq('bank', '🏛️', 'Cooperativa (Póliza)', 'Póliza de acumulación: ahorro seguro que rinde ≈9% anual.'),
];

/// Volatilidad (por mes) de cada negocio según el nombre del cuadrado.
double _vol(int sq) {
  switch (sq) {
    case 29:
      return 0.40;
    case 14:
      return 0.20;
    case 22:
      return 0.18;
    default:
      return 0.12;
  }
}

class TEvent {
  final String id, emoji, title, desc, lesson;
  final bool global;
  const TEvent(this.id, this.emoji, this.title, this.desc, this.lesson, {this.global = false});
}

const List<TEvent> tEvents = [
  TEvent('crash', '📉', 'Cae la bolsa', 'Las bolsas del mundo se desploman. Acciones y criptos pierden mucho valor.',
      'Invertir implica riesgo. Diversificar y tener ahorro evita vender con pérdidas.', global: true),
  TEvent('pandemia', '🦠', 'Pandemia', 'La gente se queda en casa: negocios y rentas de locales caen a la mitad por un tiempo.',
      'Los fondos de emergencia y varias fuentes de ingreso te salvan en una crisis.', global: true),
  TEvent('cripto_boom', '🚀', 'Boom cripto', 'Las criptomonedas se disparan. ¡Quien tenía, gana!',
      'Lo que sube rápido también cae rápido. No inviertas lo que no puedas perder.', global: true),
  TEvent('cripto_bust', '💥', 'Se desploma el cripto', 'Una gran plataforma quiebra y las criptos pierden la mitad.',
      'Las criptomonedas son muy volátiles; solo una pequeña parte de tu dinero.', global: true),
  TEvent('inflacion', '🔥', 'Inflación', 'Todo sube de precio: tus gastos mensuales aumentan por varios meses.',
      'Con inflación el dinero guardado compra menos: conviene tener activos que suban.', global: true),
  TEvent('temporada_alta', '🎄', 'Temporada alta de ventas', 'Se vende más: tus negocios ganan más por un tiempo.',
      'Los negocios tienen temporadas: guarda lo de los meses buenos para los malos.', global: true),
  TEvent('mala_temporada', '🌧️', 'Mala temporada de ventas', 'Las ventas caen: tus negocios ganan menos por un tiempo.',
      'Ningún negocio gana siempre lo mismo: ten reservas.', global: true),
  TEvent('aranceles', '🛃', 'Suben los aranceles', 'Importar se encarece: la mercadería pierde valor.',
      'Los impuestos al comercio exterior cambian el precio de lo que importas.', global: true),
  TEvent('medico', '🤒', 'Emergencia médica', 'Te enfermas y necesitas atención médica urgente.',
      'Un seguro de salud cuesta poco al mes y evita un golpe enorme.'),
  TEvent('incendio', '🔥', 'Incendio en tu negocio', 'Un incendio daña uno de tus negocios.',
      'El seguro del negocio protege lo que más te costó construir.'),
  TEvent('robo', '🦹', 'Te roban', 'Te roban parte del dinero que llevabas en efectivo.',
      'No lleves mucho efectivo: ponlo en el banco, donde además gana interés.'),
  TEvent('ciber', '💻', 'Ciberataque', 'Hackean tu negocio en línea y te piden un rescate.',
      'Protege tus sistemas y tu negocio con seguros y buenas prácticas.'),
  TEvent('demanda', '⚖️', 'Te demandan', 'Un cliente te demanda y debes pagar abogados.',
      'Un seguro legal y contratos claros evitan grandes pérdidas.'),
  TEvent('despido', '📭', 'Te despiden', 'La empresa recorta personal: pierdes tu empleo.',
      'Un fondo de emergencia de varios meses te da tiempo para buscar otro empleo.'),
  TEvent('ascenso', '🏅', '¡Ascenso!', 'Tu esfuerzo da frutos: te suben el sueldo.',
      'Mejorar tus habilidades aumenta tus ingresos.'),
  TEvent('subsidio', '🎁', 'Bono del gobierno', 'Recibes un bono. ¡Un buen momento para ahorrar o invertir!',
      'Los ingresos extra conviene ahorrarlos o invertirlos, no gastarlos.'),
  TEvent('carro', '🔧', 'Reparación del auto', 'Tu auto se daña y debes repararlo (si no tienes auto, te salvas).',
      'Los autos cuestan más de lo que parece: mantenimiento, seguro y combustible.'),
  TEvent('bono', '🎉', 'Bono de fin de año', 'Si tienes empleo, recibes un bono. Si no, te regalan algo pequeño.',
      'Los bonos son ingresos extra: ¡ahorra una parte!'),
];

TEvent tEventById(String id) => tEvents.firstWhere((e) => e.id == id);

class TLoan {
  int principal;
  final double rate;
  final String kind; // banco | emergencia | hipoteca
  final int sq; // cuadrado de la hipoteca (-1 si no aplica)
  TLoan(this.principal, this.rate, this.kind, {this.sq = -1});
}

class TPlayer {
  String name;
  String token = ''; // ficha (emoji), solo de presentación
  String role = ''; // emp | ent
  int roleDie = 0;
  int dbl = 0; // dobles seguidos
  int skip = 0; // turnos perdidos (juicio)
  final bool bot;
  final String style; // ahorrador | equilibrado | arriesgado
  int cash = 0, savings = 0, pos = 0;
  int edu = 0; // niveles de estudio (0..2)
  bool employed = false;
  int bonusSalary = 0;
  final Set<int> props = {}; // inmuebles
  final Map<int, int> biz = {}; // cuadrado -> empleados
  double stock = 0, crypto = 0; // unidades
  int goods = 0, goodsAge = 0;
  bool car = false;
  int carKind = 0; // 0 ninguno, 1 usado, 2 nuevo
  int carValue = 0;
  bool phone = false, depto = false, casa = false;
  int homeFirst = 0; // 1 = el depto es tu vivienda, 2 = la casa
  bool accountant = false; // Contador Tributario
  int poliza = 0; // dinero en póliza de acumulación
  int suspend = 0; // meses sin cobrar por detención
  int get status => (phone ? 1 : 0) + carKind + (depto ? 2 : 0) + (casa ? 3 : 0);
  final Set<String> ins = {};
  final List<TLoan> loans = [];
  int jail = 0;
  int credit = 600;
  int noLoan = 0;
  int bankrupt = 0;
  int laps = 0;
  int joy = 0;
  int taxBase = 0;
  int taxPaid = 0;
  int evaded = 0;
  int passive = 0, expenses = 0; // última vuelta (para libertad financiera)
  int rentGot = 0, rentPaid = 0; // rentas cobradas / pagadas en toda la partida
  final List<String> story = []; // historial de jugadas para el resumen final
  final List<int> history = [];
  final List<String> report = [];
  final List<String> lessons = [];
  TPlayer(this.name, {this.bot = false, this.style = 'equilibrado'});
  int get debt => loans.fold(0, (a, l) => a + l.principal);
  bool get hasHome => homeFirst > 0 || props.any((s) => s == 3 || s == 11 || s == 30);
}

class TOpt {
  final String id, label;
  final bool enabled;
  const TOpt(this.id, this.label, {this.enabled = true});
}

class TPending {
  final String kind, title, text;
  final String? lesson;
  final List<TOpt> opts;
  const TPending(this.kind, this.title, this.text, this.opts, {this.lesson});
}

class TAward {
  final String emoji, title, why;
  final int player;
  const TAward(this.emoji, this.title, this.why, this.player);
}

class TGame {
  final int rounds; // turnos por jugador
  final Random rng;
  final List<TPlayer> ps;
  int round = 1;
  int cur = 0;
  String phase = 'setup'; // setup | roll | move | decide | over
  TPending? pending;
  int d1 = 0, d2 = 0;
  final List<String> turnLog = [];
  final List<String> feed = [];
  TEvent? lastEvent;
  String? lastEventBy;
  int? freedom; // jugador que logró libertad financiera
  final Map<int, int> owner = {}; // cuadrado -> jugador
  final Map<int, int> level = {}; // casas/hoteles (0..5)
  final Set<int> mortgaged = {}; // casillas hipotecadas (no cobran renta)
  final Map<int, int> ads = {}; // negocio -> publicidad (1 redes, 2 radio/TV)
  int pot = 0; // fondo común (impuestos y multas)
  TPlayer? _creditor;

  // Mercado
  double stockPx = 100, cryptoPx = 20, re = 1.0, goodsMul = 1.0, infl = 1.0;
  int pandemic = 0, bigSales = 0, badSales = 0;
  final List<String> journal = [];
  bool _botActing = false;
  final List<String> _eventBag = [];

  TGame(this.ps, {this.rounds = 36, int seed = 1}) : rng = Random(seed) {
    for (final p in ps) {
      p.history.add(netWorth(p));
    }
  }

  TPlayer get me => ps[cur];
  bool get over => phase == 'over';

  double _z() {
    var s = 0.0;
    for (var i = 0; i < 6; i++) {
      s += rng.nextDouble();
    }
    return (s - 3.0) / 0.7071;
  }

  // ------------------------------------------------------------------
  // Patrimonio
  // ------------------------------------------------------------------
  int buildCost(int sq) => (tSquares[sq].cost * 0.25).round();
  int propValue(int sq) => (tSquares[sq].cost * re + (level[sq] ?? 0) * buildCost(sq) * 0.8).round();
  int bizValue(TPlayer p, int sq) =>
      (tSquares[sq].cost * 0.8).round() + (p.biz[sq] ?? 0) * 150 + ((level[sq] ?? 0) * buildCost(sq) * 0.8).round();

  bool ownsGroup(int pi, int sq) => tGroups[tGroupOf(sq)].every((x) => owner[x] == pi);

  bool canBuild(TPlayer p, int sq) {
    final pi = ps.indexOf(p);
    if (owner[sq] != pi) return false;
    final lvl = level[sq] ?? 0;
    if (lvl >= 5 || !ownsGroup(pi, sq)) return false;
    final grp = tGroups[tGroupOf(sq)];
    if (grp.any(mortgaged.contains)) return false;
    final minL = grp.map((x) => level[x] ?? 0).reduce(min);
    return lvl <= minL && p.cash >= buildCost(sq);
  }

  /// Renta que paga quien cae en [sq] (0 si no tiene dueño o está hipotecada).
  int rentOf(int sq) {
    final o = owner[sq];
    if (o == null || mortgaged.contains(sq)) return 0;
    final lvl = level[sq] ?? 0;
    var r = tSquares[sq].landing * tRentMult[lvl];
    if (lvl == 0 && ownsGroup(o, sq)) r *= 2;
    if (pandemic > 0 && tSquares[sq].kind == 'biz') r *= 0.5;
    r *= adsMult(sq);
    return r.round();
  }

  int homeValue(int price) => (price * 0.9 * re).round();

  int carCost(TPlayer p) => p.carKind == 2 ? tCarCostNew : tCarCost;
  int vipNeed(int sq) => sq == 32 ? 2 : (sq == 29 ? 1 : 0);
  int adsMult(int sq) => (ads[sq] ?? 0) == 2 ? 3 : ((ads[sq] ?? 0) == 1 ? 2 : 1);
  int rentalIncome(TPlayer p) {
    var v = 0;
    if (p.depto && p.homeFirst != 1) v += 260;
    if (p.casa && p.homeFirst != 2) v += 480;
    return v;
  }

  int staffCount(TPlayer p) => p.biz.values.fold(0, (a, b) => a + b);

  int netWorth(TPlayer p) {
    var v = p.cash + p.savings - p.debt;
    for (final s in p.props) {
      v += propValue(s);
    }
    for (final s in p.biz.keys) {
      v += bizValue(p, s);
    }
    v += (p.stock * stockPx).round() + (p.crypto * cryptoPx).round() + p.goods + p.poliza;
    if (p.car) v += p.carValue;
    if (p.depto) v += homeValue(tDepto);
    if (p.casa) v += homeValue(tCasa);
    return v;
  }

  int creditLimit(TPlayer p) {
    if (p.noLoan > 0) return 0;
    final used = p.loans.where((l) => l.kind != 'hipoteca').fold<int>(0, (a, l) => a + l.principal);
    final back = (p.employed ? 800 : 0) + (p.biz.isNotEmpty ? 800 : 0);
    return max(0, (p.credit - 350) * 12 + back - used);
  }

  int prem(TPlayer p, String k) => (k == 'salud' && p.employed) ? 15 : tPremium[k]!;
  int price(TPlayer p, int sq) {
    final c = tSquares[sq].cost;
    return tSquares[sq].kind == 'biz' && p.role == 'ent' ? (c * 0.85).round() : c;
  }

  double downRate(TPlayer p, int sq) => tSquares[sq].kind == 'prop' && p.employed ? 0.10 : 0.20;
  int taxDue(TPlayer p) {
    var d = (p.taxBase * tTaxRate).round();
    if (p.employed && (p.ins.contains('salud') || p.edu > 0)) d = (d * 0.8).round();
    if (p.accountant) d = (d / 2).round();
    return d;
  }

  double loanRate(TPlayer p) => max(0.02, 0.03 + (700 - p.credit) / 1000 * 0.02);

  int expenseNow(TPlayer p) {
    var e = ((tFood + tServices) * infl).round();
    e += p.car ? carCost(p) : tTransport;
    if (p.phone) e += tPhonePlan;
    e += staffCount(p) * tStaffWage;
    if (!p.hasHome) e += tRent;
    for (final i in p.ins) {
      e += prem(p, i);
    }
    return e;
  }

  int passiveNow(TPlayer p) {
    var v = (p.savings * tSaveRate).round() + (p.poliza * tPolizaRate).round() + rentalIncome(p);
    for (final s in p.props) {
      v += _propIncome(p, s);
    }
    for (final s in p.biz.keys) {
      v += _bizBase(p, s);
    }
    return v;
  }

  /// Ingreso pasivo mensual que exige la libertad financiera: 25% más que los
  /// gastos del mes (que ya incluyen intereses) y nunca menos de $800.
  int freedomNeed(TPlayer p) => max(800, (p.expenses * 1.25).round());

  /// Libertad financiera: pasivos con holgura, patrimonio sólido y sin deuda de emergencia.
  bool freedomOk(TPlayer p) =>
      p.passive >= freedomNeed(p) &&
      netWorth(p) >= 3000 &&
      p.cash >= 0 &&
      p.loans.every((l) => l.kind != 'emergencia');

  /// Casillas que faltan para pasar por la Salida (fin de mes).
  int toPayday(TPlayer p) => p.pos == 0 ? tBoard : tBoard - p.pos;

  /// Sueldo neto que cobrarías en el próximo fin de mes.
  int netSalaryNow(TPlayer p) {
    if (!p.employed || p.suspend > 0) return 0;
    final gross = ((tSalary * (1 + 0.2 * p.edu)) + p.bonusSalary).round();
    return gross - (gross * tIess).round();
  }

  /// Gastos del próximo fin de mes: gastos fijos + intereses de deudas.
  int monthBillNow(TPlayer p) {
    var v = expenseNow(p);
    for (final l in p.loans) {
      v += max(1, (l.principal * l.rate).round());
    }
    return v;
  }

  /// Lo que te faltará de efectivo al llegar el fin de mes (0 si te alcanza).
  int monthShortfall(TPlayer p) {
    final inc = netSalaryNow(p) + passiveNow(p);
    final int need = monthBillNow(p) - inc - (p.cash > 0 ? p.cash : 0);
    return need > 0 ? need : 0;
  }

  int _propIncome(TPlayer p, int s) {
    final t = tSquares[s];
    if (mortgaged.contains(s)) return 0;
    var v = t.income * (1 + 0.35 * (level[s] ?? 0)) * (pandemic > 0 && s == 25 ? 0.6 : 1.0);
    if (pandemic > 0 && s == 33) v *= 0.5;
    return v.round();
  }

  int _bizBase(TPlayer p, int s) {
    final t = tSquares[s];
    if (mortgaged.contains(s)) return 0;
    var v = (t.income * (1 + 0.35 * (level[s] ?? 0)) + (p.biz[s] ?? 0) * tStaffGain).toDouble();
    if (pandemic > 0 && (s == 14 || s == 6)) v *= 0.5;
    v *= 1 + 0.1 * p.edu;
    if (bigSales > 0) v *= 1.4;
    if (badSales > 0) v *= 0.6;
    if ((ads[s] ?? 0) == 2) v += tAdsMediaMonthly;
    return v.round();
  }

  // ------------------------------------------------------------------
  // Registro de acciones (para repetir partidas / modo en línea)
  // ------------------------------------------------------------------
  void _rec(String a) {
    if (!_botActing) journal.add(a);
  }

  void _say(String m) {
    turnLog.add(m);
    feed.add(m);
    if (feed.length > 60) feed.removeAt(0);
    if (cur >= 0 && cur < ps.length) ps[cur].story.add('Turno ${min(round, rounds)} · $m');
  }

  /// Repite una acción registrada. Devuelve false si no era válida.
  bool apply(String a) {
    if (a == 'r') return rollRole();
    if (a.startsWith('r:')) {
      final parts = a.split(':');
      return chooseRole(parts[1], parts.length > 2 ? int.parse(parts[2]) : 0);
    }
    if (a == 'roll') return roll();
    if (a == 'j') return payJail();
    if (a.startsWith('m:')) return move(a.substring(2));
    if (a == 'end') return endTurn();
    if (a.startsWith('c:')) return choose(a.substring(2));
    return false;
  }

  // ------------------------------------------------------------------
  // Pagos obligatorios y cobertura
  // ------------------------------------------------------------------
  /// Paga [amt]; si no alcanza usa ahorros, inversiones y, al final, un préstamo
  /// de emergencia carísimo. Devuelve false si el jugador quebró.
  bool _pay(TPlayer p, int amt, String why, {bool note = true}) {
    if (amt <= 0) return true;
    if (p.cash >= amt) {
      p.cash -= amt;
      return true;
    }
    var need = amt - p.cash;
    p.cash = 0;
    if (p.savings > 0) {
      final x = min(need, p.savings);
      p.savings -= x;
      need -= x;
      if (note) _say('🏦 Usaste ${tMoney(x)} de tus ahorros para pagar $why.');
    }
    if (need > 0 && p.poliza > 0) {
      final x = min(need, p.poliza);
      p.poliza -= x;
      need -= x;
      if (note) _say('🏛️ Rescataste ${tMoney(x)} de tu póliza para pagar $why.');
    }
    if (need > 0 && p.stock > 0) {
      final val = (p.stock * stockPx).round();
      final x = min(need, val);
      p.stock -= x / stockPx;
      if (p.stock < 0.0001) p.stock = 0;
      need -= x;
      _say('📈 Vendiste acciones por ${tMoney(x)} para pagar $why.');
    }
    if (need > 0 && p.crypto > 0) {
      final val = (p.crypto * cryptoPx).round();
      final x = min(need, val);
      p.crypto -= x / cryptoPx;
      if (p.crypto < 0.0001) p.crypto = 0;
      need -= x;
      _say('₿ Vendiste criptos por ${tMoney(x)} para pagar $why.');
    }
    if (need > 0 && p.goods > 0) {
      final x = min(need, p.goods);
      p.goods -= x;
      need -= x;
      _say('📦 Remataste mercadería por ${tMoney(x)}.');
    }
    if (need > 0) {
      final secured = p.loans.where((l) => l.kind == 'vivienda').fold<int>(0, (a, l) => a + l.principal);
      if (p.debt - secured + need > 6000 || netWorth(p) - need < -2500) {
        _bankrupt(p);
        return false;
      }
      p.loans.add(TLoan(need, 0.10, 'emergencia'));
      p.credit = max(300, p.credit - 25);
      p.lessons.add('Sin ahorro tuviste que pedir un préstamo de emergencia al 10% mensual. ¡Muy caro!');
      _say('🚨 No te alcanzó: pediste un préstamo de emergencia de ${tMoney(need)} al 10% mensual para pagar $why.');
    }
    return true;
  }

  void _bankrupt(TPlayer p) {
    _say('🏚️ ¡${p.name} quiebra! Pierde sus bienes y sus deudas se cancelan, pero no tendrá crédito por un tiempo.');
    p.lessons.add('Quebraste por endeudarte más de lo que podías pagar. Empiezas de nuevo con lo mínimo.');
    p.bankrupt++;
    p.cash = 0;
    p.savings = 0;
    final cr = _creditor;
    final pi = ps.indexOf(p);
    for (final k in owner.keys.where((k) => owner[k] == pi).toList()) {
      mortgaged.remove(k);
      if (cr != null && cr != p) {
        owner[k] = ps.indexOf(cr);
        if (tSquares[k].kind == 'prop') {
          cr.props.add(k);
        } else {
          cr.biz[k] = 0;
        }
      } else {
        owner.remove(k);
        level.remove(k);
        ads.remove(k);
      }
    }
    if (cr != null && cr != p) _say('🏚️ Sus propiedades pasan a ${cr.name}, que era su acreedor.');
    p.props.clear();
    p.biz.clear();
    p.stock = 0;
    p.crypto = 0;
    p.goods = 0;
    p.car = false;
    p.carKind = 0;
    p.carValue = 0;
    p.phone = false;
    p.depto = false;
    p.casa = false;
    p.homeFirst = 0;
    p.poliza = 0;
    p.suspend = 0;
    p.loans.clear();
    p.employed = false;
    p.credit = 300;
    p.noLoan = 4;
    p.pos = 0;
  }

  void _income(TPlayer p, int n) {
    p.cash += n;
    p.taxBase += n;
  }

  // ------------------------------------------------------------------
  // Dados y movimiento
  // ------------------------------------------------------------------
  /// Crédito inicial que elige un robot según su estilo.
  int _botCredit(TPlayer p, String role) {
    if (role == 'emp') return p.style == 'ahorrador' ? 0 : (p.style == 'arriesgado' ? 1500 : 500);
    return p.style == 'ahorrador' ? 1000 : (p.style == 'arriesgado' ? 5000 : 2500);
  }

  /// Al empezar: los robots eligen su rol al azar.
  bool rollRole() {
    if (phase != 'setup') return false;
    _rec('r');
    final d = rng.nextInt(6) + 1;
    me.roleDie = d;
    d1 = d;
    d2 = 0;
    final role = d <= 3 ? 'emp' : 'ent';
    _setRole(role, 'eligió', _botCredit(me, role));
    return true;
  }

  /// Un jugador humano elige su rol ('emp' o 'ent') y cuánto crédito inicial toma (0 = ninguno).
  bool chooseRole(String role, [int credit = 0]) {
    if (phase != 'setup' || (role != 'emp' && role != 'ent')) return false;
    final maxC = role == 'emp' ? 1500 : 5000;
    if (credit < 0 || credit > maxC) return false;
    _rec('r:$role:$credit');
    me.roleDie = 0;
    d1 = 0;
    d2 = 0;
    _setRole(role, 'eligió', credit);
    return true;
  }

  void _setRole(String role, String how, int credit) {
    final p = me;
    if (role == 'emp') {
      p.role = 'emp';
      p.employed = true;
      _say('💼 ${p.name} $how: ¡EMPLEADO! Cobrará el sueldo básico de ${tMoney(tSalary)} (menos IESS) al pasar por la salida (en un mes).');
      if (credit > 0) {
        p.cash += credit;
        p.loans.add(TLoan(credit, 0.16 / 12, 'consumo'));
        _say('💳 Tomó un crédito de consumo de ${tMoney(credit)} al 16% anual.');
      }
    } else {
      p.role = 'ent';
      _say('🚀 ${p.name} $how: ¡EMPRENDEDOR! Sin sueldo fijo: vivirá de sus negocios.');
      if (credit > 0) {
        p.cash += credit;
        p.loans.add(TLoan(credit, 0.10 / 12, 'microcrédito'));
        _say('💳 Tomó un microcrédito productivo de ${tMoney(credit)} al 10% anual.');
      }
    }
    p.history
      ..clear()
      ..add(netWorth(p));
    cur++;
    if (cur >= ps.length) {
      cur = 0;
      phase = 'roll';
    }
  }

  /// Pagar la fianza antes de tirar (salir de la cárcel).
  bool payJail() {
    final p = me;
    if (phase != 'roll' || p.jail <= 0 || p.cash < tJailFee) return false;
    _rec('j');
    p.cash -= tJailFee;
    pot += tJailFee;
    p.jail = 0;
    _say('💵 ${p.name} paga la fianza de ${tMoney(tJailFee)} y sale de la cárcel.');
    return true;
  }

  bool roll() {
    if (phase != 'roll') return false;
    final p = me;
    _rec('roll');
    if (p.skip > 0) {
      p.skip--;
      _say('⚖️ ${p.name} pierde este turno por el juicio.');
      d1 = 0;
      d2 = 0;
      pending = null;
      phase = 'decide';
      return true;
    }
    d1 = rng.nextInt(6) + 1;
    d2 = rng.nextInt(6) + 1;
    pending = null;
    if (p.jail > 0) {
      if (d1 == d2) {
        p.jail = 0;
        p.dbl = 0;
        _say('🎲 ¡Dobles ($d1 y $d2)! ${p.name} sale de la cárcel y avanza.');
        phase = 'move';
      } else {
        p.jail--;
        if (p.jail == 0) {
          _say('🎲 ${p.name} sacó $d1 y $d2: tercer intento sin dobles, paga la fianza y sale.');
          final ok = _pay(p, tJailFee, 'la fianza');
          if (ok) pot += tJailFee;
          phase = ok ? 'move' : 'decide';
        } else {
          _say('🎲 ${p.name} sacó $d1 y $d2: sin dobles, sigue en la cárcel (le quedan ${p.jail} intentos).');
          phase = 'decide';
        }
      }
      return true;
    }
    if (d1 == d2) {
      p.dbl++;
      if (p.dbl >= 3) {
        _say('🎲 ¡Tercer doble seguido! ${p.name} va directo a la cárcel.');
        _goJail(p, 'dobles');
        phase = 'decide';
        return true;
      }
    }
    phase = 'move';
    _say('🎲 ${p.name} sacó $d1 y $d2${d1 == d2 ? ' (¡dobles! tirará otra vez)' : ''}. Elige cómo avanzar.');
    return true;
  }

  /// Casilla de destino según la opción: 'sum' (suma), 'a' (primer dado) o 'b' (segundo dado).
  int destFor(String opt) => (me.pos + stepsFor(opt)) % tBoard;
  int stepsFor(String opt) => opt == 'a' ? d1 : (opt == 'b' ? d2 : d1 + d2);

  /// Mueve la ficha: la suma de los dos dados o solo uno de ellos (regla de la casa).
  bool move(String opt) {
    if (phase != 'move' || (opt != 'sum' && opt != 'a' && opt != 'b')) return false;
    final p = me;
    _rec('m:$opt');
    final steps = stepsFor(opt);
    var passed = false;
    for (var i = 0; i < steps; i++) {
      p.pos = (p.pos + 1) % tBoard;
      if (p.pos == 0) passed = true;
    }
    _say('➡️ ${p.name} avanza $steps y cae en ${tSquares[p.pos].emoji} ${tSquares[p.pos].name}.');
    phase = 'decide';
    pending = null;
    if (passed && !_settle(p)) return true; // quebró en la liquidación
    _land(p);
    return true;
  }

  // ------------------------------------------------------------------
  // Fin de mes (al pasar por la salida)
  // ------------------------------------------------------------------
  bool _settle(TPlayer p) {
    p.laps++;
    p.report.clear();
    var salary = 0;
    final suspended = p.suspend > 0;
    if (suspended) p.suspend--;
    if (p.employed && suspended) {
      p.report.add('⚖️ Suspendido por la detención: este mes no cobras sueldo.');
    } else if (p.employed) {
      final gross = ((tSalary * (1 + 0.2 * p.edu)) + p.bonusSalary).round();
      final iess = (gross * tIess).round();
      salary = gross - iess;
      _income(p, salary);
      p.report.add('💼 Sueldo: ${tMoney(gross)} · IESS 9,45%: -${tMoney(iess)} = +${tMoney(salary)}');
    } else if (p.biz.isEmpty) {
      _income(p, tSubsidy);
      p.report.add('🪙 Subsidio de desempleo: +${tMoney(tSubsidy)} (consigue un empleo en 💼 o abre un negocio)');
    }
    var passive = 0;
    for (final s in p.props) {
      final r = _propIncome(p, s);
      passive += r;
      p.report.add('${tSquares[s].emoji} Renta de ${tSquares[s].name}: +${tMoney(r)}');
    }
    final rental = rentalIncome(p);
    if (rental > 0) {
      passive += rental;
      p.report.add('🏘️ Renta de tu ${p.depto && p.homeFirst != 1 ? 'departamento' : 'casa'} del centro comercial: +${tMoney(rental)}');
    }
    for (final s in p.biz.keys) {
      if (suspended && p.role == 'ent') {
        p.report.add('${tSquares[s].emoji} ${tSquares[s].name}: \$0 (detención: el negocio no produce)');
        continue;
      }
      final base = _bizBase(p, s);
      final net = max(-(tSquares[s].income * 0.4), base * (1 + _vol(s) * _z())).round();
      passive += net;
      p.report.add('${tSquares[s].emoji} ${tSquares[s].name}: ${net >= 0 ? '+' : ''}${tMoney(net)}');
    }
    if (p.savings > 0) {
      final i = max(1, (p.savings * tSaveRate).round());
      p.savings += i;
      passive += i;
      p.report.add('🏦 Intereses del banco (7% anual): +${tMoney(i)}');
    }
    if (p.poliza > 0) {
      final i = max(1, (p.poliza * tPolizaRate).round());
      p.poliza += i;
      passive += i;
      p.report.add('🏛️ Póliza de acumulación (9% anual): +${tMoney(i)}');
    }
    p.cash += passive;
    p.taxBase += max(0, passive);
    p.passive = passive;
    // Gastos
    var out = 0;
    final food = ((tFood + tServices) * infl).round();
    out += food;
    p.report.add('🍲 Alimentación y servicios: -${tMoney(food)}');
    final tr = p.car ? carCost(p) : tTransport;
    out += tr;
    p.report.add('${p.car ? '🚗 Auto (gasolina, matrícula, mantenimiento)' : '🚌 Transporte'}: -${tMoney(tr)}');
    if (p.phone) {
      out += tPhonePlan;
      p.report.add('📱 Plan del smartphone: -${tMoney(tPhonePlan)}');
    }
    final staff = staffCount(p);
    if (staff > 0) {
      final w = staff * tStaffWage;
      out += w;
      p.report.add('🧑‍💼 $staff empleado(s) (sueldo + décimos + IESS): -${tMoney(w)}');
    }
    if (!p.hasHome) {
      out += tRent;
      p.report.add('🏘️ Arriendo: -${tMoney(tRent)} (con vivienda propia no pagarás arriendo)');
    }
    for (final i in p.ins) {
      out += prem(p, i);
      p.report.add('${tInsName[i]}: -${tMoney(prem(p, i))}');
    }
    var interest = 0;
    for (final l in p.loans) {
      interest += max(1, (l.principal * l.rate).round());
    }
    if (interest > 0) {
      out += interest;
      p.report.add('💳 Intereses de deudas: -${tMoney(interest)}');
    }
    p.expenses = out;
    if (p.car) p.carValue = (p.carValue * 0.985).round();
    if (p.car && p.carValue <= 0) p.car = false;
    if (p.goods > 0) {
      p.goodsAge++;
      if (p.goodsAge >= 2) {
        final v = (p.goods * 0.9 * goodsMul).round();
        p.report.add('📦 Remataste tu mercadería: +${tMoney(v)}');
        p.cash += v;
        p.goods = 0;
        p.goodsAge = 0;
      }
    }
    if (p.noLoan > 0) p.noLoan--;
    final due = p.laps == 1 ? 0 : out;
    if (p.laps == 1) {
      p.report.add('👨‍👩‍👧 Tu familia te ayuda a pagar los gastos de este primer mes (¡luego será por tu cuenta!)');
    }
    final ok = _pay(p, due, 'los gastos del mes');
    if (!ok) return false;
    final net = salary + passive + (p.employed || p.biz.isNotEmpty ? 0 : tSubsidy) - due;
    p.report.add('= Balance del mes: ${net >= 0 ? '+' : ''}${tMoney(net)}');
    p.story.add('🏁 Vuelta ${p.laps} (fin de mes): balance ${net >= 0 ? '+' : ''}${tMoney(net)} · ingresos pasivos ${tMoney(p.passive)} · gastos ${tMoney(out)}');
    if (p.loans.every((l) => l.kind != 'emergencia') && p.cash >= 0) p.credit = min(850, p.credit + 8);
    p.history.add(netWorth(p));
    // Libertad financiera
    if (freedom == null && p.laps >= 2 && freedomOk(p)) {
      freedom = ps.indexOf(p);
      _say('🏝️ ¡${p.name} logró LIBERTAD FINANCIERA! Sus ingresos pasivos (${tMoney(p.passive)}) cubren con holgura sus gastos e intereses (${tMoney(p.expenses)}) y su patrimonio es ${tMoney(netWorth(p))}. El juego terminará al acabar esta ronda.');
    }
    return true;
  }

  // ------------------------------------------------------------------
  // Casillas
  // ------------------------------------------------------------------
  void _land(TPlayer p) {
    final s = tSquares[p.pos];
    switch (s.kind) {
      case 'start':
        _say('🏁 Estás en la salida. Nada que hacer.');
        break;
      case 'job':
        if (p.employed) {
          if (p.bonusSalary < 120) {
            p.bonusSalary += 40;
            _say('💼 ¡Buen desempeño! Te dan un ascenso: tu sueldo sube ${tMoney(40)} al mes.');
          } else {
            _say('💼 Ya llegaste al máximo de ascensos en este puesto. Estudia en 🎓 para subir más.');
          }
        } else {
          final sal = tSalary + p.bonusSalary;
          pending = TPending('job', '💼 ¡Hay un empleo!',
              p.role == 'ent'
                  ? 'Tu emprendimiento puede tardar en dar frutos. Te ofrecen un puesto con sueldo de ${tMoney(sal)} al mes. ¿Te empleas?'
                  : 'Te ofrecen un puesto con sueldo de ${tMoney(sal)} cada mes (cuando pases por la salida). ¿Lo tomas?',
              [TOpt('job', '✅ Tomar el empleo'), TOpt('end', 'No, gracias')],
              lesson: 'Un sueldo fijo es seguridad; un negocio da libertad pero riesgo. Muchos combinan los dos.');
        }
        break;
      case 'gig':
        final gp = p.role == 'ent' ? 300 : tGigPay;
        _income(p, gp);
        _say(p.role == 'ent'
            ? '🛠️ Un cliente te contrata por tu cuenta: +${tMoney(gp)}. (Ingreso activo: solo ganas si trabajas.)'
            : '🛠️ Hiciste horas extra y ganaste ${tMoney(gp)}. (Ingreso activo: solo ganas si trabajas.)');
        break;
      case 'shop':
        _say('🛒 Compras del súper: -${tMoney(80)}.');
        _pay(p, 80, 'las compras');
        break;
      case 'health':
        final c = p.ins.contains('salud') ? 20 : (p.employed ? 60 : 150);
        _say(p.ins.contains('salud') ? '🏥 Consulta médica: tu seguro cubre casi todo (-${tMoney(c)}).' : '🏥 Consulta médica sin seguro: -${tMoney(c)}.');
        _pay(p, c, 'la consulta');
        break;
      case 'edu':
        if (p.edu >= 2) {
          pending = const TPending('edu', '🎓 Educación', 'Ya alcanzaste el máximo nivel de estudios.', [TOpt('end', 'Seguir')]);
        } else {
          pending = TPending('edu', '🎓 Educación',
              'Un curso cuesta ${tMoney(tEduCost)}. Tu sueldo subirá 20% para siempre y mejora tu crédito.',
              [TOpt('study', '📚 Estudiar (${tMoney(tEduCost)})', enabled: p.cash >= tEduCost), TOpt('end', 'Ahora no')],
              lesson: 'Invertir en ti mismo es la inversión con mejor retorno.');
        }
        break;
      case 'clothes':
        pending = TPending('clothes', '👕 Ropa y gustos',
            'Una compra personal: ${tMoney(100)}. Te hace feliz, pero no sube tu patrimonio.',
            [TOpt('buy', '🛍️ Comprar (${tMoney(100)})', enabled: p.cash >= 100), TOpt('end', 'Mejor ahorro')],
            lesson: 'Diferencia entre necesidades y gustos: los gustos van después de ahorrar.');
        break;
      case 'rest':
        if (pot > 0) {
          p.cash += pot;
          _say('🏖️ Recibes el fondo común: ${tMoney(pot)} (impuestos y multas que pagaron todos).');
          pot = 0;
        }
        pending = TPending('rest', '🏖️ Descanso', 'Unas vacaciones cuestan ${tMoney(200)}. Dan mucha felicidad.',
            [TOpt('vac', '🌴 Vacaciones (${tMoney(200)})', enabled: p.cash >= 200), TOpt('end', 'Seguir')]);
        break;
      case 'jail':
        _say('⛓️ Solo de visita en la cárcel.');
        break;
      case 'gojail':
        _goJail(p, 'general');
        break;
      case 'mall':
        _mallPending(p, carsOnly: false);
        break;
      case 'crisis':
        _crisis(p);
        break;
      case 'event':
        _drawEvent(p);
        break;
      case 'tax':
        _taxLanding(p);
        break;
      case 'import':
        pending = TPending('import', '🚢 Importaciones',
            'Compras mercadería por ${tMoney(tImportCost)} y la vendes después en 📦 Mercado (o se remata en 2 meses). '
            'Precio actual de venta: ${(goodsMul * 100).round()}% (puede subir o bajar).',
            [TOpt('imp', '🚢 Importar (${tMoney(tImportCost)})', enabled: p.cash >= tImportCost && p.goods == 0), TOpt('end', 'No importar')],
            lesson: 'Comprar barato para vender caro es comercio, pero hay riesgos: aranceles y precios.');
        break;
      case 'market':
        if (p.goods > 0) {
          final v = (p.goods * (1.25 * goodsMul)).round();
          final gain = v - p.goods;
          p.cash += v;
          p.taxBase += max(0, gain);
          _say('📦 Vendiste tu mercadería por ${tMoney(v)} (${gain >= 0 ? 'ganaste' : 'perdiste'} ${tMoney(gain.abs())}).');
          p.goods = 0;
          p.goodsAge = 0;
        } else {
          _say('📦 Mercado: no tienes mercadería. Primero importa en 🚢.');
        }
        break;
      case 'car':
        _mallPending(p, carsOnly: true);
        break;
      case 'stock':
      case 'crypto':
        _marketDie(s.kind);
        _menuPending(p, s.kind);
        break;
      case 'bank':
      case 'loan':
      case 'ins':
        _menuPending(p, s.kind);
        break;
      case 'prop':
      case 'biz':
        _ownableLanding(p);
        break;
    }
  }

  /// Detención: la tarjeta del rol muestra el motivo y la multa (cada rol tiene su reverso).
  /// [why]: 'general' | 'tax' (evasión al SRI) | 'dobles'.
  void _goJail(TPlayer p, String why) {
    p.pos = 9;
    p.jail = 0;
    p.dbl = 0;
    p.skip = 2;
    p.suspend = 2;
    pending = null;
    if (p.role == 'emp') {
      final motives = [
        'Juicio de alimentos por retraso en pensiones.',
        'Detención por conducir en estado etílico (infracción grave de tránsito).',
      ];
      final motive = why == 'dobles' ? 'Sospechas por movimientos raros en tus cuentas.' : motives[rng.nextInt(motives.length)];
      const lawyer = 120;
      const fine = 250;
      _say('🚔 ¡${p.name} es detenido! $motive Pierde 2 turnos y paga multa de ${tMoney(fine)} + abogado ${tMoney(lawyer)}.');
      p.lessons.add('Detención: $motive Un solo error legal puede costarte meses de sueldo y dinero.');
      _pay(p, fine + lawyer, 'la multa y el abogado');
      pot += fine;
      pending = TPending('jailemp', '⛓️ Detención (reverso de tu tarjeta: Empleado)',
          '📋 Motivo: $motive\n\n⚖️ Penalidad: pierdes 2 turnos (2 meses sin cobrar sueldo por suspensión laboral), multa fija de ${tMoney(fine)} y honorarios de abogado de ${tMoney(lawyer)}.',
          [const TOpt('end', 'Entendido')],
          lesson: 'Un empleado depende de su sueldo: una suspensión laboral corta el ingreso. Un seguro legal y buenas decisiones te protegen.');
    } else {
      final motives = [
        'Clausura y detención por evasión tributaria al SRI / no emisión de facturas.',
        'Demanda laboral por no afiliar a tus empleados al IESS.',
      ];
      final motive = why == 'tax' ? motives[0] : (why == 'dobles' ? 'Sospechas por movimientos raros en tus cuentas.' : motives[rng.nextInt(motives.length)]);
      final nw = max(0, netWorth(p));
      final fine = (nw * 0.2).round();
      _say('🚔 ¡${p.name} es detenido! $motive Pierde 2 turnos y sus negocios no producen mientras tanto.');
      p.lessons.add('Detención: $motive Emitir facturas y afiliar al IESS es obligatorio y te evita clausuras.');
      pending = TPending('jailent', '⛓️ Detención (reverso de tu tarjeta: Emprendedor)',
          '📋 Motivo: $motive\n\n⚖️ Penalidad: pierdes 2 turnos y tus negocios no producen ingresos mientras estás detenido.\n\n'
          'Elige:\n• Cumplir y pagar la multa del SRI: 20% de tu patrimonio (${tMoney(fine)}).\n• Pagar la fianza de ${tMoney(tBail)} y salir ya: sigues jugando y tus negocios siguen produciendo.',
          [
            TOpt('jbail', '💵 Pagar fianza (${tMoney(tBail)}) y salir ya', enabled: p.cash >= tBail),
            TOpt('end', '⏳ Cumplir la detención (multa ${tMoney(fine)})'),
          ],
          lesson: 'Cumplir con el SRI y el IESS cuesta menos que una clausura: sin facturas y sin afiliar empleados, el negocio se detiene.');
    }
  }

  /// Casilla "Despido / Quiebra": una dura lección según el rol.
  void _crisis(TPlayer p) {
    if (p.employed) {
      p.employed = false;
      p.bonusSalary = 0;
      _say('📭 ¡${p.name} es despedido! Pierde su empleo y su sueldo.');
      p.lessons.add('Te despidieron: sin ahorro ni otra fuente de ingreso, un solo golpe te deja sin nada. Ten un fondo de emergencia.');
      pending = TPending('crisis', '📭 ¡Despido!',
          'La empresa recorta personal y te quedas SIN EMPLEO.\n\nYa no cobras sueldo: tendrás que volver a la casilla 💼 Empleo para conseguir otro, o abrir un negocio.',
          [const TOpt('end', 'Entendido')],
          lesson: 'Depender de un solo ingreso es riesgoso. Un fondo de emergencia de varios meses y otras fuentes de ingreso te dan tiempo para reaccionar.');
    } else if (p.biz.isNotEmpty) {
      final keys = p.biz.keys.toList()..sort();
      final sq = keys[rng.nextInt(keys.length)];
      final t = tSquares[sq];
      final insured = p.ins.contains('negocio');
      var back = (bizValue(p, sq) * (insured ? 0.6 : 0.2)).round();
      for (final l in p.loans.where((l) => l.sq == sq).toList()) {
        p.loans.remove(l); // el banco se queda con lo que garantizaba la deuda
        back = 0;
      }
      p.cash += back;
      owner.remove(sq);
      p.biz.remove(sq);
      level.remove(sq);
      ads.remove(sq);
      mortgaged.remove(sq);
      p.credit = max(300, p.credit - 30);
      _say('📭 ¡${t.emoji} ${t.name} de ${p.name} quiebra! Lo pierde${back > 0 ? ' y recupera ${tMoney(back)}' : ''}.');
      p.lessons.add('Tu negocio quebró. Un seguro del negocio, ahorro de reserva y no endeudarte de más evitan perderlo todo.');
      pending = TPending('crisis', '📭 ¡Quiebra!',
          '${t.emoji} ${t.name} quiebra: las ventas no alcanzaron para pagar los gastos.\n\n'
          '${back > 0 ? '${insured ? '🛡️ Tu seguro del negocio te devuelve' : 'Por la liquidación recuperas solo'} ${tMoney(back)}.' : 'No recuperas nada.'} Pierdes el negocio, sus empleados y algo de crédito.',
          [const TOpt('end', 'Entendido')],
          lesson: 'Muchos negocios quiebran en sus primeros años. Un seguro, un colchón de ahorro y cuidar las deudas marcan la diferencia.');
    } else {
      _say('📭 ${p.name} cae en Despido / Quiebra, pero no tiene empleo ni negocio: se salva… ¡esta vez!');
      pending = TPending('crisis', '📭 Despido / Quiebra',
          'No tienes empleo ni negocio, así que no puedes perderlos. ¡Pero imagina el golpe si los tuvieras y no tuvieras ahorros!',
          [const TOpt('end', 'Seguir')],
          lesson: 'Tener varias fuentes de ingreso y ahorro te protege cuando algo sale mal.');
    }
  }

  void _taxLanding(TPlayer p) {
    final due = taxDue(p);
    final ded = p.employed && (p.ins.contains('salud') || p.edu > 0);
    final cont = !p.accountant ? [TOpt('contador', '🧮 Contratar Contador Tributario (${tMoney(tContador)}): pagas la mitad siempre', enabled: p.cash >= tContador)] : <TOpt>[];
    if (due <= 0) {
      if (!p.accountant) {
        pending = TPending('tax', '🧾 SRI',
            'No tienes ingresos que declarar por ahora.\n\nUn Contador Tributario (${tMoney(tContador)}, pago único) deduce tus gastos personales y reduce a la mitad el impuesto a la renta.',
            [...cont, const TOpt('end', 'Seguir')],
            lesson: 'El IVA (15%) ya va incluido en tus compras; el impuesto a la renta se paga sobre lo que ganas. Un contador ayuda a pagar lo justo.');
      } else {
        _say('🧾 No tienes ingresos que declarar. Nada que pagar.');
      }
      p.taxBase = 0;
      return;
    }
    if (p.employed) {
      pending = TPending('tax', '🧾 Declaración de impuestos',
          'Desde la última declaración ganaste ${tMoney(p.taxBase)}. El impuesto es ${tMoney(due)} (15%${ded ? ', con 20% de deducción por tu seguro de salud o estudios' : ''}).\n\n'
          '${p.accountant ? '🧮 Tu contador redujo el pago a la mitad.\n' : ''}Como empleado, tu empresa retuvo el impuesto de tu sueldo: solo puedes pagar todo.',
          [TOpt('taxfull', '✅ Pagar (${tMoney(due)})'), ...cont],
          lesson: 'Los gastos de salud y educación pueden deducirse legalmente: ¡es la forma correcta de pagar menos!');
      return;
    }
    pending = TPending('tax', '🧾 Declaración de impuestos',
        'Desde la última declaración ganaste ${tMoney(p.taxBase)}. El impuesto a la renta es ${tMoney(due)} (15%${p.accountant ? ', ya con la rebaja de tu contador' : ''}).\n\n'
        '• Declarar todo: pagas ${tMoney(due)}.\n'
        '• Declarar la mitad: pagas ${tMoney((due / 2).round())}, pero si te auditan (35%) pagas el triple de lo evadido y puedes ir a la cárcel.\n\n⚠️ Evadir impuestos es un delito.',
        [TOpt('taxfull', '✅ Declarar todo (${tMoney(due)})'), TOpt('taxhalf', '🙈 Declarar la mitad (${tMoney((due / 2).round())})'), ...cont],
        lesson: 'Los impuestos financian servicios públicos. Evadir es un delito con multa y cárcel.');
  }

  /// Dado de mercado al caer en Bolsa o Cripto: 4-6 sube 50%, 1-3 baja 40%.
  void _marketDie(String kind) {
    final d = rng.nextInt(6) + 1;
    final up = d >= 4;
    final name = kind == 'stock' ? 'las acciones' : 'las criptomonedas';
    if (kind == 'stock') {
      stockPx = max(10, stockPx * (up ? 1.5 : 0.6));
    } else {
      cryptoPx = max(2, cryptoPx * (up ? 1.5 : 0.6));
    }
    _say('🎲 Dado de mercado: sacaste $d → ${up ? '¡$name suben 50%!' : '$name bajan 40%.'}');
  }

  String _carName(int k) => k == 2 ? 'auto nuevo' : 'auto usado';

  /// Catálogo del centro comercial (o solo autos en el concesionario).
  void _mallPending(TPlayer p, {required bool carsOnly}) {
    final opts = <TOpt>[];
    final text = StringBuffer();
    text.write('💵 Efectivo: ${tMoney(p.cash)} · ⭐ Estatus: ${p.status}\n');
    text.write('Los precios incluyen IVA (15%). Cada compra da puntos de ESTATUS (necesarios para los negocios VIP), pero sube tus gastos.\n');
    String fin(int price) => '🏦 Financiado (entrada ${tMoney((price * 0.2).round())})';
    bool canFin(int price) => p.cash >= (price * 0.2).round() && p.noLoan == 0;
    if (!carsOnly) {
      if (!p.phone) {
        text.write('\n📱 Smartphone ${tMoney(tPhonePrice)}: +1 estatus, plan ${tMoney(tPhonePlan)}/mes.');
        opts.add(TOpt('mall_phone', '📱 Comprar smartphone (${tMoney(tPhonePrice)})', enabled: p.cash >= tPhonePrice));
      } else {
        text.write('\n📱 Ya tienes smartphone.');
      }
    }
    if (p.car) {
      text.write('\n🚗 Tu ${_carName(p.carKind)} vale ${tMoney(p.carValue)} (cuesta ${tMoney(carCost(p))} al mes).');
      opts.add(TOpt('sellcar', '💸 Vender el auto (${tMoney(p.carValue)})'));
    } else {
      text.write('\n🚗 Auto usado ${tMoney(tCarUsed)} (+1 estatus, ${tMoney(tCarCost)}/mes) · Auto nuevo ${tMoney(tCarNew)} (+2 estatus, ${tMoney(tCarCostNew)}/mes).');
      opts.add(TOpt('mall_car1', '🚗 Auto usado al contado (${tMoney(tCarUsed)})', enabled: p.cash >= tCarUsed));
      opts.add(TOpt('mall_car1f', '🚗 Auto usado ${fin(tCarUsed)}', enabled: canFin(tCarUsed)));
      opts.add(TOpt('mall_car2', '🚘 Auto nuevo al contado (${tMoney(tCarNew)})', enabled: p.cash >= tCarNew));
      opts.add(TOpt('mall_car2f', '🚘 Auto nuevo ${fin(tCarNew)}', enabled: canFin(tCarNew)));
    }
    if (!carsOnly) {
      text.write('\n🏢 Departamento ${tMoney(tDepto)} (+2 estatus) · 🏡 Casa ${tMoney(tCasa)} (+3 estatus). Tu primera vivienda elimina el arriendo; la segunda se renta y te da ingresos.');
      if (!p.depto) {
        opts.add(TOpt('mall_dep', '🏢 Departamento al contado (${tMoney(tDepto)})', enabled: p.cash >= tDepto));
        opts.add(TOpt('mall_depf', '🏢 Departamento ${fin(tDepto)}', enabled: canFin(tDepto)));
      } else {
        opts.add(TOpt('mall_sdep', '💸 Vender departamento (${tMoney(homeValue(tDepto))})'));
      }
      if (!p.casa) {
        opts.add(TOpt('mall_casa', '🏡 Casa al contado (${tMoney(tCasa)})', enabled: p.cash >= tCasa));
        opts.add(TOpt('mall_casaf', '🏡 Casa ${fin(tCasa)}', enabled: canFin(tCasa)));
      } else {
        opts.add(TOpt('mall_scasa', '💸 Vender casa (${tMoney(homeValue(tCasa))})'));
      }
    }
    opts.add(const TOpt('end', 'Solo mirar, seguir'));
    pending = TPending('mall', '${tSquares[p.pos].emoji} ${tSquares[p.pos].name}', text.toString(), opts,
        lesson: 'Un auto o un teléfono caro dan estatus, pero son GASTOS: pierden valor y cuestan cada mes. Una casa propia te libera del arriendo.');
  }

  void _menuPending(TPlayer p, String kind) {
    final opts = <TOpt>[];
    String title, text;
    String? lesson;
    switch (kind) {
      case 'bank':
        title = '${tSquares[p.pos].emoji} ${tSquares[p.pos].name}';
        final pol = p.pos == 35;
        text = pol
            ? 'Efectivo: ${tMoney(p.cash)} · En póliza: ${tMoney(p.poliza)} (≈9% anual).'
            : 'Efectivo: ${tMoney(p.cash)} · Ahorros: ${tMoney(p.savings)} (≈7% anual).';
        lesson = 'Pagarte primero: ahorra antes de gastar. El ahorro te salva de préstamos caros.';
        for (final pc in [25, 50, 100]) {
          final amt = (p.cash * pc / 100).floor();
          opts.add(TOpt('${pol ? 'pdep' : 'dep'}$pc', '⬇️ Depositar $pc% (${tMoney(amt)})', enabled: amt > 0));
        }
        if (pol) {
          opts.add(TOpt('pwd', '⬆️ Retirar la póliza (${tMoney(p.poliza)})', enabled: p.poliza > 0));
        } else {
          opts.add(TOpt('wd', '⬆️ Retirar todo (${tMoney(p.savings)})', enabled: p.savings > 0));
        }
        for (var i = 0; i < p.loans.length; i++) {
          final l = p.loans[i];
          final amt = min(l.principal, p.cash);
          opts.add(TOpt('rep$i', '💳 Pagar deuda ${l.kind} de ${tMoney(l.principal)} (pagas ${tMoney(amt)})', enabled: amt > 0));
        }
        break;
      case 'loan':
        title = '💳 Préstamo';
        final lim = creditLimit(p);
        text = 'Tu límite de crédito: ${tMoney(lim)} · interés ${(loanRate(p) * 100).toStringAsFixed(1)}% mensual. Deuda actual: ${tMoney(p.debt)}.\n'
            '${p.noLoan > 0 ? '🚫 Por tu quiebra nadie te presta por ahora.' : 'Pide dinero solo para invertir en algo que rinda más que el interés.'}';
        lesson = 'Un préstamo es útil si lo que compras rinde más que el interés; peligroso si solo gastas.';
        for (final n in [500, 1000, 2000]) {
          opts.add(TOpt('loan$n', '💰 Pedir ${tMoney(n)}', enabled: n <= lim));
        }
        for (var i = 0; i < p.loans.length; i++) {
          final l = p.loans[i];
          final amt = min(l.principal, p.cash);
          opts.add(TOpt('rep$i', '💳 Pagar deuda ${l.kind} de ${tMoney(l.principal)} (pagas ${tMoney(amt)})', enabled: amt > 0));
        }
        break;
      case 'stock':
        title = '📈 Bolsa de valores';
        text = 'Precio de la acción: ${tMoney(stockPx.round())}. Tienes ${p.stock.toStringAsFixed(1)} acciones (valen ${tMoney((p.stock * stockPx).round())}).';
        lesson = 'Las acciones suben y bajan: mientras más tiempo inviertes y más diversificas, menos riesgo.';
        opts.add(TOpt('sb500', '📈 Comprar ${tMoney(500)}', enabled: p.cash >= 500));
        opts.add(TOpt('sb1000', '📈 Comprar ${tMoney(1000)}', enabled: p.cash >= 1000));
        opts.add(TOpt('ss', '📉 Vender todo (${tMoney((p.stock * stockPx).round())})', enabled: p.stock > 0));
        break;
      case 'crypto':
        title = '₿ Criptomonedas';
        text = 'Precio: ${tMoney(cryptoPx.round())}. Tienes ${p.crypto.toStringAsFixed(1)} (valen ${tMoney((p.crypto * cryptoPx).round())}).';
        lesson = 'Las criptos pueden duplicarse o perder casi todo en poco tiempo: solo una pequeña parte.';
        opts.add(TOpt('cb300', '₿ Comprar ${tMoney(300)}', enabled: p.cash >= 300));
        opts.add(TOpt('cb800', '₿ Comprar ${tMoney(800)}', enabled: p.cash >= 800));
        opts.add(TOpt('cs', '💥 Vender todo (${tMoney((p.crypto * cryptoPx).round())})', enabled: p.crypto > 0));
        break;
      default: // ins
        title = '🛡️ Seguros';
        text = 'Pagas la prima cada mes. Protegen de emergencias que cuestan mucho más.';
        lesson = 'Un seguro cambia un gran riesgo por un pequeño pago mensual.';
        for (final k in tPremium.keys) {
          final has = p.ins.contains(k);
          opts.add(TOpt('ins_$k', has ? '❌ Cancelar ${tInsName[k]}' : '✅ Contratar ${tInsName[k]} (${tMoney(prem(p, k))}/mes)'));
        }
        break;
    }
    opts.add(const TOpt('end', 'Listo, seguir'));
    pending = TPending(kind, title, text, opts, lesson: lesson);
  }

  void _ownableLanding(TPlayer p) {
    final s = tSquares[p.pos];
    final o = owner[p.pos];
    final me_ = ps.indexOf(p);
    if (o == null) {
      final pr = price(p, p.pos);
      final down = (pr * downRate(p, p.pos)).round();
      final vip = vipNeed(p.pos);
      final vipOk = p.status >= vip;
      pending = TPending('buy', '${s.emoji} ${s.name}',
          '${s.desc}${vip > 0 ? '\n⭐ Estatus necesario: $vip (tú tienes ${p.status})${vipOk ? ' ✅' : ' ❌ — compra un smartphone, auto o casa en el 🛍️ centro comercial'}' : ''}\n\nPrecio: ${tMoney(pr)}${pr < s.cost ? ' (¡15% de descuento por ser emprendedor!)' : ''} · te dará ≈${tMoney(s.income)} cada mes · si otro jugador cae aquí, te paga ${tMoney(s.landing)}.',
          [
            TOpt('buy', '💵 Comprar al contado (${tMoney(pr)})', enabled: vipOk && p.cash >= pr),
            TOpt('mort', '🏦 Comprar con crédito (entrada ${tMoney(down)}, ${(downRate(p, p.pos) * 100).round()}%)', enabled: vipOk && p.cash >= down && p.noLoan == 0),
            const TOpt('end', 'No comprar'),
          ],
          lesson: s.kind == 'prop'
              ? 'Un activo te pone dinero en el bolsillo; el arriendo y la renta son ingresos pasivos.'
              : 'Un negocio genera ganancias aunque no trabajes, pero puede tener pérdidas.');
    } else if (o == me_) {
      final opts = <TOpt>[];
      final sq = p.pos;
      final lvl = level[sq] ?? 0;
      final gi = tGroupOf(sq);
      final full = ownsGroup(me_, sq);
      var text = 'Es tuyo. Valor actual: ${tMoney(s.kind == 'prop' ? propValue(sq) : bizValue(p, sq))}.\n'
          'Renta si alguien cae aquí: ${tMoney(rentOf(sq))}.';
      if (mortgaged.contains(sq)) text += '\n⛔ Está hipotecada: no cobra renta ni da ingresos.';
      if (lvl > 0) text += '\n${lvl >= 5 ? '🏨 Tiene hotel/cadena' : '🏠 Tiene $lvl casa(s)/sucursal(es)'}.';
      if (!full) {
        text += '\n🔒 Para construir casas y hoteles necesitas TODO el grupo "${tGroupNames[gi]}" (${tGroups[gi].map((x) => tSquares[x].emoji).join(' ')}). Con todo el grupo, la renta se duplica.';
      } else if (lvl == 0 && !mortgaged.contains(sq)) {
        text += '\n🌟 ¡Tienes todo el grupo (monopolio)! La renta se duplica y puedes construir.';
      }
      if (s.kind == 'biz') {
        final st = p.biz[sq] ?? 0;
        text += '\nEmpleados: $st/2.';
        opts.add(TOpt('hire', '🧑‍💼 Contratar empleado (${tMoney(tStaffCost)}): +${tMoney(tStaffGain)} al mes, pero sueldo+décimos+IESS ${tMoney(tStaffWage)}/mes', enabled: st < 2 && p.cash >= tStaffCost));
        final ad = ads[sq] ?? 0;
        text += '\nPublicidad: ${ad == 0 ? 'ninguna' : (ad == 1 ? 'redes sociales (cobro x2)' : 'radio/TV nacional (cobro x3)')}.';
        if (ad < 1) opts.add(TOpt('ads1', '📱 Campaña en redes sociales / TikTok Ads (${tMoney(tAdsSocial)}): duplica el cobro a quien caiga aquí', enabled: p.cash >= tAdsSocial));
        if (ad < 2) opts.add(TOpt('ads2', '📺 Radio / TV nacional (${tMoney(tAdsMedia)}): triplica el cobro y suma ${tMoney(tAdsMediaMonthly)}/mes', enabled: p.cash >= tAdsMedia));
      }
      if (lvl < 5) {
        opts.add(TOpt('build', '${lvl == 4 ? '🏨 Construir hotel/cadena' : '🏠 Construir casa/sucursal ${lvl + 1}'} (${tMoney(buildCost(sq))}) → renta ${tMoney((s.landing * tRentMult[lvl + 1]).round())}',
            enabled: canBuild(p, sq)));
      }
      if (lvl > 0) opts.add(TOpt('unbuild', '🔻 Vender una construcción (+${tMoney((buildCost(sq) / 2).round())})'));
      if (mortgaged.contains(sq)) {
        final ln = p.loans.where((l) => l.kind == 'prenda' && l.sq == sq).toList();
        final cost = ln.isEmpty ? 0 : (ln.first.principal * 1.1).round();
        opts.add(TOpt('unpledge', '✅ Deshipotecar (${tMoney(cost)})', enabled: ln.isNotEmpty && p.cash >= cost));
      } else {
        opts.add(TOpt('pledge', '🏦 Hipotecar (recibes ${tMoney((s.cost * 0.5).round())}, sin renta mientras tanto)', enabled: lvl == 0 && p.noLoan == 0));
      }
      opts.add(const TOpt('sell', '💸 Vender'));
      opts.add(const TOpt('end', 'Seguir'));
      pending = TPending('own', '${s.emoji} ${s.name}', text, opts,
          lesson: 'Monopolio: con todo el grupo duplicas la renta y puedes construir casas y hoteles, que la multiplican hasta 15 veces.');
    } else {
      final who = ps[o];
      final fee = rentOf(p.pos);
      if (fee <= 0) {
        _say('${s.emoji} ${s.name} es de ${who.name}, pero está hipotecada: no cobra renta.');
        return;
      }
      final lvl = level[p.pos] ?? 0;
      final extra = lvl >= 5
          ? ' (¡con hotel!)'
          : (lvl > 0 ? ' (con $lvl casa(s))' : (ownsGroup(o, p.pos) ? ' (¡renta doble: tiene todo el grupo!)' : ''));
      _say('${s.emoji} ${s.name} es de ${who.name}: pagas ${tMoney(fee)}$extra.');
      final before = p.cash;
      _creditor = who;
      final ok = _pay(p, fee, 'la renta');
      _creditor = null;
      if (ok) {
        who.cash += fee;
        who.taxBase += fee;
        who.rentGot += fee;
        p.rentPaid += fee;
        who.story.add('Turno ${min(round, rounds)} · 💰 ${p.name} cayó en tu ${s.name} y te pagó ${tMoney(fee)} de renta.');
        _say('💰 ${who.name} cobra ${tMoney(fee)} (tú tenías ${tMoney(before)}).');
        pending = TPending('rent', '💸 Pagas renta',
            '${s.emoji} ${s.name} es de ${who.name}.\nRenta: ${tMoney(fee)}$extra.',
            [const TOpt('end', 'Pagar y seguir')],
            lesson: 'Los dueños de propiedades cobran cada vez que alguien cae allí: es ingreso pasivo. Con monopolio y hoteles la renta se dispara.');
      }
    }
  }

  // ------------------------------------------------------------------
  // Eventos
  // ------------------------------------------------------------------
  void _drawEvent(TPlayer p) {
    if (_eventBag.isEmpty) {
      final ids = tEvents.map((e) => e.id).toList()..shuffle(rng);
      _eventBag.addAll(ids);
    }
    final id = _eventBag.removeLast();
    final e = tEventById(id);
    lastEvent = e;
    lastEventBy = p.name;
    p.lessons.add(e.lesson);
    final tag = '${e.emoji} ${e.title}';
    switch (id) {
      case 'crash':
        stockPx *= 0.65;
        cryptoPx *= 0.5;
        break;
      case 'pandemia':
        pandemic = 3;
        stockPx *= 0.85;
        break;
      case 'cripto_boom':
        cryptoPx *= 1.8;
        break;
      case 'cripto_bust':
        cryptoPx *= 0.5;
        break;
      case 'inflacion':
        infl = min(1.5, infl + 0.2);
        re *= 1.05;
        break;
      case 'temporada_alta':
        bigSales = 3;
        badSales = 0;
        break;
      case 'mala_temporada':
        badSales = 3;
        bigSales = 0;
        break;
      case 'aranceles':
        goodsMul = max(0.6, goodsMul - 0.25);
        break;
      case 'medico':
        _pay(p, p.ins.contains('salud') ? 40 : 400, 'la emergencia médica');
        break;
      case 'incendio':
        if (p.biz.isEmpty) {
          _say('$tag: por suerte no tienes negocios… ¡salvado!');
        } else {
          _pay(p, p.ins.contains('negocio') ? 60 : 700, 'los daños del incendio');
        }
        break;
      case 'robo':
        final x = min(400, (p.cash * 0.4).round());
        p.cash -= x;
        break;
      case 'ciber':
        if (p.biz.keys.any((s) => s == 22 || s == 29)) {
          _pay(p, p.ins.contains('negocio') ? 60 : 600, 'el rescate del ciberataque');
        } else {
          _say('$tag: no tienes negocios en línea, ¡te salvas!');
        }
        break;
      case 'demanda':
        if (p.ins.contains('legal')) {
          _pay(p, 50, 'los abogados');
        } else {
          _pay(p, 500, 'los abogados');
          p.skip = 1;
          pot += 500;
          _say('⚖️ Pierdes un turno por el juicio.');
        }
        break;
      case 'despido':
        if (p.employed) {
          p.employed = false;
        } else if (p.biz.isNotEmpty) {
          _say('📭 Se va tu mejor cliente: pierdes parte de tus ventas.');
          _pay(p, 250, 'la pérdida de tu cliente');
        } else {
          _say('$tag: no tenías empleo ni negocio, así que nada cambia.');
        }
        break;
      case 'ascenso':
        if (p.employed) {
          p.bonusSalary += 80;
        } else if (p.biz.isNotEmpty) {
          _say('🏅 ¡Llega un gran contrato para tu negocio! +${tMoney(300)}.');
          _income(p, 300);
        }
        break;
      case 'subsidio':
        _income(p, 200);
        break;
      case 'carro':
        if (p.car) _pay(p, 250, 'la reparación');
        break;
      case 'bono':
        _income(p, p.employed ? 150 : 50);
        break;
    }
    _say('$tag: ${e.desc}');
    pending = TPending('event', tag, e.desc, [const TOpt('end', 'Entendido')], lesson: e.lesson);
  }

  // ------------------------------------------------------------------
  // Decisiones
  // ------------------------------------------------------------------
  bool choose(String id) {
    if (phase != 'decide') return false;
    final pd = pending;
    if (pd == null) return false;
    final p = me;
    if (id == 'end') {
      _rec('c:end');
      if (pd.kind == 'jailent') {
        final fine = (max(0, netWorth(p)) * 0.2).round();
        _say('⚖️ ${p.name} cumple la detención y paga la multa del SRI: ${tMoney(fine)}.');
        _pay(p, fine, 'la multa del SRI');
        pot += fine;
      }
      pending = null;
      return true;
    }
    final opt = pd.opts.where((o) => o.id == id).toList();
    if (opt.isEmpty || !opt.first.enabled) return false;
    _rec('c:$id');
    var keep = false; // el menú sigue abierto
    var retax = false;
    final sq = tSquares[p.pos];
    switch (id) {
      case 'job':
        p.employed = true;
        _say('💼 ¡Tienes empleo! Cobrarás ${tMoney(tSalary + p.bonusSalary)} al mes.');
        break;
      case 'study':
        p.cash -= tEduCost;
        p.edu++;
        p.credit = min(850, p.credit + 15);
        _say('🎓 Estudiaste: tu sueldo sube 20%.');
        break;
      case 'buy':
        if (pd.kind == 'clothes') {
          p.cash -= 100;
          p.joy += 2;
          _say('👕 Te das un gusto (-${tMoney(100)}). +2 felicidad.');
        } else {
          p.cash -= price(p, p.pos);
          _acquire(p, p.pos);
        }
        break;
      case 'mort':
        final pr = price(p, p.pos);
        final down = (pr * downRate(p, p.pos)).round();
        p.cash -= down;
        p.loans.add(TLoan(pr - down, 0.02, 'hipoteca', sq: p.pos));
        _say('🏦 Compraste con crédito: entrada ${tMoney(down)} y deuda de ${tMoney(pr - down)} al 2% mensual.');
        _acquire(p, p.pos);
        break;
      case 'vac':
        p.cash -= 200;
        p.joy += 3;
        _say('🌴 ¡Vacaciones! (-${tMoney(200)}). +3 felicidad.');
        break;
      case 'imp':
        p.cash -= tImportCost;
        p.goods = tImportCost;
        p.goodsAge = 0;
        _say('🚢 Importaste mercadería por ${tMoney(tImportCost)}. Véndela en 📦 Mercado.');
        break;
      case 'buycar':
        p.cash -= tCarPrice;
        p.car = true;
        p.carValue = tCarPrice;
        p.joy += 2;
        _say('🚗 Compraste un auto. +2 felicidad.');
        break;
      case 'fincar':
        final down = (tCarPrice * 0.2).round();
        p.cash -= down;
        p.loans.add(TLoan(tCarPrice - down, 0.025, 'banco'));
        p.car = true;
        p.carValue = tCarPrice;
        p.joy += 2;
        _say('🚗 Compraste un auto financiado: entrada ${tMoney(down)} y deuda de ${tMoney(tCarPrice - down)}.');
        break;
      case 'sellcar':
        p.cash += p.carValue;
        _say('🚗 Vendiste el auto por ${tMoney(p.carValue)}.');
        p.car = false;
        p.carKind = 0;
        p.carValue = 0;
        break;
      case 'mall_phone':
        p.cash -= tPhonePrice;
        p.phone = true;
        p.joy += 1;
        _say('📱 Compraste un smartphone (incluye IVA ${tMoney((tPhonePrice * 0.15 / 1.15).round())}): +1 estatus. Plan: ${tMoney(tPhonePlan)}/mes.');
        break;
      case 'mall_car1':
      case 'mall_car2':
      case 'mall_car1f':
      case 'mall_car2f':
        final kind = id.startsWith('mall_car2') ? 2 : 1;
        final price = kind == 2 ? tCarNew : tCarUsed;
        final fin = id.endsWith('f');
        final down = fin ? (price * 0.2).round() : price;
        p.cash -= down;
        if (fin) p.loans.add(TLoan(price - down, 0.12 / 12, 'banco'));
        p.car = true;
        p.carKind = kind;
        p.carValue = price;
        p.joy += 2;
        _say('🚗 Compraste un ${_carName(kind)}${fin ? ' financiado (entrada ${tMoney(down)}, deuda ${tMoney(price - down)})' : ''}. +${kind} estatus y ${tMoney(carCost(p))} de gastos al mes.');
        break;
      case 'mall_dep':
      case 'mall_depf':
      case 'mall_casa':
      case 'mall_casaf':
        final isCasa = id.startsWith('mall_casa');
        final hp = isCasa ? tCasa : tDepto;
        final hfin = id.endsWith('f');
        final hdown = hfin ? (hp * 0.2).round() : hp;
        p.cash -= hdown;
        if (hfin) p.loans.add(TLoan(hp - hdown, 0.095 / 12, 'vivienda', sq: isCasa ? 101 : 100));
        if (isCasa) {
          p.casa = true;
        } else {
          p.depto = true;
        }
        final first = p.homeFirst == 0;
        if (first) p.homeFirst = isCasa ? 2 : 1;
        p.joy += 3;
        _say('${isCasa ? '🏡' : '🏢'} Compraste ${isCasa ? 'una casa' : 'un departamento'}${hfin ? ' con hipoteca (entrada ${tMoney(hdown)}, deuda ${tMoney(hp - hdown)})' : ''}. '
            '${first ? 'Es tu vivienda: ¡ya no pagas arriendo!' : 'Lo rentas: ${tMoney(isCasa ? 480 : 260)} al mes.'} +${isCasa ? 3 : 2} estatus.');
        break;
      case 'mall_sdep':
      case 'mall_scasa':
        final sc = id == 'mall_scasa';
        final val = homeValue(sc ? tCasa : tDepto);
        var got = val;
        for (final l in p.loans.where((l) => l.sq == (sc ? 101 : 100)).toList()) {
          got -= l.principal;
          p.loans.remove(l);
        }
        p.cash += got;
        if (sc) {
          p.casa = false;
        } else {
          p.depto = false;
        }
        if (p.homeFirst == (sc ? 2 : 1)) p.homeFirst = sc ? (p.depto ? 1 : 0) : (p.casa ? 2 : 0);
        _say('💸 Vendiste ${sc ? 'la casa' : 'el departamento'} y recibiste ${tMoney(got)} (tras pagar la hipoteca).');
        if (p.cash < 0) {
          final d = -p.cash;
          p.cash = 0;
          _pay(p, d, 'la deuda de la venta');
        }
        break;
      case 'jbail':
        p.cash -= tBail;
        pot += tBail;
        p.skip = 0;
        p.suspend = 0;
        _say('💵 ${p.name} paga la fianza de ${tMoney(tBail)} y sale de inmediato. Sus negocios siguen produciendo.');
        break;
      case 'contador':
        p.cash -= tContador;
        p.accountant = true;
        _say('🧮 Contrataste un Contador Tributario: pagarás la mitad de impuestos.');
        retax = true;
        break;
      case 'ads1':
        p.cash -= tAdsSocial;
        ads[p.pos] = 1;
        _say('📱 Campaña en redes sociales: ahora ${tSquares[p.pos].name} cobra el doble a quien caiga.');
        break;
      case 'ads2':
        p.cash -= tAdsMedia;
        ads[p.pos] = 2;
        _say('📺 Campaña en radio y TV nacional: ${tSquares[p.pos].name} cobra el triple y suma ${tMoney(tAdsMediaMonthly)} cada mes.');
        break;
      case 'pwd':
        p.cash += p.poliza;
        _say('⬆️ Retiraste ${tMoney(p.poliza)} de tu póliza.');
        p.poliza = 0;
        keep = true;
        break;
      case 'taxfull':
        final due = taxDue(p);
        _pay(p, due, 'los impuestos');
        pot += due;
        p.taxPaid += due;
        p.taxBase = 0;
        _say('🧾 Declaraste todo y pagaste ${tMoney(due)}. ¡Buen ciudadano!');
        break;
      case 'taxhalf':
        final due = taxDue(p);
        final half = (due / 2).round();
        _pay(p, half, 'los impuestos');
        pot += half;
        p.taxPaid += half;
        p.taxBase = 0;
        if (rng.nextDouble() < 0.35) {
          final fine = (due - half) * 3;
          _say('🔍 ¡Auditoría! Te descubren: pagas una multa de ${tMoney(fine)}.');
          _pay(p, fine, 'la multa');
          pot += fine;
          p.credit = max(300, p.credit - 40);
          p.evaded++;
          _goJail(p, 'tax');
        } else {
          _say('😬 Esta vez no te auditaron… pero evadir es un delito y el riesgo siempre está.');
        }
        break;
      case 'hire':
        p.cash -= tStaffCost;
        p.biz[p.pos] = (p.biz[p.pos] ?? 0) + 1;
        _say('🧑‍💼 Contrataste un empleado en ${sq.name}: aporta ${tMoney(tStaffGain)} al mes y cuesta ${tMoney(tStaffWage)} (sueldo, décimos e IESS).');
        break;
      case 'build':
        final lv = (level[p.pos] ?? 0) + 1;
        p.cash -= buildCost(p.pos);
        level[p.pos] = lv;
        _say(lv >= 5
            ? '🏨 ¡${p.name} construye un HOTEL/cadena en ${sq.name}! Renta: ${tMoney(rentOf(p.pos))}.'
            : '🏠 ${p.name} construye ${lv > 1 ? 'otra' : 'una'} casa/sucursal en ${sq.name}. Renta: ${tMoney(rentOf(p.pos))}.');
        break;
      case 'unbuild':
        level[p.pos] = (level[p.pos] ?? 1) - 1;
        p.cash += (buildCost(p.pos) / 2).round();
        _say('🔻 Vendiste una construcción de ${sq.name}.');
        break;
      case 'pledge':
        final loan = (sq.cost * 0.5).round();
        p.cash += loan;
        p.loans.add(TLoan(loan, 0.015, 'prenda', sq: p.pos));
        mortgaged.add(p.pos);
        _say('🏦 Hipotecaste ${sq.name}: recibes ${tMoney(loan)}, pero no cobra renta hasta que la recuperes.');
        break;
      case 'unpledge':
        final ln = p.loans.firstWhere((l) => l.kind == 'prenda' && l.sq == p.pos);
        p.cash -= (ln.principal * 1.1).round();
        p.loans.remove(ln);
        mortgaged.remove(p.pos);
        _say('✅ Recuperaste ${sq.name}: vuelve a cobrar renta.');
        break;
      case 'sell':
        _sellAsset(p, p.pos);
        break;
      case 'wd':
        p.cash += p.savings;
        _say('⬆️ Retiraste ${tMoney(p.savings)} de tus ahorros.');
        p.savings = 0;
        keep = true;
        break;
      case 'sb500':
      case 'sb1000':
        final n = id == 'sb500' ? 500 : 1000;
        p.cash -= n;
        p.stock += n / stockPx;
        _say('📈 Compraste acciones por ${tMoney(n)}.');
        keep = true;
        break;
      case 'ss':
        final v = (p.stock * stockPx).round();
        p.cash += v;
        p.stock = 0;
        _say('📉 Vendiste acciones por ${tMoney(v)}.');
        keep = true;
        break;
      case 'cb300':
      case 'cb800':
        final n = id == 'cb300' ? 300 : 800;
        p.cash -= n;
        p.crypto += n / cryptoPx;
        _say('₿ Compraste criptos por ${tMoney(n)}.');
        keep = true;
        break;
      case 'cs':
        final v = (p.crypto * cryptoPx).round();
        p.cash += v;
        p.crypto = 0;
        _say('💥 Vendiste criptos por ${tMoney(v)}.');
        keep = true;
        break;
      default:
        if (id.startsWith('pdep')) {
          final pc = int.parse(id.substring(4));
          final amt = (p.cash * pc / 100).floor();
          p.cash -= amt;
          p.poliza += amt;
          _say('🏛️ Pusiste ${tMoney(amt)} en tu póliza de acumulación.');
          keep = true;
        } else if (id.startsWith('dep')) {
          final pc = int.parse(id.substring(3));
          final amt = (p.cash * pc / 100).floor();
          p.cash -= amt;
          p.savings += amt;
          _say('🏦 Depositaste ${tMoney(amt)}.');
          keep = true;
        } else if (id.startsWith('rep')) {
          final i = int.parse(id.substring(3));
          final l = p.loans[i];
          final x = min(l.principal, p.cash);
          p.cash -= x;
          l.principal -= x;
          _say('💳 Pagaste ${tMoney(x)} de tu deuda.');
          if (l.principal <= 0) {
            p.loans.removeAt(i);
            p.credit = min(850, p.credit + 10);
            _say('🎉 ¡Deuda pagada! Sube tu crédito.');
          }
          keep = true;
        } else if (id.startsWith('loan')) {
          final n = int.parse(id.substring(4));
          final r = loanRate(p);
          p.cash += n;
          p.loans.add(TLoan(n, r, 'banco'));
          _say('💳 Pediste ${tMoney(n)} al ${(r * 100).toStringAsFixed(1)}% mensual. ¡Tendrás que devolverlo!');
          keep = true;
        } else if (id.startsWith('ins_')) {
          final k = id.substring(4);
          if (p.ins.contains(k)) {
            p.ins.remove(k);
            _say('❌ Cancelaste el ${tInsName[k]}.');
          } else {
            p.ins.add(k);
            _say('✅ Contrataste el ${tInsName[k]}: ${tMoney(prem(p, k))} al mes.');
          }
          keep = true;
        }
    }
    if (pending != null && !identical(pending, pd) && pending!.kind.startsWith('jail')) return true; // nueva detención
    if (keep) {
      _menuPending(p, tSquares[p.pos].kind);
    } else {
      pending = null;
    }
    if (retax) _taxLanding(p);
    return true;
  }

  void _acquire(TPlayer p, int sq) {
    owner[sq] = ps.indexOf(p);
    if (tSquares[sq].kind == 'prop') {
      p.props.add(sq);
    } else {
      p.biz[sq] = 0;
    }
    _say('${tSquares[sq].emoji} ¡${p.name} compra ${tSquares[sq].name}!');
  }

  void _sellAsset(TPlayer p, int sq) {
    final t = tSquares[sq];
    var v = t.kind == 'prop' ? (propValue(sq) * 0.95).round() : bizValue(p, sq);
    final mort = p.loans.where((l) => l.sq == sq).toList();
    for (final l in mort) {
      v -= l.principal;
      p.loans.remove(l);
    }
    p.cash += v;
    if (p.cash < 0) {
      final d = -p.cash;
      p.cash = 0;
      _pay(p, d, 'la deuda de la venta');
    }
    owner.remove(sq);
    p.props.remove(sq);
    p.biz.remove(sq);
    level.remove(sq);
    ads.remove(sq);
    mortgaged.remove(sq);
    _say('💸 ${p.name} vende ${t.name} y recibe ${tMoney(max(0, v))} (tras pagar su hipoteca).');
  }

  // ------------------------------------------------------------------
  // Turnos y mercado
  // ------------------------------------------------------------------
  bool endTurn() {
    if (phase != 'decide' || pending != null) return false;
    _rec('end');
    final pl = me;
    if (d1 > 0 && d1 == d2 && pl.dbl > 0 && pl.dbl < 3 && pl.jail == 0 && pl.skip == 0) {
      turnLog.clear();
      phase = 'roll';
      _say('🎲 ¡Dobles! ${pl.name} tira otra vez.');
      return true;
    }
    pl.dbl = 0;
    cur++;
    turnLog.clear();
    phase = 'roll';
    if (cur >= ps.length) {
      cur = 0;
      round++;
      _tick();
      if (round > rounds || freedom != null) {
        phase = 'over';
        for (final p in ps) {
          p.history.add(netWorth(p));
        }
      }
    }
    return true;
  }

  void _tick() {
    stockPx = max(10, stockPx * exp(0.008 + 0.045 * _z()));
    cryptoPx = max(2, cryptoPx * exp(0.01 + 0.16 * _z()));
    re = max(0.6, re * (1 + 0.004 + 0.012 * _z()));
    goodsMul = (goodsMul + (1.0 - goodsMul) * 0.15 + 0.04 * _z()).clamp(0.6, 1.5);
    infl = max(1.0, infl - 0.03);
    if (pandemic > 0) pandemic--;
    if (bigSales > 0) bigSales--;
    if (badSales > 0) badSales--;
    for (final p in ps) {
      if (round % 3 == 0) p.history.add(netWorth(p));
    }
  }

  // ------------------------------------------------------------------
  // Robots
  // ------------------------------------------------------------------
  bool runBots() {
    var played = false;
    var guard = 0;
    while (!over && me.bot && guard++ < 50) {
      _botActing = true;
      _botPlay(me);
      _botActing = false;
      played = true;
    }
    return played;
  }

  double _score(TPlayer p, int sq) {
    final s = tSquares[sq];
    final buffer = p.style == 'ahorrador' ? 700 : (p.style == 'arriesgado' ? 150 : 400);
    var v = 0.0;
    switch (s.kind) {
      case 'job':
        v = p.employed ? 5 : (p.role == 'ent' ? (p.biz.isEmpty && p.cash < 500 ? 60 : 0) : 100);
        break;
      case 'gig':
        v = p.cash < 300 ? 45 : 10;
        break;
      case 'bank':
        v = p.cash > buffer + 400 ? 30 : 0;
        break;
      case 'edu':
        v = p.employed && p.edu < 2 && p.cash >= tEduCost + 150 ? 40 : 0;
        break;
      case 'loan':
        v = !p.employed && p.cash < 100 && p.debt < 800 ? 35 : 0;
        break;
      case 'gojail':
        v = -100;
        break;
      case 'tax':
        v = p.taxBase > 0 ? -15 : 0;
        break;
      case 'crisis':
        v = (p.employed || p.biz.isNotEmpty) ? -25 : 0;
        break;
      case 'mall':
      case 'car':
        v = 0;
        break;
      case 'health':
      case 'shop':
        v = -8;
        break;
      case 'ins':
        v = p.cash > 500 && !p.ins.contains('salud') ? 15 : 0;
        break;
      case 'prop':
      case 'biz':
        final o = owner[sq];
        if (o == null) {
          final pr = price(p, sq);
          final canBuy = p.cash - pr >= buffer ~/ 2 && p.status >= vipNeed(sq);
          final canMort = p.style != 'ahorrador' && p.status >= vipNeed(sq) && p.cash >= pr * downRate(p, sq) + buffer ~/ 2 && p.debt < 5000;
          v = canBuy ? 60 : (canMort ? 45 : 0);
        } else if (o == ps.indexOf(p)) {
          v = canBuild(p, sq) && p.cash >= buildCost(sq) + buffer ~/ 2 ? 30 : (s.kind == 'biz' && (p.biz[sq] ?? 0) < 2 && p.cash >= tStaffCost + buffer ? 20 : 0);
        } else {
          v = -s.landing / 12;
        }
        break;
      case 'stock':
        v = p.stock > 0 && p.cash < 150 ? 25 : 0;
        break;
      default:
        v = 0;
    }
    return v;
  }

  String _botMove(TPlayer p) {
    var best = 'sum';
    var bv = -1e9;
    for (final o in ['sum', 'a', 'b']) {
      final steps = stepsFor(o);
      final dest = (p.pos + steps) % tBoard;
      var v = _score(p, dest);
      if (p.pos + steps >= tBoard && p.employed) v += 10; // cobra al pasar por la salida
      if (o == 'sum') v += 0.5; // a igualdad, avanzar más
      if (v > bv) {
        bv = v;
        best = o;
      }
    }
    return best;
  }

  void _botPlay(TPlayer p) {
    if (phase == 'setup') {
      rollRole();
      return;
    }
    if (p.jail > 0 && p.cash >= tJailFee + 400) payJail();
    roll();
    if (phase == 'move') move(_botMove(p));
    var g = 0;
    while (pending != null && g++ < 12) {
      final id = _botChoose(p, pending!);
      if (id == 'end' || !choose(id)) {
        pending = null;
      }
    }
    pending = null;
    endTurn();
  }

  String _botChoose(TPlayer p, TPending pd) {
    bool ok(String id) => pd.opts.any((o) => o.id == id && o.enabled);
    final buffer = p.style == 'ahorrador' ? 700 : (p.style == 'arriesgado' ? 150 : 400);
    switch (pd.kind) {
      case 'job':
        if (p.role == 'ent' && (p.biz.isNotEmpty || p.cash >= 500)) return 'end';
        return ok('job') ? 'job' : 'end';
      case 'edu':
        return ok('study') && p.cash >= tEduCost + 100 ? 'study' : 'end';
      case 'clothes':
      case 'rest':
        return 'end';
      case 'import':
        return ok('imp') && p.style == 'arriesgado' && p.cash >= tImportCost + buffer ? 'imp' : 'end';
      case 'tax':
        if (ok('contador') && p.cash > tContador + buffer + 200 && p.taxBase > 600) return 'contador';
        if (!ok('taxfull') && !ok('taxhalf')) return 'end';
        return ok('taxhalf') && p.style == 'arriesgado' && rng.nextDouble() < 0.3 ? 'taxhalf' : 'taxfull';
      case 'car':
        return 'end';
      case 'mall':
        if (ok('mall_phone') && p.style != 'ahorrador' && p.cash >= tPhonePrice + buffer + 300 && (p.biz.isNotEmpty || p.role == 'ent')) return 'mall_phone';
        return 'end';
      case 'jailent':
        return ok('jbail') && p.cash >= tBail + 200 ? 'jbail' : 'end';
      case 'buy':
        final s = tSquares[p.pos];
        final pr = price(p, p.pos);
        if (ok('buy') && p.cash - pr >= buffer ~/ 2) return 'buy';
        if (ok('mort') && p.style != 'ahorrador' && p.cash >= (pr * downRate(p, p.pos)) + buffer ~/ 2 && p.debt < 5000) return 'mort';
        return 'end';
      case 'own':
        if (ok('build') && p.cash >= buildCost(p.pos) + buffer ~/ 2) return 'build';
        if (ok('hire') && p.cash >= tStaffCost + buffer && p.style != 'ahorrador') return 'hire';
        if (ok('ads1') && p.cash >= tAdsSocial + buffer) return 'ads1';
        return 'end';
      case 'bank':
        if (p.debt > 0 && p.cash > 600) {
          for (var i = 0; i < p.loans.length; i++) {
            if (ok('rep$i') && p.loans[i].kind != 'hipoteca') return 'rep$i';
          }
        }
        if (ok('pdep50') && p.cash > buffer + 400) return p.style == 'ahorrador' ? 'pdep50' : 'pdep25';
        if (ok('dep50') && p.cash > buffer + 400) return p.style == 'ahorrador' ? 'dep50' : 'dep25';
        return 'end';
      case 'loan':
        if (p.employed && p.debt < 2000 && p.cash < 600 && p.style != 'ahorrador' && ok('loan1000')) return 'loan1000';
        if (!p.employed && p.cash < 100 && ok('loan500') && p.debt < 800) return 'loan500';
        for (var i = 0; i < p.loans.length; i++) {
          if (ok('rep$i') && p.cash > 900) return 'rep$i';
        }
        return 'end';
      case 'stock':
        if (p.stock > 0 && p.cash < 150) return 'ss';
        if (p.style != 'ahorrador' && ok('sb500') && p.cash > buffer + 900 && p.stock * stockPx < 1200) return 'sb500';
        return 'end';
      case 'crypto':
        if (p.style == 'arriesgado' && ok('cb300') && p.cash > buffer + 1000 && p.crypto * cryptoPx < 600) return 'cb300';
        return 'end';
      case 'ins':
        if (p.cash > 500) {
          if (!p.ins.contains('salud') && ok('ins_salud')) return 'ins_salud';
          if (p.biz.isNotEmpty && !p.ins.contains('negocio') && ok('ins_negocio')) return 'ins_negocio';
        }
        return 'end';
      default:
        return 'end';
    }
  }

  // ------------------------------------------------------------------
  // Premios
  // ------------------------------------------------------------------
  List<int> standings() {
    final o = List<int>.generate(ps.length, (i) => i);
    o.sort((a, b) {
      if (freedom == a && freedom != b) return -1;
      if (freedom == b && freedom != a) return 1;
      return netWorth(ps[b]).compareTo(netWorth(ps[a]));
    });
    return o;
  }

  List<TAward> awards() {
    final res = <TAward>[];
    final used = <int>{};
    void give(String emoji, String title, String why, num Function(TPlayer) f, {bool Function(TPlayer)? q}) {
      var best = -1;
      num bv = 0;
      for (var i = 0; i < ps.length; i++) {
        if (used.contains(i)) continue;
        if (q != null && !q(ps[i])) continue;
        final v = f(ps[i]);
        if (best < 0 || v > bv) {
          best = i;
          bv = v;
        }
      }
      if (best >= 0) {
        used.add(best);
        res.add(TAward(emoji, title, why, best));
      }
    }

    if (freedom != null) {
      used.add(freedom!);
      res.add(TAward('🏝️', 'Libertad financiera', 'Sus ingresos pasivos cubrieron sus gastos.', freedom!));
    }
    give('🐜', 'Ahorrador', 'El que más dinero guardó en el banco.', (p) => p.savings, q: (p) => p.savings > 0);
    give('🏢', 'Emprendedor', 'El que más negocios abrió.', (p) => p.biz.length * 10 + p.biz.values.fold(0, (a, b) => a + b), q: (p) => p.biz.isNotEmpty);
    give('🏠', 'Propietario', 'El que más inmuebles compró.', (p) => p.props.length, q: (p) => p.props.isNotEmpty);
    give('📈', 'Inversionista', 'El que más invirtió en bolsa y cripto.', (p) => p.stock * stockPx + p.crypto * cryptoPx, q: (p) => p.stock + p.crypto > 0);
    give('🎓', 'Aprendiz', 'El que más estudió.', (p) => p.edu, q: (p) => p.edu > 0);
    give('🌴', 'Vida plena', 'El que más disfrutó de la vida.', (p) => p.joy, q: (p) => p.joy > 0);
    give('🧾', 'Buen ciudadano', 'El que más impuestos pagó.', (p) => p.taxPaid, q: (p) => p.taxPaid > 0);
    for (var i = 0; i < ps.length; i++) {
      if (!used.contains(i)) {
        res.add(TAward('💪', 'Valiente', 'Aprendió jugando: ¡cada error es una lección!', i));
      }
    }
    return res;
  }
}

String tMoney(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}\$$b';
}

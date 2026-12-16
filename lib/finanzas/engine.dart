// Imperio de Negocios: motor del juego de educación financiera (Dart puro).
//
// Cada turno es un mes. Cada jugador tiene 2 acciones por mes (trabajar extra,
// abrir un negocio, contratar, invertir, importar...). Al terminar el mes de todos
// ocurre un evento del mundo real (caída de la bolsa, pandemia, inflación...) y se
// cobran ingresos, gastos, intereses e impuestos.
import 'dart:math';

class Res {
  final bool ok;
  final String msg;
  const Res(this.ok, this.msg);
}

const int salaryAmt = 700; // sueldo mensual del empleo
const int livingAmt = 450; // gastos de vida mensuales
const int wageAmt = 330; // sueldo de cada empleado
const int actionsPerMonth = 2;
const int propBase = 12000; // precio base de un departamento
const int goodsCap = 300; // bodega máxima (unidades)
const double taxRate = 0.15;
const Map<String, int> premiums = {'salud': 35, 'negocio': 60, 'legal': 25};
const Map<String, String> insNames = {
  'salud': '🏥 Seguro de salud',
  'negocio': '🏪 Seguro de negocio y hogar',
  'legal': '⚖️ Seguro legal',
};
const Map<String, String> insDesc = {
  'salud': 'Cubre gastos médicos y hospitalización (enfermedades, pandemias).',
  'negocio': 'Cubre incendios, robos y ciberataques en tus negocios.',
  'legal': 'Te ayuda con abogados si te demandan.',
};

// ---------------------------------------------------------------------
// Catálogos
// ---------------------------------------------------------------------

class BizType {
  final String id, emoji, name, desc, sector;
  final int cost, base, fixed, perStaff, cap;
  final double vol;
  const BizType(this.id, this.emoji, this.name, this.desc, this.sector, this.cost, this.base,
      this.fixed, this.perStaff, this.cap, this.vol);
}

const List<BizType> bizTypes = [
  BizType('servicios', '💼', 'Agencia de servicios',
      'Vendes tu trabajo: diseño, reparaciones, clases. Barata de abrir.', 'service', 1800, 360, 170, 400, 2, 0.15),
  BizType('tienda', '🏪', 'Tienda de barrio', 'Venta de productos al detalle. Sufre si la gente no sale de casa.', 'local',
      3500, 520, 240, 400, 3, 0.12),
  BizType('online', '🛒', 'Tienda en línea', 'Vendes por internet. Atención a los ciberataques.', 'online', 4500, 660,
      280, 400, 3, 0.18),
  BizType('restaurante', '🍽️', 'Restaurante', 'Mucha gente, mucho gasto fijo. Depende de las temporadas.', 'local',
      7000, 1200, 700, 400, 5, 0.20),
  BizType('taller', '🏭', 'Taller / fábrica pequeña', 'Produces cosas. Los aranceles y la inflación te afectan.',
      'industry', 9000, 1500, 780, 400, 5, 0.15),
  BizType('fintech', '📱', 'Startup fintech', 'Una app de pagos y préstamos. Puede crecer mucho… o fallar.', 'tech',
      12000, 1700, 620, 400, 6, 0.45),
];

BizType bizType(String id) => bizTypes.firstWhere((b) => b.id == id);

class StockDef {
  final String id, emoji, name, desc;
  final double drift, vol;
  const StockDef(this.id, this.emoji, this.name, this.desc, this.drift, this.vol);
}

const List<StockDef> stockDefs = [
  StockDef('IDX', '📊', 'Fondo índice',
      'Un poquito de muchas empresas a la vez: la forma más sencilla de diversificar.', 0.008, 0.04),
  StockDef('ALI', '🥫', 'Alimentos S.A.', 'Vende comida: se mueve poco, incluso en las crisis.', 0.005, 0.025),
  StockDef('TEC', '💻', 'Tecnológica Ñ', 'Crece rápido, pero sube y baja muchísimo.', 0.012, 0.08),
  StockDef('CRY', '₿', 'Moneda-X (cripto)',
      'No tiene respaldo ni dueño. Puede duplicarse… o perder casi todo. Invierte solo lo que puedas perder.', 0.0, 0.20),
];

StockDef stockDef(String id) => stockDefs.firstWhere((s) => s.id == id);

class WantDef {
  final String id, emoji, name, desc;
  final int cost, joy;
  const WantDef(this.id, this.emoji, this.name, this.desc, this.cost, this.joy);
}

const List<WantDef> wantDefs = [
  WantDef('ropa', '👕', 'Ropa nueva', 'Un estreno para ti. Es un gusto: no vuelve en dinero.', 150, 1),
  WantDef('cena', '🍽️', 'Salir a cenar', 'Una linda noche fuera. Los pequeños gustos suman.', 60, 1),
  WantDef('celular', '📱', 'Celular nuevo', 'El último modelo. Pierde valor muy rápido.', 400, 2),
  WantDef('vacaciones', '✈️', 'Vacaciones', 'Descansar también importa, pero cuesta.', 600, 3),
];

WantDef wantDef(String id) => wantDefs.firstWhere((w) => w.id == id);

class ExpItem {
  final String emoji, label;
  final int amount;
  const ExpItem(this.emoji, this.label, this.amount);
}

class Prop {
  final String kind; // 'depto' | 'casa'
  bool live; // true: vives ahí (no pagas arriendo ni cobras renta)
  Loan? loan;
  Prop(this.kind, {this.live = false, this.loan});
  String get name => kind == 'casa' ? 'Casa' : 'Departamento';
  String get emoji => kind == 'casa' ? '🏡' : '🏢';
}

const int carPrice = 8000;

class GEvent {
  final String id, emoji, title, desc, lesson;
  const GEvent(this.id, this.emoji, this.title, this.desc, this.lesson);
}

const List<GEvent> gEvents = [
  GEvent('calma', '🌤️', 'Mes tranquilo', 'No pasó nada especial este mes.',
      'Los meses tranquilos son el mejor momento para ahorrar y revisar tu balance.'),
  GEvent('bull', '🐂', 'La bolsa está en alza', 'Las empresas reportan buenas ganancias y los precios suben.',
      'Cuando todo sube es fácil emocionarse. Invierte con calma y no con euforia.'),
  GEvent('crash', '📉', '¡Cae la bolsa!', 'Un pánico financiero hace caer las acciones y las criptomonedas.',
      'Las caídas son normales. Quien vende por pánico fija su pérdida; quien diversifica y espera suele recuperarse.'),
  GEvent('cripto_boom', '🚀', 'Furor por las criptomonedas', 'Todos hablan de la Moneda-X y su precio se dispara.',
      'Lo que sube muy rápido puede bajar igual de rápido. No inviertas por moda.'),
  GEvent('cripto_bust', '💥', 'Se desploma la cripto', 'Un fraude en un gran intercambio hace caer la Moneda-X.',
      'Las criptomonedas son muy riesgosas: invierte solo una parte pequeña.'),
  GEvent('pandemia', '🦠', 'Pandemia', 'Cierran las calles: los negocios locales venden muy poco por varios meses.',
      'Ten un fondo de emergencia, un seguro de salud y no dependas de una sola fuente de ingresos.'),
  GEvent('mala_temporada', '🌧️', 'Mala temporada de ventas', 'La gente gasta menos y las ventas bajan unos meses.',
      'Los negocios tienen altibajos: guarda dinero en los meses buenos para los malos.'),
  GEvent('temporada_alta', '🎄', 'Temporada alta', 'Fiestas y vacaciones: ¡se vende muchísimo!',
      'Aprovecha la temporada alta, pero guarda parte de las ganancias para los meses flojos.'),
  GEvent('inflacion', '🔥', 'Inflación', 'Todo sube de precio: los gastos y los costos de los negocios.',
      'La inflación le quita valor al dinero guardado en el colchón. Hacer crecer el dinero importa.'),
  GEvent('tasas_suben', '🏦', 'Suben las tasas de interés', 'El banco central sube las tasas: los préstamos se encarecen.',
      'Con tasas altas ahorrar paga más y endeudarse cuesta más. Cuidado con las deudas.'),
  GEvent('tasas_bajan', '🏦', 'Bajan las tasas de interés', 'Los préstamos se abaratan y las propiedades suben.',
      'Con tasas bajas es más barato endeudarse, pero nunca pidas más de lo que puedas pagar.'),
  GEvent('aranceles', '🚢', 'Suben los aranceles', 'El gobierno sube los impuestos a las importaciones.',
      'Los aranceles encarecen lo que importas. Antes de importar, calcula todos los costos.'),
  GEvent('huelga', '🚧', 'Huelga de transporte', 'Los camiones paran y los envíos llegan tarde.',
      'En el comercio, los retrasos también cuestan. Ten siempre un plan B.'),
  GEvent('feria', '🎪', 'Feria de comercio', 'Mucha demanda de mercadería: suben los precios.',
      'Compra barato y vende cuando la demanda sube: así ganan los comerciantes.'),
  GEvent('incendio', '🔥', 'Incendio en la zona', 'Un incendio afecta locales comerciales cercanos.',
      'Un seguro de negocio cuesta poco al mes y puede salvar todo lo que construiste.'),
  GEvent('robo', '🦹', 'Ola de robos', 'Los ladrones andan sueltos por el barrio.',
      'No guardes mucho efectivo en casa: el banco y los seguros te protegen.'),
  GEvent('medico', '🩺', 'Gasto médico inesperado', 'Alguien de tu familia se enferma y necesitas pagar un hospital.',
      'Una emergencia puede llegar en cualquier momento. El seguro y el ahorro son tu escudo.'),
  GEvent('demanda', '⚖️', 'Demanda laboral', 'Un ex empleado cree que no le pagaron lo justo.',
      'Cumple siempre los contratos con tus empleados y considera un seguro legal.'),
  GEvent('ciber', '💻', 'Ciberataque', 'Hackers atacan tiendas en línea y apps financieras.',
      'Si tienes un negocio digital, la seguridad informática también es una inversión.'),
  GEvent('subsidio', '🎁', 'Ayuda para emprendedores', 'El gobierno entrega un apoyo a quienes tienen negocios.',
      'Infórmate: hay apoyos legales para emprendedores, pero hay que pedirlos.'),
];

GEvent gEvent(String id) => gEvents.firstWhere((e) => e.id == id);

const List<String> glossaryTerms = [
  '💰 Activo|Todo lo que tienes y te da valor o dinero: efectivo, ahorros, negocios, inversiones, propiedades.',
  '📌 Pasivo|Todo lo que debes: préstamos, hipotecas, impuestos pendientes.',
  '⚖️ Patrimonio|Activos menos pasivos. Es lo que de verdad es tuyo. Gana quien lo hace crecer.',
  '🧾 Balance|Una foto de tus activos, pasivos y patrimonio en un momento.',
  '🔄 Flujo de caja|El dinero que entra menos el que sale cada mes. Si es negativo, te estás quedando sin dinero.',
  '🏦 Interés|El precio del dinero: lo que te paga el banco si ahorras, o lo que pagas si pides prestado.',
  '📈 Interés compuesto|Ganar intereses sobre los intereses. Con el tiempo hace crecer mucho el dinero.',
  '🧺 Diversificar|No poner todos los huevos en la misma canasta: repartir tu dinero en varias cosas.',
  '🔥 Inflación|Subida general de precios: con el tiempo, el mismo dinero compra menos.',
  '🛡️ Seguro (póliza)|Pagas poco cada mes para que, si pasa algo grave, la aseguradora lo pague.',
  '📊 Acción|Un pedacito de una empresa. Si le va bien, vale más.',
  '₿ Criptomoneda|Dinero digital sin respaldo de un gobierno. Muy riesgosa.',
  '🚢 Arancel|Impuesto que se paga al importar productos.',
  '🧾 Impuesto|Dinero que pagamos al Estado para escuelas, hospitales y calles. Evadirlo es un delito.',
  '🏚️ Quiebra|Cuando debes más de lo que puedes pagar y lo pierdes casi todo. Se puede volver a empezar, pero cuesta.',
  '🏠 Hipoteca|Préstamo para comprar una propiedad, que queda como garantía.',
  '📦 Importar|Comprar productos en otro país. Suele ser más barato, pero demora y pagas aranceles.',
  '🪪 Puntaje de crédito|Qué tan bien pagas tus deudas. Mientras más alto, más barato te prestan.',
];

// ---------------------------------------------------------------------
// Estado
// ---------------------------------------------------------------------

class Biz {
  final String type;
  String name;
  int staff = 0;
  int closed = 0; // meses cerrado por incendio
  Biz(this.type, this.name);
  BizType get t => bizType(type);
}

class Loan {
  int principal;
  double rate;
  String kind; // 'banco' | 'hipoteca' | 'amigo'
  Loan(this.principal, this.rate, this.kind);
}

class Deposit {
  int amount;
  int left;
  double rate;
  Deposit(this.amount, this.left, this.rate);
}

class Transit {
  int units;
  int left;
  int cost;
  Transit(this.units, this.left, this.cost);
}

class Player {
  String name;
  bool bot;
  String style; // 'ahorrador' | 'arriesgado' | 'equilibrado'
  int cash = 1000;
  int savings = 0;
  bool employed = true;
  final List<Biz> biz = [];
  final Map<String, int> hold = {'IDX': 0, 'ALI': 0, 'TEC': 0, 'CRY': 0};
  final List<Prop> estates = [];
  int get props => estates.length;
  int carValue = 0;
  int joy = 0;
  final List<Deposit> deps = [];
  final List<Loan> loans = [];
  final Set<String> ins = {};
  int goods = 0;
  int goodsCost = 0;
  final List<Transit> transit = [];
  int credit = 600;
  int jail = 0;
  int bankrupt = 0;
  int noLoanMonths = 0;
  int taxBase = 0;
  int taxChoice = 0; // 0 sin decidir, 1 honesto, 2 evadir
  bool gigDone = false;
  // estadísticas
  int taxPaid = 0, fines = 0, tradeProfit = 0, evadedEver = 0, jailEver = 0, gigs = 0;
  int bestNet = 0;
  final Set<String> lessons = {};
  final List<int> history = [];
  final List<String> report = [];

  Player(this.name, {this.bot = false, this.style = 'equilibrado'});
}

class Award {
  final String emoji, title, why;
  final int player;
  const Award(this.emoji, this.title, this.why, this.player);
}

class Finanzas {
  final int length; // meses
  final bool coop;
  final Random rng;
  final List<Player> ps;
  int month = 1;
  int cur = 0;
  int actions = actionsPerMonth;
  bool over = false;
  GEvent? lastEvent;
  final List<String> log = [];
  final Map<int, String> sched = {};

  // Mercado
  final Map<String, double> price = {'IDX': 100, 'ALI': 50, 'TEC': 80, 'CRY': 20};
  double goodsPrice = 100;
  double re = 1.0; // índice de bienes raíces
  double loanAdj = 0; // ajuste de tasa de préstamos (mensual)
  double depAdj = 0;
  double infl = 1.0;
  double tariff = 0.15;
  int tariffLeft = 0;
  int bearLeft = 0;
  final List<_Eff> _effs = [];
  String? _prevEvent;

  Finanzas(this.ps, {this.length = 24, this.coop = false, int seed = 1}) : rng = Random(seed) {
    final third = max(2, length ~/ 3);
    sched[3 + rng.nextInt(third)] = 'crash';
    var pm = min(length, length ~/ 2 + 1 + rng.nextInt(max(2, length ~/ 4)));
    while (sched.containsKey(pm) && pm > 1) {
      pm--;
    }
    sched[pm] = 'pandemia';
    for (final p in ps) {
      p.history.add(netWorth(p));
    }
    _startTurn();
  }

  Player get me => ps[cur];

  // ------------------------------------------------------------------
  // Valores
  // ------------------------------------------------------------------

  double _z() => (rng.nextDouble() + rng.nextDouble() + rng.nextDouble() - 1.5) / 0.5;

  double sectorMult(String sector) {
    var m = 1.0;
    for (final e in _effs) {
      if (e.sector == sector) m *= e.mult;
    }
    return m;
  }

  int stockValue(Player p) {
    var v = 0.0;
    p.hold.forEach((id, n) => v += n * price[id]!);
    return v.round();
  }

  int kindValue(String kind) => ((kind == 'casa' ? 25000 : propBase) * re).round();
  int propValue() => kindValue('depto');
  int propsValue(Player p) => p.estates.fold<int>(0, (a, e) => a + kindValue(e.kind));
  int rentIncome(Player p) {
    var r = 0;
    for (final e in p.estates) {
      if (!e.live) r += (kindValue(e.kind) * 0.005).round();
    }
    return r;
  }

  /// Gastos fijos del mes, uno por uno (comida, arriendo, servicios, transporte, ropa y seguros).
  List<ExpItem> expenseItems(Player p) {
    int f(int x) => (x * infl).round();
    final car = p.carValue > 0;
    final out = <ExpItem>[
      ExpItem('🍽️', 'Alimentación', f(140)),
      p.estates.any((e) => e.live)
          ? const ExpItem('🏡', 'Vivienda propia (sin arriendo)', 0)
          : ExpItem('🏠', 'Arriendo de tu vivienda', f(170)),
      ExpItem('💡', 'Servicios (luz, agua, internet)', f(50)),
      ExpItem(car ? '🚗' : '🚌', car ? 'Auto (combustible y mantenimiento)' : 'Transporte público', f(car ? 80 : 55)),
      ExpItem('👕', 'Ropa y cuidado personal', f(35)),
    ];
    for (final k in p.ins) {
      out.add(ExpItem('🛡️', insNames[k]!, premiums[k]!));
    }
    return out;
  }

  int expenseTotal(Player p) => expenseItems(p).fold<int>(0, (a, e) => a + e.amount);
  int goodsValue(Player p) => (p.goods * goodsPrice * 0.95).round();
  int bizValue(Player p) {
    var v = 0;
    for (final b in p.biz) {
      v += (b.t.cost * 0.8).round();
    }
    return v;
  }

  int depositsTotal(Player p) => p.deps.fold<int>(0, (a, d) => a + d.amount);
  int transitValue(Player p) => p.transit.fold<int>(0, (a, t) => a + t.cost);
  int debtTotal(Player p) => p.loans.fold<int>(0, (a, l) => a + l.principal);

  int assetsTotal(Player p) =>
      p.cash +
      p.savings +
      depositsTotal(p) +
      stockValue(p) +
      propsValue(p) +
      p.carValue +
      bizValue(p) +
      goodsValue(p) +
      transitValue(p);

  int netWorth(Player p) => assetsTotal(p) - debtTotal(p);

  int projectedNet(Player p) {
    var n = 0;
    for (final b in p.biz) {
      n += _bizNet(p, b, false);
    }
    return n;
  }

  /// Ingreso fijo estimado del mes (sueldo, negocios, rentas, intereses).
  int projectedIncome(Player p) {
    var n = projectedNet(p);
    if (p.employed && p.jail == 0) n += salaryAmt;
    n += rentIncome(p);
    n += (p.savings * (0.003 + depAdj * 0.5)).round();
    return n;
  }

  int projectedExpenses(Player p) {
    var n = expenseTotal(p);
    for (final l in p.loans) {
      n += (l.principal * l.rate).round();
    }
    return n;
  }

  int taxEstimate(Player p) => (max(0, p.taxBase + projectedIncome(p)) * taxRate).round();

  double loanRate(Player p) => max(0.006, 0.012 + (850 - p.credit) / 550 * 0.012 + loanAdj);
  double termRate() => max(0.002, 0.006 + depAdj);
  double savRate() => max(0.001, 0.003 + depAdj * 0.5);

  int creditLimit(Player p) {
    if (p.noLoanMonths > 0) return 0;
    final used = p.loans.where((l) => l.kind != 'hipoteca').fold<int>(0, (a, l) => a + l.principal);
    return max(0, (p.credit - 350) * 25 - used);
  }

  int bizNetEstimate(Player p, Biz b) => _bizNet(p, b, false);

  int _bizNet(Player p, Biz b, bool real) {
    final t = b.t;
    if (b.closed > 0) {
      if (real) b.closed--;
      return -(t.fixed * 0.5).round();
    }
    var rev = (t.base + t.perStaff * b.staff) * sectorMult(t.sector);
    if (real) rev *= max(0.2, 1 + t.vol * _z());
    if (p.employed && b.staff == 0) rev *= 0.7;
    if (p.jail > 0) rev *= 0.5;
    final costs = t.fixed * infl + wageAmt * b.staff * (1 + (infl - 1) * 0.5);
    return (rev - costs).round();
  }

  // ------------------------------------------------------------------
  // Registro de acciones (para jugar en línea: todos repiten lo mismo)
  // ------------------------------------------------------------------

  /// Acciones exitosas del jugador actual, como texto. Los robots no se registran.
  final List<String> journal = [];
  bool _botActing = false;

  void _rec(String r) {
    if (!_botActing) journal.add(r);
  }

  /// Repite una acción registrada (la hace el jugador actual).
  Res apply(String r) {
    final a = r.split('|');
    int n(int i) => int.tryParse(a.length > i ? a[i] : '') ?? 0;
    String t(int i) => a.length > i ? a[i] : '';
    switch (a[0]) {
      case 'gig':
        return takeGig();
      case 'quit':
        return quitJob();
      case 'job':
        return findJob();
      case 'biz':
        return buyBiz(t(1), name: t(2));
      case 'hire':
        return hire(n(1));
      case 'fire':
        return fire(n(1));
      case 'sbiz':
        return sellBiz(n(1));
      case 'dep':
        return deposit(n(1));
      case 'wd':
        return withdraw(n(1));
      case 'term':
        return openTerm(n(1));
      case 'brk':
        return breakTerm(n(1));
      case 'loan':
        return borrow(n(1));
      case 'repay':
        return repay(n(1), n(2));
      case 'bs':
        return buyStock(t(1), n(2));
      case 'ss':
        return sellStock(t(1), n(2));
      case 'prop':
        return buyProp(kind: t(1), live: n(2) == 1);
      case 'sprop':
        return sellProp(n(1));
      case 'live':
        return toggleLive(n(1));
      case 'car':
        return buyCar(finance: n(1) == 1);
      case 'scar':
        return sellCar();
      case 'want':
        return buyWant(t(1));
      case 'ins':
        return toggleIns(t(1));
      case 'bg':
        return buyGoods(n(1));
      case 'ig':
        return importGoods(n(1));
      case 'sg':
        return sellGoods(n(1));
      case 'give':
        return giveTo(n(1), n(2));
      case 'tax':
        return setTax(n(1) == 1);
      default:
        return const Res(false, 'Acción desconocida.');
    }
  }

  // ------------------------------------------------------------------
  // Acciones del jugador
  // ------------------------------------------------------------------

  Res _use() {
    if (over) return const Res(false, 'El juego terminó.');
    if (me.jail > 0) return const Res(false, '⛓️ Estás en la cárcel: no puedes hacer acciones este mes.');
    if (actions <= 0) return const Res(false, 'Ya no tienes acciones este mes. Termina tu turno.');
    return const Res(true, '');
  }

  void _spend() => actions--;

  Res takeGig() {
    final u = _use();
    if (!u.ok) return u;
    if (me.gigDone) return const Res(false, 'Ya hiciste trabajo extra este mes.');
    final pay = 250 + rng.nextInt(201);
    me.cash += pay;
    me.taxBase += pay;
    me.gigDone = true;
    me.gigs++;
    _spend();
    _rec('gig');
    return Res(true, '🛠️ Vendiste servicios por tu cuenta y ganaste $pay.');
  }

  Res quitJob() {
    if (!me.employed) return const Res(false, 'Ya no tienes empleo.');
    me.employed = false;
    _rec('quit');
    return const Res(true, 'Renunciaste al empleo: pierdes el sueldo pero tus negocios rinden más.');
  }

  Res findJob() {
    final u = _use();
    if (!u.ok) return u;
    if (me.employed) return const Res(false, 'Ya tienes empleo.');
    me.employed = true;
    _spend();
    _rec('job');
    return const Res(true, '💼 Conseguiste empleo: recibirás un sueldo cada mes.');
  }

  Res buyBiz(String typeId, {String name = ''}) {
    final u = _use();
    if (!u.ok) return u;
    final t = bizType(typeId);
    var nm = name.trim();
    if (nm.length > 22) nm = nm.substring(0, 22);
    if (nm.isEmpty) nm = t.name;
    if (me.biz.length >= 4) return const Res(false, 'Ya tienes 4 negocios: es el máximo.');
    if (me.cash < t.cost) return Res(false, 'Necesitas ${t.cost} de efectivo (tienes ${me.cash}).');
    me.cash -= t.cost;
    me.biz.add(Biz(typeId, nm));
    _spend();
    _rec('biz|$typeId|${nm.replaceAll('|', ' ')}');
    return Res(true, '${t.emoji} ¡Abriste tu negocio "$nm"!');
  }

  Res hire(int i) {
    final u = _use();
    if (!u.ok) return u;
    final b = me.biz[i];
    if (b.staff >= b.t.cap) return const Res(false, 'Ya no caben más empleados.');
    b.staff++;
    _spend();
    _rec('hire|$i');
    return Res(true, '🧑‍💼 Contrataste a un empleado (cuesta $wageAmt al mes).');
  }

  Res fire(int i) {
    final u = _use();
    if (!u.ok) return u;
    final b = me.biz[i];
    if (b.staff <= 0) return const Res(false, 'No tienes empleados aquí.');
    if (me.cash < wageAmt) return Res(false, 'Para despedir debes pagar una indemnización de $wageAmt.');
    me.cash -= wageAmt;
    b.staff--;
    _spend();
    _rec('fire|$i');
    return Res(true, 'Despediste a un empleado y pagaste su indemnización ($wageAmt).');
  }

  Res sellBiz(int i) {
    final u = _use();
    if (!u.ok) return u;
    final b = me.biz[i];
    final v = (b.t.cost * 0.8).round();
    me.cash += v;
    me.biz.removeAt(i);
    _spend();
    _rec('sbiz|$i');
    return Res(true, 'Vendiste "${b.name}" por $v.');
  }

  // Banco (no gasta acción)
  Res deposit(int n) {
    if (over) return const Res(false, 'El juego terminó.');
    if (n <= 0 || me.cash < n) return const Res(false, 'No tienes tanto efectivo.');
    me.cash -= n;
    me.savings += n;
    _rec('dep|$n');
    return Res(true, '🏦 Depositaste $n en tu cuenta de ahorros.');
  }

  Res withdraw(int n) {
    if (over) return const Res(false, 'El juego terminó.');
    if (n <= 0 || me.savings < n) return const Res(false, 'No tienes tanto en ahorros.');
    me.savings -= n;
    me.cash += n;
    _rec('wd|$n');
    return Res(true, 'Retiraste $n de tus ahorros.');
  }

  Res openTerm(int n) {
    final u = _use();
    if (!u.ok) return u;
    if (n < 100 || me.cash < n) return const Res(false, 'Mínimo 100 y debes tener ese efectivo.');
    me.cash -= n;
    me.deps.add(Deposit(n, 6, termRate()));
    _spend();
    _rec('term|$n');
    return Res(true, '📜 Abriste una póliza a plazo fijo de $n por 6 meses al ${(termRate() * 100).toStringAsFixed(2)}% mensual.');
  }

  Res breakTerm(int i) {
    final d = me.deps[i];
    final fee = (d.amount * 0.02).round();
    me.cash += d.amount - fee;
    me.deps.removeAt(i);
    _rec('brk|$i');
    return Res(true, 'Rompiste la póliza antes de tiempo: perdiste los intereses y pagaste $fee de multa.');
  }

  Res borrow(int n) {
    final u = _use();
    if (!u.ok) return u;
    if (n < 100) return const Res(false, 'Mínimo 100.');
    if (me.noLoanMonths > 0) return const Res(false, '🚫 Por tu quiebra, nadie te presta por ahora.');
    final lim = creditLimit(me);
    if (n > lim) return Res(false, 'Tu límite de crédito es $lim (depende de tu puntaje).');
    final r = loanRate(me);
    me.cash += n;
    me.loans.add(Loan(n, r, 'banco'));
    _spend();
    _rec('loan|$n');
    return Res(true, '💳 Pediste $n al ${(r * 100).toStringAsFixed(2)}% mensual. ¡Tendrás que devolverlo!');
  }

  Res repay(int i, int n) {
    if (over) return const Res(false, 'El juego terminó.');
    final l = me.loans[i];
    final x = min(n, min(l.principal, me.cash));
    if (x <= 0) return const Res(false, 'No tienes efectivo para pagar.');
    me.cash -= x;
    l.principal -= x;
    if (l.principal <= 0) me.loans.removeAt(i);
    _rec('repay|$i|$n');
    return Res(true, 'Pagaste $x de tu deuda.');
  }

  Res buyStock(String id, int qty) {
    final u = _use();
    if (!u.ok) return u;
    if (qty <= 0) return const Res(false, 'Cantidad inválida.');
    final cost = (price[id]! * qty * 1.01).ceil();
    if (cost > me.cash) return Res(false, 'Necesitas $cost (incluye 1% de comisión).');
    me.cash -= cost;
    me.hold[id] = me.hold[id]! + qty;
    _spend();
    _rec('bs|$id|$qty');
    return Res(true, 'Compraste $qty de ${stockDef(id).name} por $cost.');
  }

  Res sellStock(String id, int qty) {
    final u = _use();
    if (!u.ok) return u;
    if (qty <= 0 || qty > me.hold[id]!) return const Res(false, 'No tienes tantas.');
    final got = (price[id]! * qty * 0.99).floor();
    me.cash += got;
    me.hold[id] = me.hold[id]! - qty;
    _spend();
    _rec('ss|$id|$qty');
    return Res(true, 'Vendiste $qty de ${stockDef(id).name} por $got.');
  }

  Res buyProp({String kind = 'depto', bool live = false}) {
    final u = _use();
    if (!u.ok) return u;
    final price0 = kindValue(kind);
    final down = (price0 * 0.2).round();
    if (me.cash < down) return Res(false, 'Necesitas $down de entrada (20%).');
    if (me.noLoanMonths > 0) return const Res(false, '🚫 Por tu quiebra no te dan hipoteca por ahora.');
    me.cash -= down;
    final loan = Loan(price0 - down, max(0.005, 0.007 + loanAdj * 0.5), 'hipoteca');
    me.loans.add(loan);
    if (live) {
      for (final e in me.estates) {
        e.live = false;
      }
    }
    final pr = Prop(kind, live: live, loan: loan);
    me.estates.add(pr);
    _spend();
    _rec('prop|$kind|${live ? 1 : 0}');
    return Res(true,
        '${pr.emoji} Compraste ${kind == 'casa' ? 'una casa' : 'un departamento'} ($price0): pagaste $down y el resto es una hipoteca. '
        '${live ? 'Vives ahí: ya no pagas arriendo.' : 'Lo rentas y cobras una renta cada mes.'}');
  }

  Res sellProp(int i) {
    final u = _use();
    if (!u.ok) return u;
    if (i < 0 || i >= me.estates.length) return const Res(false, 'No tienes esa propiedad.');
    final e = me.estates[i];
    final got = (kindValue(e.kind) * 0.97).round();
    final owe = e.loan == null ? 0 : e.loan!.principal;
    if (got < owe) return const Res(false, 'La propiedad vale menos que la hipoteca: no te conviene vender ahora.');
    me.cash += got - owe;
    if (e.loan != null) me.loans.remove(e.loan);
    me.estates.removeAt(i);
    _spend();
    _rec('sprop|$i');
    return Res(true, 'Vendiste ${e.name.toLowerCase()} por $got (pagaste la hipoteca de $owe).');
  }

  /// Mudarse a una propiedad propia (o volver a rentarla). No gasta acción.
  Res toggleLive(int i) {
    if (i < 0 || i >= me.estates.length) return const Res(false, 'No tienes esa propiedad.');
    final e = me.estates[i];
    if (e.live) {
      e.live = false;
      _rec('live|$i');
      return const Res(true, 'La rentas: cobrarás renta, pero volverás a pagar arriendo.');
    }
    for (final x in me.estates) {
      x.live = false;
    }
    e.live = true;
    _rec('live|$i');
    return const Res(true, 'Te mudaste: ya no pagas arriendo (pero no cobras renta de esa propiedad).');
  }

  Res buyCar({bool finance = false}) {
    final u = _use();
    if (!u.ok) return u;
    if (me.carValue > 0) return const Res(false, 'Ya tienes un auto.');
    if (finance) {
      final down = (carPrice * 0.2).round();
      if (me.noLoanMonths > 0) return const Res(false, '🚫 Por tu quiebra no te financian por ahora.');
      if (me.cash < down) return Res(false, 'Necesitas $down de entrada (20%).');
      me.cash -= down;
      me.loans.add(Loan(carPrice - down, loanRate(me), 'auto'));
    } else {
      if (me.cash < carPrice) return Res(false, 'Necesitas $carPrice de efectivo (tienes ${me.cash}).');
      me.cash -= carPrice;
    }
    me.carValue = carPrice;
    me.joy += 3;
    _spend();
    _rec('car|${finance ? 1 : 0}');
    return const Res(true, '🚗 ¡Compraste un auto! Ojo: pierde valor cada mes y gastas más en combustible y mantenimiento.');
  }

  Res sellCar() {
    final u = _use();
    if (!u.ok) return u;
    if (me.carValue <= 0) return const Res(false, 'No tienes auto.');
    final got = (me.carValue * 0.9).round();
    final li = me.loans.indexWhere((l) => l.kind == 'auto');
    final owe = li >= 0 ? me.loans[li].principal : 0;
    if (got < owe) return const Res(false, 'Tu auto vale menos de lo que debes: no te conviene venderlo ahora.');
    me.cash += got - owe;
    if (li >= 0) me.loans.removeAt(li);
    me.carValue = 0;
    _spend();
    _rec('scar');
    return Res(true, 'Vendiste tu auto por $got (pagaste $owe de deuda).');
  }

  Res buyWant(String id) {
    final u = _use();
    if (!u.ok) return u;
    final w = wantDef(id);
    if (me.cash < w.cost) return Res(false, 'Necesitas ${w.cost} de efectivo.');
    me.cash -= w.cost;
    me.joy += w.joy;
    _spend();
    _rec('want|$id');
    return Res(true, '${w.emoji} ${w.name}: ¡te lo mereces! Costó ${w.cost} y no vuelve en dinero.');
  }

  Res toggleIns(String k) {
    if (over) return const Res(false, 'El juego terminó.');
    if (me.ins.contains(k)) {
      me.ins.remove(k);
      _rec('ins|$k');
      return Res(true, 'Cancelaste: ${insNames[k]}.');
    }
    me.ins.add(k);
    _rec('ins|$k');
    return Res(true, 'Contrataste: ${insNames[k]} (${premiums[k]} al mes).');
  }

  int get goodsRoom => goodsCap - me.goods - me.transit.fold<int>(0, (a, t) => a + t.units);
  int localPrice() => (goodsPrice * 1.10).ceil();
  int importPrice() => (goodsPrice * 0.72 * (1 + tariff)).ceil();
  int sellPrice() => (goodsPrice * 0.98).floor();

  Res buyGoods(int qty) {
    final u = _use();
    if (!u.ok) return u;
    if (qty <= 0 || qty > goodsRoom) return Res(false, 'Tu bodega solo tiene espacio para $goodsRoom.');
    final cost = localPrice() * qty;
    if (cost > me.cash) return Res(false, 'Necesitas $cost.');
    me.cash -= cost;
    me.goods += qty;
    me.goodsCost += cost;
    _spend();
    _rec('bg|$qty');
    return Res(true, '📦 Compraste $qty unidades a un mayorista local por $cost.');
  }

  Res importGoods(int qty) {
    final u = _use();
    if (!u.ok) return u;
    if (qty <= 0 || qty > goodsRoom) return Res(false, 'Tu bodega solo tiene espacio para $goodsRoom.');
    final cost = importPrice() * qty;
    if (cost > me.cash) return Res(false, 'Necesitas $cost (incluye aranceles).');
    me.cash -= cost;
    me.transit.add(Transit(qty, 2, cost));
    _spend();
    _rec('ig|$qty');
    return Res(true, '🚢 Importaste $qty unidades por $cost (con aranceles). Llegan en 2 meses.');
  }

  Res sellGoods(int qty) {
    final u = _use();
    if (!u.ok) return u;
    if (qty <= 0 || qty > me.goods) return const Res(false, 'No tienes tanta mercadería.');
    final got = sellPrice() * qty;
    final basis = (me.goodsCost * qty / me.goods).round();
    me.cash += got;
    me.goodsCost -= basis;
    me.goods -= qty;
    me.tradeProfit += got - basis;
    me.taxBase += max(0, got - basis);
    _spend();
    final d = got - basis;
    _rec('sg|$qty');
    return Res(true, 'Vendiste $qty unidades por $got (${d >= 0 ? 'ganancia' : 'pérdida'} de ${d.abs()}).');
  }

  Res giveTo(int j, int n) {
    if (!coop) return const Res(false, 'Solo en el modo cooperativo.');
    if (j == cur || j < 0 || j >= ps.length) return const Res(false, 'Jugador inválido.');
    if (n <= 0 || me.cash < n) return const Res(false, 'No tienes tanto efectivo.');
    me.cash -= n;
    ps[j].cash += n;
    _rec('give|$j|$n');
    return Res(true, '🤝 Le diste $n a ${ps[j].name}.');
  }

  bool get taxMonth => month % 3 == 0;

  Res setTax(bool honest) {
    me.taxChoice = honest ? 1 : 2;
    _rec('tax|${honest ? 1 : 0}');
    return Res(true, honest ? 'Declararás todo lo que ganaste.' : '⚠️ Declararás solo la mitad. Si te auditan, será peor.');
  }

  // ------------------------------------------------------------------
  // Turnos
  // ------------------------------------------------------------------

  void _startTurn() {
    actions = me.jail > 0 ? 0 : actionsPerMonth;
  }

  /// Termina el turno del jugador actual. Devuelve true si se resolvió el mes.
  bool endTurn() {
    if (over) return false;
    if (me.taxChoice == 0 && taxMonth) me.taxChoice = 1;
    cur++;
    if (cur >= ps.length) {
      cur = 0;
      _resolveMonth();
      return true;
    }
    _startTurn();
    return false;
  }

  /// Juega automáticamente los turnos de los robots hasta que le toque a un humano
  /// (o el juego termine). Devuelve true si se resolvió algún mes.
  bool runBots() {
    var resolved = false;
    var guard = 0;
    while (!over && me.bot && guard++ < 200) {
      _botTurn(me);
      if (endTurn()) resolved = true;
    }
    return resolved;
  }

  // ------------------------------------------------------------------
  // Fin de mes
  // ------------------------------------------------------------------

  String _pickEvent() {
    final s = sched[month];
    if (s != null) return s;
    if (rng.nextDouble() < 0.25) return 'calma';
    const pool = [
      'bull', 'cripto_boom', 'cripto_bust', 'mala_temporada', 'temporada_alta', 'inflacion',
      'tasas_suben', 'tasas_bajan', 'aranceles', 'huelga', 'feria', 'incendio', 'robo', 'medico',
      'demanda', 'ciber', 'subsidio', 'temporada_alta', 'mala_temporada'
    ];
    var e = pool[rng.nextInt(pool.length)];
    var t = 0;
    while (e == _prevEvent && t++ < 10) {
      e = pool[rng.nextInt(pool.length)];
    }
    return e;
  }

  void _marketEvent(String id) {
    void mul(String k, double f) => price[k] = max(1.0, price[k]! * f);
    switch (id) {
      case 'bull':
        mul('IDX', 1.12);
        mul('TEC', 1.18);
        mul('ALI', 1.05);
        break;
      case 'crash':
        mul('IDX', 0.72);
        mul('TEC', 0.60);
        mul('ALI', 0.88);
        mul('CRY', 0.65);
        bearLeft = 3;
        re *= 0.97;
        break;
      case 'cripto_boom':
        mul('CRY', 1.6);
        break;
      case 'cripto_bust':
        mul('CRY', 0.45);
        break;
      case 'pandemia':
        _effs.addAll([
          _Eff('local', 0.4, 4),
          _Eff('service', 0.8, 4),
          _Eff('industry', 0.75, 4),
          _Eff('online', 1.3, 4),
          _Eff('tech', 1.1, 4),
        ]);
        goodsPrice *= 1.1;
        break;
      case 'mala_temporada':
        _effs.addAll([_Eff('local', 0.75, 2), _Eff('service', 0.85, 2), _Eff('online', 0.9, 2)]);
        break;
      case 'temporada_alta':
        _effs.addAll([_Eff('local', 1.3, 2), _Eff('online', 1.35, 2), _Eff('service', 1.1, 2)]);
        break;
      case 'inflacion':
        infl = min(1.5, infl * 1.12);
        goodsPrice *= 1.1;
        break;
      case 'tasas_suben':
        loanAdj = min(0.012, loanAdj + 0.006);
        depAdj = min(0.004, depAdj + 0.0015);
        re *= 0.97;
        break;
      case 'tasas_bajan':
        loanAdj = max(-0.005, loanAdj - 0.004);
        depAdj = max(-0.002, depAdj - 0.001);
        re *= 1.04;
        break;
      case 'aranceles':
        tariff = 0.30;
        tariffLeft = 4;
        _effs.add(_Eff('industry', 0.9, 4));
        break;
      case 'feria':
        goodsPrice *= 1.15;
        break;
      default:
        break;
    }
  }

  void _playerEvent(Player p, String id) {
    void say(String s) {
      p.report.add(s);
    }

    switch (id) {
      case 'huelga':
        for (final t in p.transit) {
          t.left++;
        }
        if (p.transit.isNotEmpty) say('🚧 Tus importaciones llegarán un mes más tarde.');
        break;
      case 'incendio':
        if (p.biz.isNotEmpty && rng.nextDouble() < 0.25) {
          final b = p.biz[rng.nextInt(p.biz.length)];
          if (p.ins.contains('negocio')) {
            p.cash -= 300;
            say('🔥 Un incendio dañó "${b.name}". Tu seguro pagó casi todo: solo pagaste 300.');
          } else {
            p.cash -= 2500;
            b.closed = 1;
            say('🔥 Un incendio dañó "${b.name}": perdiste 2.500 y cierra un mes. ¡No tenías seguro!');
          }
        }
        break;
      case 'robo':
        if (rng.nextDouble() < 0.3 && p.cash > 0) {
          final lost = min(p.cash, 700);
          if (p.ins.contains('negocio')) {
            say('🦹 Te robaron $lost pero tu seguro te lo devolvió.');
          } else {
            p.cash -= lost;
            say('🦹 Te robaron $lost del efectivo. El dinero en el banco estaba a salvo.');
          }
        }
        break;
      case 'medico':
        if (rng.nextDouble() < 0.35) {
          if (p.ins.contains('salud')) {
            p.cash -= 100;
            say('🩺 Gasto médico: tu seguro cubrió casi todo. Pagaste 100.');
          } else {
            p.cash -= 900;
            say('🩺 Gasto médico inesperado: pagaste 900 de tu bolsillo.');
          }
        }
        break;
      case 'pandemia':
        if (p.ins.contains('salud')) {
          p.cash -= 80;
          say('🦠 La pandemia te costó 80 en atención médica (el seguro cubrió el resto).');
        } else {
          p.cash -= 600;
          say('🦠 La pandemia te costó 600 en atención médica. No tenías seguro de salud.');
        }
        break;
      case 'demanda':
        if (p.biz.any((b) => b.staff > 0) && rng.nextDouble() < 0.4) {
          if (p.ins.contains('legal')) {
            p.cash -= 300;
            say('⚖️ Te demandaron, pero tu seguro legal te ayudó: pagaste 300.');
          } else {
            p.cash -= 1500;
            p.fines += 1500;
            say('⚖️ Te demandaron y perdiste el juicio: pagaste 1.500.');
          }
        }
        break;
      case 'ciber':
        if (p.biz.any((b) => b.t.sector == 'online' || b.t.sector == 'tech')) {
          if (p.ins.contains('negocio')) {
            p.cash -= 350;
            say('💻 Ciberataque: tu seguro cubrió gran parte. Pagaste 350.');
          } else {
            p.cash -= 1200;
            say('💻 Ciberataque: perdiste 1.200 y datos de clientes.');
          }
        }
        break;
      case 'subsidio':
        if (p.biz.isNotEmpty) {
          p.cash += 400;
          say('🎁 Recibiste 400 de ayuda para emprendedores.');
        }
        break;
      default:
        break;
    }
  }

  void _resolveMonth() {
    final id = _pickEvent();
    _prevEvent = id;
    final ev = gEvent(id);
    lastEvent = ev;
    _marketEvent(id);
    _updateMarket();
    for (final p in ps) {
      p.report.clear();
      p.lessons.add(id);
      _settle(p, id);
      p.gigDone = false;
      p.history.add(netWorth(p));
      p.bestNet = max(p.bestNet, netWorth(p));
      if (p.noLoanMonths > 0) p.noLoanMonths--;
    }
    // Duración de efectos
    for (final e in _effs) {
      e.left--;
    }
    _effs.removeWhere((e) => e.left <= 0);
    if (tariffLeft > 0) {
      tariffLeft--;
      if (tariffLeft == 0) tariff = 0.15;
    }
    if (bearLeft > 0) bearLeft--;
    loanAdj *= 0.9;
    depAdj *= 0.9;
    month++;
    if (month > length) {
      over = true;
    } else {
      _startTurn();
    }
  }

  void _updateMarket() {
    for (final d in stockDefs) {
      var drift = d.drift;
      if (bearLeft > 0 && d.id != 'ALI') drift -= 0.02;
      var f = 1 + drift + d.vol * _z();
      if (d.id == 'CRY') f = max(0.5, f);
      price[d.id] = max(1.0, price[d.id]! * max(0.3, f));
    }
    goodsPrice += (100 - goodsPrice) * 0.1;
    goodsPrice *= 1 + 0.09 * _z();
    goodsPrice = goodsPrice.clamp(55.0, 170.0);
    re *= 1 + 0.003 + 0.01 * _z();
    re = re.clamp(0.6, 1.8);
  }

  void _settle(Player p, String evId) {
    var income = 0;
    // Cárcel
    final inJail = p.jail > 0;
    if (inJail) {
      p.report.add('⛓️ Mes en la cárcel.');
    }
    // Sueldo
    if (p.employed && !inJail) {
      p.cash += salaryAmt;
      p.taxBase += salaryAmt;
      income += salaryAmt;
    }
    // Negocios
    for (final b in p.biz) {
      final net = _bizNet(p, b, true);
      p.cash += net;
      if (net > 0) p.taxBase += net;
      income += net;
    }
    // Rentas
    final rent = rentIncome(p);
    p.cash += rent;
    p.taxBase += rent;
    income += rent;
    // Intereses de ahorro
    final si = (p.savings * savRate()).round();
    p.savings += si;
    p.taxBase += si;
    // Pólizas a plazo
    for (final d in List<Deposit>.from(p.deps)) {
      d.left--;
      if (d.left <= 0) {
        final gain = (d.amount * d.rate * 6).round();
        p.cash += d.amount + gain;
        p.taxBase += gain;
        p.deps.remove(d);
        p.report.add('📜 Tu póliza venció: recibiste ${d.amount + gain} (ganaste $gain).');
      }
    }
    // Gastos de vida y seguros
    var expense = expenseTotal(p);
    p.cash -= expense;
    // El auto pierde valor cada mes
    if (p.carValue > 0) p.carValue = (p.carValue * 0.98).round();
    // Intereses de préstamos
    var missed = false;
    for (final l in p.loans) {
      final it = (l.principal * l.rate).round();
      if (p.cash >= it) {
        p.cash -= it;
      } else {
        l.principal += it;
        missed = true;
      }
      expense += it;
    }
    if (missed) {
      p.credit = max(300, p.credit - 30);
      p.report.add('⚠️ No alcanzó el efectivo para los intereses: se sumaron a tu deuda y bajó tu puntaje de crédito.');
    } else {
      p.credit = min(850, p.credit + 4);
    }
    // Mercadería en camino
    for (final t in List<Transit>.from(p.transit)) {
      t.left--;
      if (t.left <= 0) {
        p.goods += t.units;
        p.goodsCost += t.cost;
        p.transit.remove(t);
        p.report.add('🚢 Llegaron ${t.units} unidades importadas a tu bodega.');
      }
    }
    // Evento
    _playerEvent(p, evId);
    // Impuestos
    if (month % 3 == 0) {
      _settleTax(p);
    }
    // Cobertura de efectivo y quiebra
    _cover(p);
    if (inJail) p.jail--;
    p.report.insert(0, '💵 Ingresos del mes: $income · Gastos: $expense');
  }

  void _settleTax(Player p) {
    final due = (p.taxBase * taxRate).round();
    p.taxBase = 0;
    if (due <= 0) {
      p.taxChoice = 0;
      return;
    }
    if (p.taxChoice == 2) {
      final paid = (due / 2).round();
      final hidden = due - paid;
      p.cash -= paid;
      p.taxPaid += paid;
      p.evadedEver += hidden;
      p.report.add('🧾 Impuestos del trimestre: declaraste solo la mitad (pagaste $paid de $due).');
      if (rng.nextDouble() < 0.35) {
        final fine = hidden * 3;
        p.cash -= hidden + fine;
        p.fines += fine;
        p.credit = max(300, p.credit - 60);
        p.report.add('🕵️ ¡AUDITORÍA! Descubrieron que evadiste $hidden: pagas lo debido más una multa de $fine.');
        if (hidden >= 300 && rng.nextDouble() < 0.6) {
          p.jail = 2;
          p.jailEver++;
          p.employed = false;
          p.report.add('🚔 Te llevan a juicio por evasión de impuestos: 2 meses de cárcel y pierdes tu empleo.');
        }
      }
    } else {
      p.cash -= due;
      p.taxPaid += due;
      p.report.add('🧾 Pagaste $due de impuestos del trimestre. ¡Gracias por contribuir!');
    }
    p.taxChoice = 0;
  }

  /// Si el efectivo es negativo, vende cosas; si no alcanza, declara quiebra.
  void _cover(Player p) {
    if (p.cash >= 0 && netWorth(p) >= -2500) return;
    void take(int avail, void Function(int) use, String label) {
      if (p.cash >= 0 || avail <= 0) return;
      use(avail);
      p.report.add('📉 Para cubrir tus deudas tuviste que usar: $label.');
    }

    // ahorros
    if (p.cash < 0 && p.savings > 0) {
      final x = min(p.savings, -p.cash);
      p.savings -= x;
      p.cash += x;
      p.report.add('📉 Usaste $x de tus ahorros para cubrir un faltante.');
    }
    // pólizas
    while (p.cash < 0 && p.deps.isNotEmpty) {
      final d = p.deps.removeAt(0);
      p.cash += d.amount - (d.amount * 0.02).round();
      p.report.add('📉 Rompiste una póliza antes de tiempo para pagar deudas.');
    }
    // acciones
    for (final id in ['CRY', 'TEC', 'IDX', 'ALI']) {
      take(p.hold[id]!, (n) {
        p.cash += (price[id]! * n * 0.99).floor();
        p.hold[id] = 0;
      }, 'venta de ${stockDef(id).name}');
    }
    // mercadería
    take(p.goods, (n) {
      p.cash += (goodsPrice * n * 0.8).floor();
      p.goods = 0;
      p.goodsCost = 0;
    }, 'venta de mercadería');
    // auto
    if (p.cash < 0 && p.carValue > 0) {
      final li = p.loans.indexWhere((l) => l.kind == 'auto');
      final owe = li >= 0 ? p.loans[li].principal : 0;
      p.cash += (p.carValue * 0.85).round() - owe;
      if (li >= 0) p.loans.removeAt(li);
      p.carValue = 0;
      p.report.add('📉 Vendiste tu auto con apuro para pagar deudas.');
    }
    // propiedades
    while (p.cash < 0 && p.estates.isNotEmpty) {
      final e = p.estates.removeLast();
      final owe = e.loan == null ? 0 : e.loan!.principal;
      p.cash += (kindValue(e.kind) * 0.93).round() - owe;
      if (e.loan != null) p.loans.remove(e.loan);
      p.report.add('📉 Vendiste ${e.name.toLowerCase()} con apuro para pagar deudas.');
    }
    // negocios
    while (p.cash < 0 && p.biz.isNotEmpty) {
      final b = p.biz.removeLast();
      p.cash += (b.t.cost * 0.6).round();
      p.report.add('📉 Vendiste "${b.name}" con apuro (a precio de remate).');
    }
    if (p.cash >= 0 && netWorth(p) >= -2500) return;
    // Quiebra: se pierde todo y se perdonan las deudas
    p.bankrupt++;
    p.biz.clear();
    p.estates.clear();
    p.carValue = 0;
    p.hold.updateAll((k, v) => 0);
    p.goods = 0;
    p.goodsCost = 0;
    p.deps.clear();
    p.report.add('🏚️ ¡QUIEBRA! No pudiste pagar tus deudas. Pierdes tus bienes, tu puntaje cae y por 6 meses nadie te presta. '
        'El gobierno te da un apoyo de 300 para empezar de nuevo.');
    p.cash = 300;
    p.savings = 0;
    p.loans.clear();
    p.transit.clear();
    p.credit = 300;
    p.noLoanMonths = 6;
    p.employed = true;
    p.taxBase = 0;
  }

  // ------------------------------------------------------------------
  // Robots
  // ------------------------------------------------------------------

  void _botTurn(Player p) {
    _botActing = true;
    try {
      _botTurnInner(p);
    } finally {
      _botActing = false;
    }
  }

  void _botTurnInner(Player p) {
    if (p.jail > 0) return;
    final reserve = p.style == 'ahorrador' ? 1200 : (p.style == 'arriesgado' ? 400 : 700);
    void ok(Res r) {}
    // Seguros
    if (!p.ins.contains('salud') && p.cash > 600 && month > 1) ok(toggleIns('salud'));
    if (p.biz.isNotEmpty && !p.ins.contains('negocio') && p.cash > 800) ok(toggleIns('negocio'));
    // Pagar deudas caras
    for (var i = p.loans.length - 1; i >= 0; i--) {
      if (i < p.loans.length && p.loans[i].kind != 'hipoteca' && p.cash > reserve + 300) {
        ok(repay(i, p.cash - reserve));
      }
    }
    // Impuestos
    if (taxMonth) {
      final evade = p.style == 'arriesgado' && rng.nextDouble() < 0.3;
      ok(setTax(!evade));
    }
    // Negocio
    if (actions > 0 && p.biz.isEmpty) {
      final want = p.style == 'arriesgado' ? 'online' : (p.style == 'ahorrador' ? 'servicios' : 'tienda');
      var t = bizType(want);
      if (p.cash >= t.cost + 200) {
        ok(buyBiz(want));
      } else if (p.cash >= bizType('servicios').cost + 200) {
        ok(buyBiz('servicios'));
      }
    } else if (actions > 0 && p.biz.length < 2 && p.cash >= 5500 && p.style != 'ahorrador') {
      ok(buyBiz('tienda'));
    }
    // Contratar
    if (actions > 0 && p.cash > reserve + 400) {
      for (var i = 0; i < p.biz.length; i++) {
        if (p.biz[i].staff < p.biz[i].t.cap) {
          ok(hire(i));
          break;
        }
      }
    }
    // Invertir lo que sobra
    if (actions > 0 && p.cash > reserve + 500) {
      final spare = p.cash - reserve;
      if (p.style == 'arriesgado') {
        final id = rng.nextBool() ? 'TEC' : 'CRY';
        final q = (spare * 0.5 / price[id]!).floor();
        if (q > 0) ok(buyStock(id, q));
      } else if (p.style == 'ahorrador') {
        ok(openTerm(min(spare, 1500)));
      } else {
        final q = (spare * 0.6 / price['IDX']!).floor();
        if (q > 0) ok(buyStock('IDX', q));
      }
    }
    // Trabajo extra
    if (actions > 0 && !p.gigDone) ok(takeGig());
    // Ahorro de lo que sobra
    if (p.cash > reserve + 800) ok(deposit(p.cash - reserve - 400));
    // Retiro para estar líquido
    if (p.cash < 200 && p.savings > 0) ok(withdraw(min(p.savings, 400)));
  }

  // ------------------------------------------------------------------
  // Final
  // ------------------------------------------------------------------

  int teamNet() => ps.fold<int>(0, (a, p) => a + netWorth(p));
  int get teamGoal => 14000 * ps.length;

  bool get teamWon => teamNet() >= teamGoal && ps.every((p) => netWorth(p) > 0);

  int get winner {
    var best = 0;
    for (var i = 1; i < ps.length; i++) {
      if (netWorth(ps[i]) > netWorth(ps[best])) best = i;
    }
    return best;
  }

  /// Premios: todos se llevan al menos uno.
  List<Award> awards() {
    final out = <Award>[];
    final given = <int>{};
    int argmax(int Function(Player) f, {bool Function(Player)? ok}) {
      var best = -1;
      var bv = -1 << 30;
      for (var i = 0; i < ps.length; i++) {
        if (ok != null && !ok(ps[i])) continue;
        final v = f(ps[i]);
        if (v > bv) {
          bv = v;
          best = i;
        }
      }
      return best;
    }

    void give(String e, String t, String w, int i) {
      if (i < 0) return;
      out.add(Award(e, t, w, i));
      given.add(i);
    }

    give('🏆', 'Mayor patrimonio', 'Terminó con más riqueza.', winner);
    give('🐜', 'Ahorrador', 'Más dinero guardado en el banco.',
        argmax((p) => p.savings + depositsTotal(p), ok: (p) => p.savings + depositsTotal(p) > 0));
    give('🚀', 'Emprendedor', 'Los negocios más valiosos.', argmax((p) => bizValue(p), ok: (p) => p.biz.isNotEmpty));
    give('📈', 'Inversionista', 'Más dinero en bolsa y propiedades.',
        argmax((p) => stockValue(p) + propsValue(p), ok: (p) => stockValue(p) + p.props > 0));
    give('🚢', 'Comerciante', 'Mayor ganancia comprando y vendiendo.',
        argmax((p) => p.tradeProfit, ok: (p) => p.tradeProfit > 0));
    give('😊', 'Vida plena', 'Disfrutó de la vida sin quebrar.',
        argmax((p) => p.joy, ok: (p) => p.joy > 0 && netWorth(p) > 0));
    give('🛡️', 'Prevenido', 'Se protegió con seguros.', argmax((p) => p.ins.length, ok: (p) => p.ins.length >= 2));
    give('😇', 'Contribuyente honesto', 'Nunca evadió impuestos y pagó lo justo.',
        argmax((p) => p.taxPaid, ok: (p) => p.evadedEver == 0 && p.taxPaid > 0 && p.jailEver == 0));
    give('💪', 'Resiliente', 'Más patrimonio ganado desde el inicio.',
        argmax((p) => netWorth(p) - p.history.first, ok: (p) => p.bankrupt > 0));
    for (var i = 0; i < ps.length; i++) {
      if (!given.contains(i)) {
        out.add(Award('🌱', 'Aprendiz estrella', 'Aprendió ${ps[i].lessons.length} lecciones financieras.', i));
      }
    }
    return out;
  }
}

class _Eff {
  final String sector;
  final double mult;
  int left;
  _Eff(this.sector, this.mult, this.left);
}

// Motor de "Vida": simulador de libertad financiera (Ecuador, USD).
// Determinista (Random(seed)) y con diario de acciones para guardar/reanudar.
import 'dart:math';

const int vStartAge = 20;
const int vEndAge = 60;
const int vSbu = 470; // Sueldo Básico Unificado
const double vIess = 0.0945;
const double vSaveRate = 0.05; // ahorro / DPF al año
const double vSwr = 0.04; // retiro sostenible de inversiones al año
const double vInfl = 0.03;
const double vCardRate = 0.28;
const double vConsRate = 0.16;

/// Sueldo bruto mensual por estudios (0 bachiller, 1 técnico, 2 universidad) y nivel (0-4).
const List<List<int>> vSalary = [
  [470, 540, 640, 780, 950],
  [650, 780, 950, 1200, 1500],
  [900, 1150, 1450, 1900, 2600],
];
const List<List<String>> vJobs = [
  ['Auxiliar', 'Vendedor', 'Supervisor de piso', 'Jefe de local', 'Gerente de tienda'],
  ['Técnico junior', 'Técnico', 'Técnico senior', 'Coordinador técnico', 'Jefe técnico'],
  ['Profesional junior', 'Profesional', 'Analista senior', 'Jefe de área', 'Gerente'],
];
const List<String> vEduNames = ['Bachiller', 'Técnico', 'Universitario'];
const List<String> vHousingNames = ['Con tus padres', 'Cuarto alquilado', 'Departamento alquilado', 'Casa alquilada'];
const List<String> vLifeNames = ['Austero', 'Normal', 'Cómodo', 'Lujoso'];

/// Propiedades para arrendar: valor, arriendo mensual y nombre.
const Map<String, List<double>> vRentalDef = {
  'cuarto': [15000, 100],
  'depto': [45000, 290],
  'local': [80000, 560],
};
const Map<String, String> vRentalName = {
  'cuarto': 'Cuartos de renta',
  'depto': 'Departamento de renta',
  'local': 'Local comercial',
};

const List<String> vEventIds = [
  'illness', 'layoff', 'carfix', 'phone', 'bonus', 'offer', 'friend', 'crypto', 'scam', 'family',
  'tv', 'inherit', 'rent_hike', 'repair', 'tenant', 'baby', 'breakup', 'burnout', 'course',
  'robbery', 'wedding', 'sale',
];

String vMoney(num n) {
  final v = n.round();
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}\$$b';
}

class VLoan {
  String kind; // tarjeta | consumo | auto | hipoteca
  String ref;
  double principal;
  final double rate; // anual
  int months;
  VLoan(this.kind, this.principal, this.rate, this.months, {this.ref = ''});

  double get pay {
    if (principal <= 0 || months <= 0) return 0;
    final r = rate / 12;
    if (r == 0) return principal / months;
    return principal * r / (1 - pow(1 + r, -months));
  }
}

class VRental {
  final String id;
  double value;
  double rent;
  VRental(this.id, this.value, this.rent);
}

class VOpt {
  final String id, label;
  const VOpt(this.id, this.label);
}

class VEvent {
  final String id, title, text, lesson;
  final List<VOpt> opts;
  const VEvent(this.id, this.title, this.text, this.opts, this.lesson);
}

class VAction {
  final String id, group, label, desc, why;
  final bool ok;
  final int cost;
  const VAction(this.id, this.group, this.label, this.desc, {this.ok = true, this.why = '', this.cost = 0});
}

class VSetup {
  final String name, token, style;
  final bool bot;
  final int age; // edad de partida (20 a 50)
  final int edu; // estudios al empezar (0 bachiller, 1 técnico, 2 universitario)
  const VSetup(this.name, this.token, {this.bot = false, this.style = 'equilibrado', this.age = 20, this.edu = 0});
  Map<String, dynamic> toJson() => {'n': name, 't': token, 'b': bot, 's': style, 'a': age, 'e': edu};
  static VSetup fromJson(Map<String, dynamic> j) => VSetup(j['n'] as String, j['t'] as String,
      bot: j['b'] as bool, style: j['s'] as String, age: (j['a'] as int?) ?? 20, edu: (j['e'] as int?) ?? 0);
}

class VPlayer {
  final String name, token, style;
  final bool bot;
  VPlayer(this.name, this.token, this.bot, this.style);

  int age = vStartAge;
  int startAge = vStartAge;
  double cash = 0, savings = 0, invest = 0;
  int edu = 0, level = 0;
  String studying = '';
  int studyLeft = 0;
  double salaryMult = 1.0;
  int unemp = 0; // meses sin sueldo el próximo año
  bool trained = false, trainedNext = false, overtime = false;
  String housing = 'padres';
  double rentMult = 1.0;
  bool ownsHome = false;
  double homeValue = 0;
  int car = 0; // 0 nada, 1 usado, 2 nuevo
  double carValue = 0;
  bool partner = false, married = false, partnerWorks = false;
  int bond = 0;
  final List<int> kids = [];
  int life = 1;
  bool insHealth = false;
  double health = 90, happy = 60;
  double bizCap = 0;
  bool bizMgr = false;
  double bizYield = 0.02;
  final List<VRental> rentals = [];
  final List<VLoan> loans = [];
  final Set<String> used = {};
  final List<double> history = [];
  final List<String> story = [];
  List<String> report = [];
  VEvent? pending;
  int? freedomAge;
  bool done = false;
  int cardCount = 0;
  int kidsBorn = 0;
  int bankrupt = 0;
}

class VGame {
  final int seed;
  final List<VSetup> setups;
  late final Random rng;
  final List<VPlayer> ps = [];
  late final List<double> market;
  int cur = 0;
  int year = 0;
  String phase = 'plan'; // plan | report
  bool over = false;
  final List<String> journal = [];
  String? forceEvent; // solo pruebas

  VGame(this.seed, this.setups, {bool replay = false}) {
    _replaying = replay;
    rng = Random(seed);
    final mr = Random(seed + 7919);
    market = [for (var i = 0; i < 50; i++) (0.075 + 0.16 * _gauss(mr)).clamp(-0.38, 0.45).toDouble()];
    for (final s in setups) {
      final p = VPlayer(s.name, s.token, s.bot, s.style);
      ps.add(p);
      _profile(p, s);
      p.history.add(netWorth(p));
    }
    runBots();
  }

  /// Situación de partida típica para la edad y estudios elegidos.
  void _profile(VPlayer p, VSetup s) {
    final a = s.age.clamp(vStartAge, 50);
    p.age = a;
    p.startAge = a;
    var ed = s.edu.clamp(0, 2);
    if (a < 22) {
      ed = 0;
    } else if (a < 24 && ed > 1) {
      ed = 1;
    }
    p.edu = ed;
    final w = max(0, a - (ed == 0 ? 20 : (ed == 1 ? 22 : 24)));
    if (a <= vStartAge && ed == 0) {
      p.story.add('Tienes 20 años, un empleo de Auxiliar con el sueldo básico (${vMoney(vSbu)}), vives con tus padres y empiezas sin ahorros.');
      return;
    }
    p.level = min(4, w ~/ 5);
    p.savings = w * (150 + rng.nextDouble() * 300);
    p.cash = rng.nextDouble() * 300;
    if (a >= 28 && rng.nextDouble() < 0.3) p.invest = w * (80 + rng.nextDouble() * 120);
    if (rng.nextDouble() < 0.35) p.loans.add(VLoan('tarjeta', 300 + w * 80.0, vCardRate, 24));
    if (a < 24) {
      p.housing = 'padres';
    } else if (a < 30) {
      p.housing = rng.nextDouble() < 0.5 ? 'padres' : 'cuarto';
    } else {
      p.housing = ed >= 1 ? 'depto' : 'cuarto';
    }
    final pr = a < 24 ? 0.2 : (a < 30 ? 0.5 : 0.7);
    if (rng.nextDouble() < pr) {
      p.partner = true;
      p.bond = 55 + rng.nextInt(30);
      p.partnerWorks = rng.nextDouble() < 0.6;
      if (a >= 27 && rng.nextDouble() < 0.6) p.married = true;
    }
    if (p.married && a >= 27) {
      final n = rng.nextInt(3);
      for (var i = 0; i < n; i++) {
        p.kids.add(rng.nextInt(max(1, min(18, a - 22))));
      }
      p.kidsBorn = n;
    }
    if ((p.partner || p.kids.isNotEmpty) && p.housing == 'padres') p.housing = 'cuarto';
    if (a >= 26 && ed >= 1 && rng.nextDouble() < 0.3) {
      p.car = 1;
      p.carValue = 4500;
    }
    p.health = max(40.0, 90 - (a - 20) * 0.6);
    final fam = [
      if (p.partner) (p.married ? 'casado/a' : 'con pareja') else 'sin pareja',
      if (p.kids.isNotEmpty) '${p.kids.length} hijo${p.kids.length == 1 ? '' : 's'}',
    ].join(', ');
    p.story.add('Tienes $a años, eres ${vEduNames[ed].toLowerCase()} y trabajas como ${vJobs[ed][p.level]} '
        '(${vMoney(vSalary[ed][p.level])} brutos al mes). Vives ${vHousingNames[['padres', 'cuarto', 'depto', 'casa'].indexOf(p.housing)].toLowerCase()}, $fam. '
        'Tienes ahorros por ${vMoney(p.savings + p.cash)}${p.loans.isNotEmpty ? ' y una deuda de tarjeta de ${vMoney(p.loans.first.principal)}' : ''}.');
  }

  static double _gauss(Random r) => sqrt(-2 * log(1 - r.nextDouble())) * cos(2 * pi * r.nextDouble());

  VPlayer get me => ps[cur];

  // ------------------------------------------------------------------
  // Cálculos
  // ------------------------------------------------------------------
  double pf(VPlayer p) => pow(1 + vInfl, p.age - p.startAge).toDouble();

  /// Los sueldos suben un poco menos que los precios (2,5% vs 3% al año).
  double sf(VPlayer p) => pow(1.025, p.age - p.startAge).toDouble();

  double liquid(VPlayer p) => p.cash + p.savings + p.invest;

  double housingCost(VPlayer p) {
    if (p.ownsHome) return p.homeValue * 0.006 / 12;
    const base = {'padres': 60.0, 'cuarto': 130.0, 'depto': 280.0, 'casa': 450.0};
    return (base[p.housing] ?? 60.0) * pf(p) * p.rentMult;
  }

  int kidsAtHome(VPlayer p) => p.kids.where((a) => a < 18).length;

  /// Gastos fijos del mes (sin pagos de deudas).
  double expenseMonth(VPlayer p) {
    final f = pf(p);
    const food = [130.0, 180.0, 260.0, 400.0];
    const fun = [20.0, 60.0, 140.0, 300.0];
    final k = kidsAtHome(p);
    var e = housingCost(p);
    e += food[p.life] * f * (p.housing == 'padres' ? 0.7 : 1.0) * (1 + (p.partner ? 0.7 : 0) + k * 0.3);
    e += 65 * f * (p.housing == 'padres' ? 0.5 : ((p.ownsHome || p.housing == 'casa') ? 1.3 : 1.0)) * (1 + (p.partner ? 0.3 : 0));
    e += (p.car == 0 ? 40 : (p.car == 1 ? 110 : 180)) * f;
    e += fun[p.life] * f * (p.partner ? 1.6 : 1.0);
    e += k * 220 * f;
    if (p.insHealth) e += 45 * f * (1 + (p.partner ? 0.8 : 0) + k * 0.4);
    if (p.studyLeft > 0) e += (p.studying == 'uni' ? 600 : 500) * f / 12;
    return e;
  }

  double grossSalary(VPlayer p) {
    var s = vSalary[p.edu][p.level] * sf(p) * p.salaryMult;
    if (p.studyLeft > 0) s *= (p.studying == 'uni' ? 0.55 : 0.65);
    return s;
  }

  double netSalary(VPlayer p) => grossSalary(p) * (1 - vIess) + (p.overtime ? 180 * pf(p) : 0);

  double partnerIncome(VPlayer p) => (p.partner && p.partnerWorks) ? 450 * sf(p) : 0;

  double bizProfit(VPlayer p) => p.bizCap * p.bizYield / 12 * (p.bizMgr ? 0.65 : 1.0);

  double rentalNet(VPlayer p) => p.rentals.fold(0.0, (a, r) => a + r.rent * 0.8);

  double loanPayments(VPlayer p) => p.loans.fold(0.0, (a, l) => a + l.pay);

  double interestMonth(VPlayer p) => p.loans.fold(0.0, (a, l) => a + l.principal * l.rate / 12);

  double debt(VPlayer p) => p.loans.fold(0.0, (a, l) => a + l.principal);

  bool badDebt(VPlayer p) => p.loans.any((l) => (l.kind == 'tarjeta' || l.kind == 'consumo') && l.principal > 1);

  /// Ingreso mensual promedio (incluye décimos repartidos en el año).
  double incomeMonth(VPlayer p) {
    final dec = (grossSalary(p) + vSbu * sf(p)) / 12;
    return netSalary(p) + dec + partnerIncome(p) + bizProfit(p) + rentalNet(p) +
        p.savings * vSaveRate / 12;
  }

  /// Ingresos pasivos (los que llegan sin trabajar).
  double passiveMonth(VPlayer p) =>
      p.savings * vSaveRate / 12 + p.invest * vSwr / 12 + rentalNet(p) + (p.bizMgr ? bizProfit(p) : 0);

  double netWorth(VPlayer p) {
    var v = p.cash + p.savings + p.invest + p.carValue + p.bizCap * 0.8;
    if (p.ownsHome) v += p.homeValue;
    for (final r in p.rentals) {
      v += r.value;
    }
    return v - debt(p);
  }

  /// Ingreso pasivo mensual necesario: gastos + intereses + 40% de holgura (mínimo \$1.200 de hoy).
  double freedomNeed(VPlayer p) => max(1200 * pf(p), 1.4 * (expenseMonth(p) + interestMonth(p)));

  bool freedomOk(VPlayer p) =>
      p.age >= p.startAge + 3 && passiveMonth(p) >= freedomNeed(p) && !badDebt(p) && p.cash >= 0;

  // ------------------------------------------------------------------
  // Dinero
  // ------------------------------------------------------------------
  void _cover(VPlayer p) {
    if (p.cash >= 0) return;
    var need = -p.cash;
    final s = min(need, p.savings);
    p.savings -= s;
    need -= s;
    final iv = min(need, p.invest);
    p.invest -= iv;
    need -= iv;
    p.cash = 0;
    if (need > 0.5) {
      final ex = p.loans.where((l) => l.kind == 'tarjeta').toList();
      if (ex.isNotEmpty) {
        ex.first.principal += need;
        ex.first.months = 24;
      } else {
        p.loans.add(VLoan('tarjeta', need, vCardRate, 24));
      }
      p.cardCount++;
    }
  }

  /// Paga algo de golpe (cuenta, imprevisto): usa efectivo, ahorros, inversiones y, si falta, la tarjeta.
  void _pay(VPlayer p, double x) {
    p.cash -= x;
    _cover(p);
  }

  /// Gasto voluntario: nunca usa deuda.
  void _spend(VPlayer p, double x) {
    var need = x;
    final c = min(need, max(0.0, p.cash));
    p.cash -= c;
    need -= c;
    final s = min(need, p.savings);
    p.savings -= s;
    need -= s;
    final iv = min(need, p.invest);
    p.invest -= iv;
  }

  void _addLoan(VPlayer p, String kind, double amount, double rate, int months, {String ref = ''}) {
    p.loans.add(VLoan(kind, amount, rate, months, ref: ref));
  }

  /// Paga deudas empezando por la de mayor interés.
  double _payDebt(VPlayer p, double amount) {
    var left = amount;
    final ls = p.loans.where((l) => l.principal > 0).toList()..sort((a, b) => b.rate.compareTo(a.rate));
    for (final l in ls) {
      if (left <= 0) break;
      final x = min(left, l.principal);
      l.principal -= x;
      left -= x;
      if (l.principal < 1) l.principal = 0;
    }
    p.loans.removeWhere((l) => l.principal <= 0);
    return amount - left;
  }

  // ------------------------------------------------------------------
  // Acciones del año
  // ------------------------------------------------------------------
  String? _blk(VPlayer p, String id) => p.used.contains(id) ? 'Ya lo hiciste este año' : null;

  double _price(VPlayer p, String t) => (t == 'depto' ? 45000.0 : 85000.0) * pf(p);

  double _mortgagePay(double principal, double rate, int months) {
    final r = rate / 12;
    return principal * r / (1 - pow(1 + r, -months));
  }

  List<VAction> actions(VPlayer p) {
    final f = pf(p);
    final out = <VAction>[];
    final inc = incomeMonth(p);
    void add(String id, String g, String label, String desc, {double cost = 0, String? block}) {
      final enough = cost <= 0 || liquid(p) >= cost;
      out.add(VAction(id, g, label, desc,
          cost: cost.round(),
          ok: block == null && enough,
          why: block ?? (enough ? '' : 'No te alcanza el dinero')));
    }

    // ---- Trabajo y estudios
    const gw = '💼 Trabajo y estudios';
    if (p.studyLeft == 0 && p.edu == 0) {
      add('study_tec', gw, '🎓 Carrera técnica (2 años)',
          'Cuesta ~${vMoney(500 * f)} al año y trabajas medio tiempo (cobras ~65%). Al terminar, tu sueldo base sube.');
    }
    if (p.studyLeft == 0 && p.edu < 2) {
      add('study_uni', gw, '🎓 Universidad (${p.edu == 1 ? 3 : 4} años)',
          'Cuesta ~${vMoney(600 * f)} al año y trabajas medio tiempo (cobras ~55%). Al terminar, el sueldo base sube mucho.');
    }
    if (p.studyLeft > 0) {
      add('study_stop', gw, '🚪 Abandonar los estudios', 'Pierdes lo avanzado y vuelves a tiempo completo.');
    }
    add('train', gw, '📚 Curso / capacitación', 'Aumenta tus posibilidades de ascenso este año.',
        cost: 300 * f, block: _blk(p, 'train'));
    add('overtime', gw, '⏱️ Horas extra o segundo empleo',
        '+${vMoney(180 * f)} al mes este año, pero te cansa: salud, ánimo y pareja bajan.',
        block: _blk(p, 'overtime'));
    add('jobchange', gw, '🔁 Cambiar de empleo',
        'Puede subirte el sueldo… o dejarte sin trabajo unos meses. Es una apuesta.',
        block: _blk(p, 'jobchange'));

    // ---- Vivienda
    const gh = '🏠 Vivienda';
    if (!p.ownsHome) {
      const hn = {
        'padres': 'Vivir con tus padres',
        'cuarto': 'Alquilar un cuarto',
        'depto': 'Alquilar un departamento',
        'casa': 'Alquilar una casa'
      };
      const hd = {
        'padres': 'Contribuyes ~\$60 al mes. Barato, pero con pareja no se puede y a la larga pesa en el ánimo.',
        'cuarto': 'Unos \$130 al mes.',
        'depto': 'Unos \$280 al mes.',
        'casa': 'Unos \$450 al mes.'
      };
      for (final h in ['padres', 'cuarto', 'depto', 'casa']) {
        if (p.housing == h) continue;
        final deposit = h == 'padres' ? 0.0 : (h == 'cuarto' ? 130.0 : (h == 'depto' ? 280.0 : 450.0)) * f;
        add('house:$h', gh, '${h == 'padres' ? '👪' : '🏘️'} ${hn[h]}', hd[h]!,
            cost: deposit,
            block: (h == 'padres' && p.partner) ? 'Con pareja no puedes vivir con tus padres' : null);
      }
      for (final t in ['depto', 'casa']) {
        final price = _price(p, t);
        final loan = price * 0.77;
        final pay = _mortgagePay(loan, 0.095, 240);
        add('buy:$t', gh, '🔑 Comprar ${t == 'depto' ? 'departamento' : 'casa'} (${vMoney(price)})',
            'Entrada 20% + 3% de gastos. Hipoteca a 20 años al 9,5%: cuota ≈ ${vMoney(pay)} al mes.',
            cost: price * 0.23,
            block: pay > 0.45 * inc
                ? 'La cuota (${vMoney(pay)}) supera el 45% de tus ingresos: el banco no te presta'
                : null);
      }
    } else {
      add('sell_home', gh, '💱 Vender tu vivienda (${vMoney(p.homeValue * 0.97)})',
          'Pagas la hipoteca y te quedas con la diferencia; pasas a alquilar un cuarto.');
    }
    for (final t in ['cuarto', 'depto', 'local']) {
      final d = vRentalDef[t]!;
      final price = d[0] * f;
      final loan = price * 0.78;
      final pay = _mortgagePay(loan, 0.105, 180);
      add('buy_r:$t', gh, '🏢 Comprar ${vRentalName[t]!.toLowerCase()} (${vMoney(price)})',
          'Para arrendar (~${vMoney(d[1] * f)} al mes, con vacíos y gastos). Entrada 20% + 2%, crédito a 15 años al 10,5%: cuota ≈ ${vMoney(pay)}.',
          cost: price * 0.22,
          block: pay > 0.55 * inc ? 'La cuota (${vMoney(pay)}) es demasiado para tus ingresos' : null);
    }
    for (final r in p.rentals) {
      add('sell_r:${r.id}', gh, '💱 Vender ${vRentalName[r.id]!.toLowerCase()} (${vMoney(r.value * 0.96)})',
          'Pagas el crédito y te quedas con la diferencia.');
    }

    // ---- Transporte
    const gt = '🚗 Transporte';
    if (p.car == 0) {
      for (final k in ['used', 'new']) {
        final price = (k == 'used' ? 6000.0 : 18000.0) * f;
        final pay = _mortgagePay(price * 0.8, 0.12, 60);
        add('car:$k:cash', gt, '🚗 Auto ${k == 'used' ? 'usado' : 'nuevo'} de contado (${vMoney(price)})',
            'Gastas ${vMoney((k == 'used' ? 110 : 180) * f)} al mes en combustible, seguro y mantenimiento (en vez de ${vMoney(40 * f)} de bus). Se desvaloriza cada año.',
            cost: price);
        add('car:$k:loan', gt, '🚗 Auto ${k == 'used' ? 'usado' : 'nuevo'} a crédito',
            'Entrada 20% y cuota ≈ ${vMoney(pay)} al mes por 5 años (12% anual).',
            cost: price * 0.2, block: pay > 0.4 * inc ? 'La cuota supera el 40% de tus ingresos' : null);
      }
    } else {
      add('sell_car', gt, '💱 Vender tu auto (${vMoney(p.carValue * 0.95)})', 'Si tiene crédito, se paga con la venta.');
    }

    // ---- Dinero
    const gm = '💰 Dinero y deudas';
    for (final a in [100, 500]) {
      if (p.cash >= a) add('mv:cash:sav:$a', gm, '🏦 Ahorrar ${vMoney(a)}', 'Banco: gana ~5% al año y siempre está disponible.');
    }
    if (p.cash >= 1) add('mv:cash:sav:all', gm, '🏦 Ahorrar todo el efectivo (${vMoney(p.cash)})', 'Banco: gana ~5% al año.');
    for (final a in [100, 500]) {
      if (p.cash >= a) {
        add('mv:cash:inv:$a', gm, '📈 Invertir ${vMoney(a)}',
            'Acciones y fondos: en promedio ~7,5% al año, pero algunos años pierden mucho.');
      }
    }
    if (p.cash >= 1) add('mv:cash:inv:all', gm, '📈 Invertir todo el efectivo (${vMoney(p.cash)})', 'Rinde más a largo plazo, pero con riesgo.');
    if (p.savings >= 1) add('mv:sav:cash:all', gm, '💵 Retirar todos los ahorros (${vMoney(p.savings)})', 'Pasan a efectivo.');
    if (p.savings >= 1) add('mv:sav:inv:all', gm, '📈 Pasar los ahorros a inversión', 'Más rendimiento esperado, más riesgo.');
    if (p.invest >= 1) add('mv:inv:sav:all', gm, '🏦 Pasar las inversiones a ahorro', 'Menos riesgo, menos rendimiento.');
    if (p.invest >= 1) add('mv:inv:cash:all', gm, '💵 Vender las inversiones', 'Pasan a efectivo.');
    final dd = debt(p);
    if (dd > 1) {
      if (p.cash >= 500) add('pay:500', gm, '💳 Pagar \$500 de deuda', 'Se paga primero la de mayor interés.');
      if (p.cash >= 1) add('pay:all', gm, '💳 Pagar deudas con todo el efectivo', 'Se paga primero la de mayor interés (tarjeta 28%, consumo 16%…).');
    }
    if (!p.insHealth) {
      add('ins_on', gm, '🛡️ Contratar seguro de salud', 'Cuesta ~${vMoney(45 * f)} al mes y reduce mucho el golpe de una enfermedad.');
    } else {
      add('ins_off', gm, '🛡️ Cancelar el seguro de salud', 'Ahorras la cuota, pero quedas expuesto.');
    }
    add('loan_cons', gm, '💳 Pedir un crédito de consumo de ${vMoney(1500 * f)}',
        'Dinero rápido a 3 años al 16% anual. ¡Ojo: es deuda cara!');
    for (var n = 0; n < 4; n++) {
      if (n == p.life) continue;
      const ld = [
        'Comida sencilla y ocio mínimo. Gastas poco, pero tu ánimo lo nota.',
        'Un nivel de vida normal.',
        'Mejor comida y más salidas. Cuesta bastante más.',
        'Restaurantes, compras y viajes. Muy caro, y el gusto se acostumbra.'
      ];
      add('life:$n', gm, '${['🥣', '🙂', '😎', '🛍️'][n]} Estilo de vida: ${vLifeNames[n]}', ld[n]);
    }

    // ---- Relaciones y vida
    const gr = '❤️ Relaciones y vida';
    if (!p.partner) {
      add('date', gr, '💘 Salir a conocer gente', 'Cuesta ~${vMoney(150 * f)}. Con suerte, conoces a alguien especial.',
          cost: 150 * f, block: _blk(p, 'date'));
    } else {
      add('date', gr, '💘 Tiempo de calidad con tu pareja', 'Cuesta ~${vMoney(120 * f)}. La relación se cuida o se enfría.',
          cost: 120 * f, block: _blk(p, 'date'));
      if (!p.married) {
        add('wedding_civil', gr, '💍 Matrimonio civil sencillo', 'Unos ${vMoney(300 * f)}.', cost: 300 * f);
        add('wedding_big', gr, '💒 Boda grande', 'Unos ${vMoney(3500 * f)}. Recuerdo inolvidable, cuenta bancaria vacía.', cost: 3500 * f);
      }
      if (p.kids.length < 3) {
        add('kid', gr, '👶 Tener un hijo',
            'Cuesta ~${vMoney(220 * f)} al mes por 18 años, pero llena la vida. Necesitas vivienda propia o alquilada.',
            block: p.housing == 'padres' && !p.ownsHome ? 'Primero necesitas tu propio lugar' : _blk(p, 'kid'));
      }
    }
    add('vacation', gr, '🏖️ Vacaciones', 'Unos ${vMoney(600 * f)}. Recargas ánimo y salud.', cost: 600 * f, block: _blk(p, 'vacation'));
    add('checkup', gr, '🩺 Chequeo médico', '${vMoney(60 * f)}: previene problemas.', cost: 60 * f, block: _blk(p, 'checkup'));
    add('gym', gr, '🏃 Gimnasio / deporte (año)', '${vMoney(240 * f)} al año: más salud.', cost: 240 * f, block: _blk(p, 'gym'));

    // ---- Negocio
    const gb = '🏪 Tu propio negocio';
    if (p.bizCap == 0) {
      add('biz_start', gb, '🏪 Abrir un negocio pequeño (${vMoney(1500 * f)})',
          'Rinde en promedio ~25% al año, pero algunos años va mal y puede quebrar. Te quita tiempo.',
          cost: 1500 * f);
    } else {
      if (p.bizCap < 15000 * f) {
        add('biz_inv', gb, '➕ Reinvertir en el negocio (${vMoney(1000 * f)})', 'Más capital, más ganancias.', cost: 1000 * f);
      }
      if (p.bizCap >= 4000 * f && !p.bizMgr) {
        add('biz_mgr', gb, '🧑‍💼 Contratar administrador',
            'Cuesta 35% de las ganancias, pero el negocio pasa a ser ingreso PASIVO y te libera tiempo.');
      }
      add('biz_sell', gb, '💱 Vender el negocio (${vMoney(p.bizCap * 0.8)})', 'Recuperas el 80% del capital.');
    }
    return out;
  }

  /// Ejecuta una acción. Devuelve '' si salió bien o un mensaje de error.
  String _act(VPlayer p, String id) {
    if (!id.startsWith('mv:')) {
      final list = actions(p);
      final a = list.where((x) => x.id == id).toList();
      if (a.isEmpty) return 'Acción no disponible';
      if (!a.first.ok) return a.first.why.isEmpty ? 'No disponible' : a.first.why;
    }
    final f = pf(p);
    final parts = id.split(':');
    switch (parts[0]) {
      case 'study_tec':
        p.studying = 'tec';
        p.studyLeft = 2;
        p.story.add('A los ${p.age} empiezas una carrera técnica trabajando medio tiempo.');
        return '';
      case 'study_uni':
        p.studying = 'uni';
        p.studyLeft = p.edu == 1 ? 3 : 4;
        p.story.add('A los ${p.age} empiezas la universidad trabajando medio tiempo.');
        return '';
      case 'study_stop':
        p.studying = '';
        p.studyLeft = 0;
        p.happy -= 3;
        return '';
      case 'train':
        _spend(p, 300 * f);
        p.trained = true;
        p.used.add('train');
        return '';
      case 'overtime':
        p.overtime = true;
        p.used.add('overtime');
        p.health -= 4;
        p.happy -= 6;
        if (p.partner) p.bond -= 4;
        return '';
      case 'jobchange':
        p.used.add('jobchange');
        final r = rng.nextDouble();
        if (r < 0.55) {
          p.salaryMult *= 1.12;
          p.story.add('A los ${p.age} cambias de empleo y te suben el sueldo un 12%.');
        } else if (r < 0.85) {
          p.happy -= 1;
          p.story.add('A los ${p.age} intentas cambiar de empleo y todo sigue igual.');
        } else {
          p.unemp = max(p.unemp, 3);
          p.happy -= 5;
          p.story.add('A los ${p.age} cambias de empleo y pasas 3 meses sin ingresos.');
        }
        return '';
      case 'house':
        final h = parts[1];
        final deposit = h == 'padres' ? 0.0 : (h == 'cuarto' ? 130.0 : (h == 'depto' ? 280.0 : 450.0)) * f;
        _spend(p, deposit);
        p.housing = h;
        p.rentMult = 1.0;
        if (h == 'padres') p.happy -= 2;
        p.story.add('A los ${p.age} te mudas: ${vHousingNames[['padres', 'cuarto', 'depto', 'casa'].indexOf(h)].toLowerCase()}.');
        return '';
      case 'buy':
        final t = parts[1];
        final price = _price(p, t);
        _spend(p, price * 0.23);
        _addLoan(p, 'hipoteca', price * 0.77, 0.095, 240, ref: 'home');
        p.ownsHome = true;
        p.homeValue = price;
        p.housing = 'propia';
        p.happy += 6;
        p.story.add('A los ${p.age} compras ${t == 'depto' ? 'un departamento' : 'una casa'} (${vMoney(price)}) con hipoteca.');
        return '';
      case 'sell_home':
        final v = p.homeValue * 0.97;
        p.cash += v;
        _payOffRef(p, 'home');
        p.ownsHome = false;
        p.homeValue = 0;
        p.housing = 'cuarto';
        p.rentMult = 1.0;
        _cover(p);
        p.story.add('A los ${p.age} vendes tu vivienda y pasas a alquilar.');
        return '';
      case 'buy_r':
        final t = parts[1];
        final d = vRentalDef[t]!;
        final price = d[0] * f;
        _spend(p, price * 0.22);
        _addLoan(p, 'hipoteca', price * 0.78, 0.105, 180, ref: 'r:$t');
        p.rentals.add(VRental(t, price, d[1] * f));
        p.story.add('A los ${p.age} compras ${vRentalName[t]!.toLowerCase()} para arrendar (${vMoney(price)}).');
        return '';
      case 'sell_r':
        final i = p.rentals.indexWhere((r) => r.id == parts[1]);
        if (i < 0) return 'No tienes esa propiedad';
        final r = p.rentals.removeAt(i);
        p.cash += r.value * 0.96;
        _payOffRef(p, 'r:${r.id}');
        _cover(p);
        p.story.add('A los ${p.age} vendes ${vRentalName[r.id]!.toLowerCase()}.');
        return '';
      case 'car':
        final used = parts[1] == 'used';
        final price = (used ? 6000.0 : 18000.0) * f;
        if (parts[2] == 'cash') {
          _spend(p, price);
        } else {
          _spend(p, price * 0.2);
          _addLoan(p, 'auto', price * 0.8, 0.12, 60, ref: 'car');
        }
        p.car = used ? 1 : 2;
        p.carValue = price;
        p.happy += 4;
        p.story.add('A los ${p.age} compras un auto ${used ? 'usado' : 'nuevo'}.');
        return '';
      case 'sell_car':
        p.cash += p.carValue * 0.95;
        _payOffRef(p, 'car');
        p.car = 0;
        p.carValue = 0;
        _cover(p);
        p.story.add('A los ${p.age} vendes tu auto.');
        return '';
      case 'mv':
        return _move(p, parts[1], parts[2], parts[3]);
      case 'pay':
        final amt = parts[1] == 'all' ? p.cash : min(500.0, p.cash);
        final paid = _payDebt(p, amt);
        p.cash -= paid;
        return '';
      case 'ins_on':
        p.insHealth = true;
        return '';
      case 'ins_off':
        p.insHealth = false;
        return '';
      case 'loan_cons':
        _addLoan(p, 'consumo', 1500 * f, vConsRate, 36);
        p.cash += 1500 * f;
        p.story.add('A los ${p.age} pides un crédito de consumo de ${vMoney(1500 * f)}.');
        return '';
      case 'life':
        final n = int.parse(parts[1]);
        p.life = n;
        return '';
      case 'date':
        p.used.add('date');
        if (!p.partner) {
          _spend(p, 150 * f);
          if (rng.nextDouble() < 0.30) {
            p.partner = true;
            p.bond = 55;
            p.partnerWorks = rng.nextDouble() < 0.6;
            p.happy += 8;
            p.story.add('A los ${p.age} conoces a alguien especial: empiezas una relación.');
          } else {
            p.happy += 2;
          }
        } else {
          _spend(p, 120 * f);
          p.bond = min(100, p.bond + 12);
          p.happy += 4;
        }
        return '';
      case 'wedding_civil':
        _spend(p, 300 * f);
        p.married = true;
        p.bond = min(100, p.bond + 5);
        p.happy += 3;
        p.story.add('A los ${p.age} te casas por lo civil.');
        return '';
      case 'wedding_big':
        _spend(p, 3500 * f);
        p.married = true;
        p.bond = min(100, p.bond + 15);
        p.happy += 8;
        p.story.add('A los ${p.age} te casas con una boda grande.');
        return '';
      case 'kid':
        p.used.add('kid');
        p.kids.add(0);
        p.kidsBorn++;
        p.happy += 6;
        p.bond = min(100, p.bond + 3);
        p.story.add('A los ${p.age} nace tu hijo/a.');
        return '';
      case 'vacation':
        _spend(p, 600 * f);
        p.used.add('vacation');
        p.happy += 10;
        p.health = min(100, p.health + 3);
        if (p.partner) p.bond = min(100, p.bond + 5);
        return '';
      case 'checkup':
        _spend(p, 60 * f);
        p.used.add('checkup');
        p.health = min(100, p.health + 4);
        return '';
      case 'gym':
        _spend(p, 240 * f);
        p.used.add('gym');
        p.health = min(100, p.health + 6);
        return '';
      case 'biz_start':
        _spend(p, 1500 * f);
        p.bizCap = 1500 * f;
        p.happy -= 2;
        p.story.add('A los ${p.age} abres un negocio propio.');
        return '';
      case 'biz_inv':
        _spend(p, 1000 * f);
        p.bizCap += 1000 * f;
        return '';
      case 'biz_mgr':
        p.bizMgr = true;
        return '';
      case 'biz_sell':
        p.cash += p.bizCap * 0.8;
        p.bizCap = 0;
        p.bizMgr = false;
        p.story.add('A los ${p.age} vendes tu negocio.');
        return '';
    }
    return 'Acción desconocida';
  }

  void _payOffRef(VPlayer p, String ref) {
    for (final l in p.loans.where((l) => l.ref == ref).toList()) {
      p.cash -= l.principal;
      p.loans.remove(l);
    }
  }

  String _move(VPlayer p, String from, String to, String amt) {
    double get(String w) => w == 'cash' ? p.cash : (w == 'sav' ? p.savings : p.invest);
    void set(String w, double v) {
      if (w == 'cash') {
        p.cash = v;
      } else if (w == 'sav') {
        p.savings = v;
      } else {
        p.invest = v;
      }
    }

    var x = amt == 'all' ? get(from) : (double.tryParse(amt) ?? 0);
    x = min(x, get(from));
    if (x <= 0) return 'Nada que mover';
    set(from, get(from) - x);
    set(to, get(to) + x);
    return '';
  }

  // ------------------------------------------------------------------
  // Fin de año
  // ------------------------------------------------------------------
  void _simulateYear(VPlayer p) {
    final f = pf(p);
    final rep = <String>[];
    final yr = min(p.age - p.startAge, market.length - 1);
    final mk = market[yr];
    final gross0 = grossSalary(p);
    final nw0 = netWorth(p);
    var inc = 0.0, exp = 0.0, pays = 0.0, intr = 0.0, sint = 0.0;
    final vac = [for (final _ in p.rentals) (rng.nextDouble() < 0.18 ? (rng.nextBool() ? 1 : 2) : 0)];
    final unemp = p.unemp;
    for (var m = 1; m <= 12; m++) {
      var i = 0.0;
      if (m > unemp) i += netSalary(p);
      i += partnerIncome(p);
      i += bizProfit(p);
      for (var k = 0; k < p.rentals.length; k++) {
        if (m > vac[k]) i += p.rentals[k].rent * 0.8;
      }
      if (m == 9) i += vSbu * sf(p) * (12 - unemp) / 12;
      if (m == 12) i += gross0 * (12 - unemp) / 12;
      final si = p.savings * vSaveRate / 12;
      p.savings += si;
      sint += si;
      final e = expenseMonth(p);
      var pay = 0.0;
      for (final l in p.loans) {
        final im = l.principal * l.rate / 12;
        final py = l.pay;
        l.principal -= (py - im);
        l.months--;
        if (l.months <= 0 || l.principal < 1) l.principal = 0;
        pay += py;
        intr += im;
      }
      p.loans.removeWhere((l) => l.principal <= 0);
      inc += i + si;
      exp += e;
      pays += pay;
      p.cash += i - e - pay;
      _cover(p);
    }
    rep.add('💵 Ingresos del año: ${vMoney(inc)} · 🧾 Gastos: ${vMoney(exp)} · 💳 Pagos de deudas: ${vMoney(pays)} (de eso, intereses ${vMoney(intr)})');
    if (unemp > 0) rep.add('⛔ Pasaste $unemp meses sin sueldo.');
    if (p.invest > 1) {
      final before = p.invest;
      p.invest *= (1 + mk);
      rep.add('📈 El mercado ${mk >= 0 ? 'subió' : 'bajó'} ${(mk * 100).abs().toStringAsFixed(0)}%: tus inversiones pasaron de ${vMoney(before)} a ${vMoney(p.invest)}.');
    } else if (mk <= -0.18) {
      rep.add('📉 Año de crisis en los mercados: bajaron ${(mk * 100).abs().toStringAsFixed(0)}%.');
    } else if (mk >= 0.25) {
      rep.add('📈 Año excelente en los mercados: subieron ${(mk * 100).toStringAsFixed(0)}%.');
    }
    if (sint > 1) rep.add('🏦 Intereses del ahorro: +${vMoney(sint)}.');

    // valores de bienes
    if (p.ownsHome) p.homeValue *= 1 + (0.03 + 0.02 * _gauss(rng)).clamp(-0.04, 0.09);
    for (final r in p.rentals) {
      r.value *= 1 + (0.03 + 0.02 * _gauss(rng)).clamp(-0.04, 0.09);
      r.rent *= 1.03;
    }
    if (p.car > 0) p.carValue *= (p.car == 2 ? 0.88 : 0.92);

    _checkInsolvency(p, rep);

    // negocio
    if (p.bizCap > 0) {
      if (rng.nextDouble() < 0.08) {
        final loss = p.bizCap * 0.6;
        p.bizCap -= loss;
        rep.add('💥 Tu negocio tuvo un año terrible y perdiste ${vMoney(loss)} de capital.');
        p.story.add('A los ${p.age} tu negocio sufre una gran pérdida.');
        p.bizYield = 0.0;
      } else {
        p.bizYield = (0.022 + 0.02 * _gauss(rng)).clamp(-0.03, 0.07).toDouble();
      }
      p.happy -= 2;
      if (p.bizCap < 200) {
        p.bizCap = 0;
        p.bizMgr = false;
      }
    }

    // estudios
    if (p.studyLeft > 0) {
      p.studyLeft--;
      if (p.studyLeft == 0) {
        p.edu = p.studying == 'uni' ? 2 : 1;
        p.level = 0;
        rep.add('🎓 ¡Te graduaste! Ahora eres ${vEduNames[p.edu].toLowerCase()} y tu sueldo base sube a ${vMoney(vSalary[p.edu][0] * sf(p))}.');
        p.story.add('A los ${p.age + 1} te gradúas (${vEduNames[p.edu].toLowerCase()}).');
        p.studying = '';
        p.happy += 6;
      }
    } else if (p.level < 4) {
      var chance = 0.08 + (p.trained ? 0.10 : 0) + (p.edu >= 1 ? 0.02 : 0);
      if (p.overtime) chance += 0.05;
      if (rng.nextDouble() < chance) {
        p.level++;
        rep.add('⭐ ¡Ascenso! Ahora eres ${vJobs[p.edu][p.level]}.');
        p.story.add('A los ${p.age + 1} te ascienden a ${vJobs[p.edu][p.level]}.');
        p.happy += 4;
      }
    }
    if (p.trainedNext) {
      p.trained = true;
      p.trainedNext = false;
    } else {
      p.trained = false;
    }

    // salud, ánimo, pareja
    p.health += -1 - (p.age - vStartAge) / 15 + (p.insHealth ? 0.5 : 0);
    p.health = p.health.clamp(0, 100).toDouble();
    if (p.partner) p.bond = max(0, p.bond - 3);
    final k = kidsAtHome(p);
    var target = 42.0 + p.life * 6;
    if (p.partner) target += (p.bond - 50) / 5;
    if (k > 0) target += 3;
    if (p.housing == 'padres' && p.age > 27) target -= 6;
    if (p.ownsHome) target += 3;
    target += (p.health - 70) / 10;
    target -= min(14.0, debt(p) / max(1.0, inc) * 10);
    target += p.cash + p.savings > expenseMonth(p) * 3 ? 4 : -6;
    p.happy += (target - p.happy) * 0.35;
    p.happy = p.happy.clamp(0, 100).toDouble();

    // fin de año
    p.age++;
    for (var i = 0; i < p.kids.length; i++) {
      p.kids[i]++;
    }
    p.used.clear();
    p.overtime = false;
    p.unemp = 0;
    final nw1 = netWorth(p);
    rep.add('⚖️ Patrimonio: ${vMoney(nw0)} → ${vMoney(nw1)}.');
    p.history.add(nw1);
    p.report = rep;
    if (p.freedomAge == null && freedomOk(p)) {
      p.freedomAge = p.age;
      p.story.add('A los ${p.age} logras la LIBERTAD FINANCIERA: tus ingresos pasivos (${vMoney(passiveMonth(p))}/mes) cubren con holgura tus gastos.');
    }
    if (p.freedomAge != null || p.age >= vEndAge) p.done = true;
  }

  /// Si las deudas caras superan 10 meses de ingresos, los bancos embargan: se liquida todo y se perdona el resto.
  void _checkInsolvency(VPlayer p, List<String> rep) {
    final bad = p.loans
        .where((l) => l.kind == 'tarjeta' || l.kind == 'consumo')
        .fold(0.0, (a, l) => a + l.principal);
    final cap = 10 * max(incomeMonth(p), 250 * pf(p));
    if (bad <= cap) return;
    p.cash += p.savings + p.invest;
    p.savings = 0;
    p.invest = 0;
    if (p.car > 0) {
      p.cash += p.carValue * 0.8;
      _payOffRef(p, 'car');
      p.car = 0;
      p.carValue = 0;
    }
    for (final r in p.rentals.toList()) {
      p.cash += r.value * 0.9;
      _payOffRef(p, 'r:${r.id}');
      p.rentals.remove(r);
    }
    if (p.ownsHome) {
      p.cash += p.homeValue * 0.9;
      _payOffRef(p, 'home');
      p.ownsHome = false;
      p.homeValue = 0;
      p.housing = 'cuarto';
      p.rentMult = 1.0;
    }
    if (p.bizCap > 0) {
      p.cash += p.bizCap * 0.5;
      p.bizCap = 0;
      p.bizMgr = false;
    }
    final paid = _payDebt(p, max(0.0, p.cash));
    p.cash -= paid;
    if (p.cash < 0) p.cash = 0;
    final forgiven = p.loans.where((l) => l.kind == 'tarjeta' || l.kind == 'consumo').fold(0.0, (a, l) => a + l.principal);
    p.loans.removeWhere((l) => l.kind == 'tarjeta' || l.kind == 'consumo');
    p.bankrupt++;
    p.life = 0;
    p.happy = max(0.0, p.happy - 20);
    rep.add('💥 ¡INSOLVENCIA! Tus deudas de tarjeta y consumo (${vMoney(bad)}) superaron 10 meses de tus ingresos: el banco embarga todo lo que tienes y perdona el resto (${vMoney(forgiven)}). Empiezas de nuevo, pero con muy mala reputación.');
    p.story.add('A los ${p.age} caes en insolvencia: el banco embarga tus bienes.');
  }

  // ------------------------------------------------------------------
  // Eventos
  // ------------------------------------------------------------------
  double _weight(VPlayer p, String id) {
    final hasPartner = p.partner;
    switch (id) {
      case 'illness':
        return 0.08 + (100 - p.health) / 350 + (p.age - 20) / 600;
      case 'layoff':
        return p.edu >= 2 ? 0.04 : 0.07;
      case 'carfix':
        return p.car > 0 ? 0.15 : 0;
      case 'phone':
        return 0.10;
      case 'bonus':
        return 0.10;
      case 'offer':
        return 0.07;
      case 'friend':
        return liquid(p) >= 1000 * pf(p) ? 0.07 : 0;
      case 'crypto':
        return 0.06;
      case 'scam':
        return 0.05;
      case 'family':
        return 0.10;
      case 'tv':
        return 0.09;
      case 'inherit':
        return 0.02;
      case 'rent_hike':
        return (!p.ownsHome && p.housing != 'padres') ? 0.12 : 0;
      case 'repair':
        return p.ownsHome ? 0.12 : 0;
      case 'tenant':
        return 0.10 * p.rentals.length;
      case 'baby':
        return (hasPartner && p.kids.isEmpty && p.housing != 'padres' && p.kidsBorn == 0) ? 0.07 : 0;
      case 'breakup':
        return (hasPartner && p.bond < 35) ? 0.45 : 0;
      case 'burnout':
        return p.happy < 30 ? 0.35 : 0;
      case 'course':
        return 0.06;
      case 'robbery':
        return 0.05;
      case 'wedding':
        return 0.07;
      case 'sale':
        return 0.09;
    }
    return 0;
  }

  VEvent? buildEvent(VPlayer p, String id) {
    final f = pf(p);
    switch (id) {
      case 'illness':
        return VEvent(
            id,
            '🤒 Problema de salud',
            'Te diagnostican algo que necesita tratamiento. ${p.insHealth ? 'Tienes seguro de salud.' : 'No tienes seguro de salud.'}',
            [
              VOpt('priv', 'Clínica privada (${vMoney(p.insHealth ? 250 * f : 1400 * f)})'),
              const VOpt('pub', 'Hospital público del IESS (gratis, pero lento y duro)'),
            ],
            'Una cuota mensual de seguro cuesta mucho menos que una emergencia sin cobertura.');
      case 'layoff':
        return VEvent(
            id,
            '📭 ¡Despido!',
            'La empresa recorta personal y te quedas sin trabajo. Recibes ${vMoney(grossSalary(p))} de liquidación. Es una dura lección: depender de un solo ingreso es riesgoso.',
            const [
              VOpt('search', 'Buscar empleo con calma (≈3 meses sin ingresos)'),
              VOpt('gig', 'Aceptar trabajos eventuales (≈1 mes sin ingresos, ánimo bajo)'),
              VOpt('biz', 'Usar la liquidación para emprender un negocio'),
            ],
            'Un fondo de emergencia de 3 a 6 meses de gastos te deja decidir sin desesperarte.');
      case 'carfix':
        return VEvent(
            id,
            '🔧 El auto se daña',
            'Una reparación importante cuesta ${vMoney((p.car == 2 ? 500 : 900) * f)}.',
            [
              VOpt('fix', 'Repararlo'),
              VOpt('sell', 'Venderlo (${vMoney(p.carValue * 0.6)}) y usar bus'),
            ],
            'Un auto cuesta mucho más que la cuota: combustible, seguro, mantenimiento y desvalorización.');
      case 'phone':
        return VEvent(
            id,
            '📱 Se daña tu celular',
            'Necesitas uno nuevo.',
            [
              VOpt('cheap', 'Uno económico (${vMoney(150 * f)})'),
              VOpt('pro', 'El último modelo (${vMoney(900 * f)})'),
            ],
            'Lo que gastas por estatus no suele volver a tu bolsillo.');
      case 'bonus':
        return VEvent(
            id,
            '🎁 Recibes un bono',
            'Tu empresa te da un bono de ${vMoney(netSalary(p))} (un mes de sueldo).',
            const [
              VOpt('save', 'Ahorrarlo'),
              VOpt('invest', 'Invertirlo'),
              VOpt('spend', 'Gastarlo en ti'),
            ],
            'Los ingresos extra son la mejor oportunidad para avanzar… o para gastarlos sin darte cuenta.');
      case 'offer':
        return VEvent(
            id,
            '💼 Oferta de otra empresa',
            'Otra empresa te ofrece un sueldo 20% mayor, pero tendrías periodo de prueba.',
            const [
              VOpt('accept', 'Aceptar (arriesgado)'),
              VOpt('stay', 'Quedarte donde estás'),
            ],
            'Cambiar de trabajo puede acelerar tu sueldo, pero siempre hay riesgo.');
      case 'friend':
        return VEvent(
            id,
            '🤝 Un amigo te propone un negocio',
            'Te pide ${vMoney(1000 * f)} para "algo que no puede fallar". Habla muy seguro.',
            [
              VOpt('invest', 'Poner el dinero'),
              VOpt('no', 'Decir que no'),
            ],
            'Si no entiendes el negocio y no puedes perder ese dinero, no inviertas.');
      case 'crypto':
        return VEvent(
            id,
            '🪙 Un "dato" de criptomonedas',
            'Un conocido jura que una moneda va a multiplicarse. Puedes meter ${vMoney(500 * f)}.',
            [
              VOpt('yolo', 'Apostar'),
              VOpt('no', 'Ignorarlo'),
            ],
            'Los "datos seguros" casi siempre benefician a quien los cuenta primero.');
      case 'scam':
        return VEvent(
            id,
            '📲 Mensaje sospechoso',
            'Te escriben que ganaste un premio, pero debes pagar ${vMoney(200 * f)} de "impuestos" para recibirlo.',
            [
              VOpt('pay', 'Pagar para cobrar el premio'),
              VOpt('ignore', 'Ignorarlo y bloquear'),
            ],
            'Si para recibir dinero te piden pagar primero, es una estafa.');
      case 'family':
        return VEvent(
            id,
            '👪 Un familiar necesita ayuda',
            'Te piden ${vMoney(500 * f)} prestados para una urgencia.',
            [
              VOpt('help', 'Ayudar con todo'),
              VOpt('half', 'Dar la mitad (${vMoney(250 * f)})'),
              const VOpt('refuse', 'No poder ayudar'),
            ],
            'Ayuda solo con lo que puedas darte el lujo de no recuperar.');
      case 'tv':
        return VEvent(
            id,
            '📺 Promoción de televisor',
            'Un televisor de ${vMoney(900 * f)} "a 12 cuotas con tu tarjeta".',
            [
              VOpt('credit', 'Comprarlo con tarjeta (28% anual)'),
              VOpt('cash', 'Pagarlo con tus ahorros'),
              const VOpt('skip', 'No comprarlo'),
            ],
            'Las cuotas hacen que lo caro parezca barato; los intereses se llevan la diferencia.');
      case 'inherit':
        return VEvent(
            id,
            '💌 Una herencia pequeña',
            'Un familiar lejano te deja ${vMoney(3500 * f)}.',
            const [
              VOpt('invest', 'Invertirla'),
              VOpt('spend', 'Darte un gusto'),
              VOpt('debts', 'Pagar deudas'),
            ],
            'Una herencia no dura si no tiene un plan.');
      case 'rent_hike':
        return VEvent(
            id,
            '🏘️ Suben el arriendo',
            'Tu arriendo sube 20%.',
            const [
              VOpt('accept', 'Aceptarlo'),
              VOpt('move', 'Mudarte a algo más barato'),
            ],
            'Pagar arriendo es un costo que sube; ser dueño te protege de eso, pero cuesta mucho al principio.');
      case 'repair':
        return VEvent(
            id,
            '🧰 Reparación en tu vivienda',
            'Filtraciones y daños: ${vMoney(900 * f)}.',
            [
              VOpt('fix', 'Repararlo ahora'),
              VOpt('ignore', 'Dejarlo para después (la casa se deprecia)'),
            ],
            'Ser dueño trae gastos que el dueño paga siempre.');
      case 'tenant':
        return VEvent(
            id,
            '😬 Inquilino que no paga',
            'Uno de tus arrendatarios lleva meses sin pagar.',
            [
              const VOpt('wait', 'Esperar (pierdes 3 meses de arriendo)'),
              VOpt('evict', 'Contratar abogado (${vMoney(300 * f)})'),
            ],
            'Rentar propiedades da ingresos, pero también trabajo y riesgo.');
      case 'baby':
        return VEvent(
            id,
            '👶 ¡Sorpresa!',
            'Tu pareja y tú esperan un bebé. Ya no hay vuelta atrás: cambian los gastos y los sueños.',
            const [VOpt('ok', 'Recibir la noticia con alegría')],
            'Los hijos son la mayor alegría y también el mayor gasto de la vida.');
      case 'breakup':
        return VEvent(
            id,
            '💔 La relación se enfría',
            'Casi no han tenido tiempo juntos. Tu pareja quiere hablar seriamente.',
            [
              VOpt('therapy', 'Ir a terapia de pareja (${vMoney(300 * f)})'),
              const VOpt('leave', 'Separarse'),
            ],
            'Las relaciones también se invierten: tiempo, atención y dinero bien usados.');
      case 'burnout':
        return VEvent(
            id,
            '🪫 Agotamiento',
            'Llevas tiempo sin descanso y tu ánimo está por el piso.',
            [
              VOpt('rest', 'Tomarte un descanso (${vMoney(400 * f)})'),
              const VOpt('push', 'Seguir adelante'),
            ],
            'El dinero sin salud ni ánimo no vale tanto.');
      case 'course':
        return VEvent(
            id,
            '📚 Curso gratuito',
            'Una institución ofrece una capacitación gratuita.',
            const [
              VOpt('accept', 'Aprovecharla (más posibilidades de ascenso)'),
              VOpt('skip', 'No tengo tiempo'),
            ],
            'Invertir en ti es la inversión con el mejor retorno.');
      case 'robbery':
        return VEvent(
            id,
            '🦹 Te roban',
            'Te quitan el celular y algo de dinero: ${vMoney(300 * f)}.',
            const [VOpt('ok', 'Es lo que hay')],
            'Los imprevistos llegan sin avisar.');
      case 'wedding':
        return VEvent(
            id,
            '💒 Matrimonio de un amigo',
            'Te invitan a la boda. Entre regalo, ropa y viaje gastarías ${vMoney(150 * f)}.',
            [
              VOpt('go', 'Ir (${vMoney(150 * f)})'),
              const VOpt('skip', 'Excusarte'),
            ],
            'Las relaciones también cuestan, y valen.');
      case 'sale':
        return VEvent(
            id,
            '🛍️ Black Friday',
            'Todo "con 50% de descuento". Te tientan ${vMoney(400 * f)} en cosas que no necesitabas.',
            [
              VOpt('buy', 'Comprar (${vMoney(400 * f)})'),
              const VOpt('skip', 'Resistir'),
            ],
            'Un descuento en algo que no necesitas es dinero gastado, no ahorrado.');
    }
    return null;
  }

  VEvent? _draw(VPlayer p) {
    if (forceEvent != null) {
      final e = buildEvent(p, forceEvent!);
      forceEvent = null;
      return e;
    }
    if (rng.nextDouble() > 0.92) return null;
    final ws = <MapEntry<String, double>>[];
    var total = 0.0;
    for (final id in vEventIds) {
      final w = _weight(p, id);
      if (w > 0) {
        ws.add(MapEntry(id, w));
        total += w;
      }
    }
    var r = rng.nextDouble() * total;
    for (final e in ws) {
      r -= e.value;
      if (r <= 0) return buildEvent(p, e.key);
    }
    return null;
  }

  String _resolve(VPlayer p, VEvent ev, String opt) {
    final f = pf(p);
    switch (ev.id) {
      case 'illness':
        if (opt == 'priv') {
          _pay(p, p.insHealth ? 250 * f : 1400 * f);
          p.health = max(0, p.health - 3);
          return 'Te tratas en una clínica privada y te recuperas bien.';
        }
        p.health = max(0, p.health - 10);
        p.happy -= 4;
        return 'Esperas meses en el hospital público: te recuperas, pero queda secuela en tu salud.';
      case 'layoff':
        p.cash += grossSalary(p);
        if (opt == 'search') {
          p.unemp = 3;
          p.happy -= 6;
          return 'Buscas con calma: pasarás unos 3 meses sin ingresos.';
        }
        if (opt == 'gig') {
          p.unemp = 1;
          p.happy -= 8;
          return 'Aceptas trabajos eventuales: casi no pierdes ingresos, pero tu ánimo cae.';
        }
        if (liquid(p) >= 1500 * f) {
          _spend(p, 1500 * f);
          p.bizCap = max(p.bizCap, 1500 * f);
          p.unemp = 2;
          p.happy -= 3;
          return 'Usas la liquidación para abrir un negocio.';
        }
        p.unemp = 3;
        return 'No te alcanzaba para emprender: pasas unos 3 meses buscando empleo.';
      case 'carfix':
        if (opt == 'fix') {
          _pay(p, (p.car == 2 ? 500 : 900) * f);
          return 'Reparas el auto.';
        }
        p.cash += p.carValue * 0.6;
        _payOffRef(p, 'car');
        p.car = 0;
        p.carValue = 0;
        _cover(p);
        return 'Vendes el auto y vuelves al bus.';
      case 'phone':
        if (opt == 'cheap') {
          _pay(p, 150 * f);
          return 'Compras un celular sencillo.';
        }
        _pay(p, 900 * f);
        p.happy += 4;
        return 'Estrenas el último modelo.';
      case 'bonus':
        final b = netSalary(p);
        if (opt == 'save') {
          p.savings += b;
          return 'Lo ahorras.';
        }
        if (opt == 'invest') {
          p.invest += b;
          return 'Lo inviertes.';
        }
        p.happy += 6;
        return 'Te das un gusto: se fue en un abrir y cerrar de ojos.';
      case 'offer':
        if (opt == 'accept') {
          if (rng.nextDouble() < 0.65) {
            p.salaryMult *= 1.2;
            return '¡Funcionó! Tu sueldo sube 20%.';
          }
          p.unemp = 2;
          p.happy -= 4;
          return 'No pasaste el periodo de prueba: pasarás unos 2 meses sin ingresos.';
        }
        p.happy += 1;
        return 'Te quedas donde estás.';
      case 'friend':
        if (opt == 'invest') {
          _spend(p, 1000 * f);
          final r = rng.nextDouble();
          if (r < 0.30) {
            p.cash += 2500 * f;
            return '¡Tuviste suerte! Recuperas ${vMoney(2500 * f)}.';
          }
          if (r < 0.75) {
            p.happy -= 5;
            return 'El negocio desaparece con tu dinero (${vMoney(1000 * f)}).';
          }
          p.cash += 1000 * f;
          return 'No pasó nada: recuperas tu dinero.';
        }
        return 'Dices que no y sigues con tu plan.';
      case 'crypto':
        if (opt == 'yolo') {
          _spend(p, 500 * f);
          final r = rng.nextDouble();
          if (r < 0.25) {
            p.cash += 1500 * f;
            return 'Tuviste suerte: tus ${vMoney(500 * f)} se triplican.';
          }
          if (r < 0.80) {
            p.cash += 100 * f;
            p.happy -= 3;
            return 'La moneda se desploma: te quedan ${vMoney(100 * f)}.';
          }
          p.cash += 500 * f;
          return 'Sale a mano.';
        }
        return 'Lo ignoras.';
      case 'scam':
        if (opt == 'pay') {
          _pay(p, 200 * f);
          p.happy -= 4;
          return 'Era una estafa: perdiste ${vMoney(200 * f)} y no hay premio.';
        }
        return 'Lo ignoras: era una estafa.';
      case 'family':
        if (opt == 'help') {
          _pay(p, 500 * f);
          p.happy += 3;
          return 'Ayudas con todo.';
        }
        if (opt == 'half') {
          _pay(p, 250 * f);
          p.happy += 1;
          return 'Das la mitad.';
        }
        p.happy -= 4;
        return 'No puedes ayudar y te sientes mal.';
      case 'tv':
        if (opt == 'credit') {
          _addLoan(p, 'tarjeta', 900 * f, vCardRate, 12);
          p.happy += 5;
          return 'Compras el televisor a cuotas: pagarás más de lo que costó.';
        }
        if (opt == 'cash') {
          _spend(p, 900 * f);
          p.happy += 5;
          return 'Lo pagas con tus ahorros.';
        }
        return 'No lo compras.';
      case 'inherit':
        final x = 3500 * f;
        if (opt == 'invest') {
          p.invest += x;
          return 'La inviertes.';
        }
        if (opt == 'debts') {
          p.cash += x;
          final paid = _payDebt(p, x);
          p.cash -= paid;
          return paid > 0 ? 'Pagas deudas por ${vMoney(paid)}; el resto queda en efectivo.' : 'No tenías deudas: queda en efectivo.';
        }
        p.happy += 5;
        p.cash += x * 0.2;
        return 'Gastas el 80% en un gusto.';
      case 'rent_hike':
        if (opt == 'accept') {
          p.rentMult *= 1.2;
          return 'Aceptas el aumento.';
        }
        const down = {'depto': 'cuarto', 'casa': 'depto', 'cuarto': 'padres'};
        final nh = down[p.housing] ?? 'padres';
        if (nh == 'padres' && p.partner) {
          p.rentMult *= 1.2;
          return 'No hay nada más barato para una pareja: aceptas el aumento.';
        }
        _spend(p, 150 * f);
        p.housing = nh;
        p.rentMult = 1.0;
        return 'Te mudas a algo más barato.';
      case 'repair':
        if (opt == 'fix') {
          _pay(p, 900 * f);
          return 'Reparas la vivienda.';
        }
        p.homeValue *= 0.95;
        return 'La vivienda se deprecia un 5%.';
      case 'tenant':
        if (opt == 'wait') {
          p.cash -= p.rentals.first.rent * 3;
          _cover(p);
          return 'Pierdes 3 meses de arriendo.';
        }
        _pay(p, 300 * f);
        return 'Recuperas la propiedad con ayuda legal.';
      case 'baby':
        p.kids.add(0);
        p.kidsBorn++;
        p.happy += 6;
        p.story.add('A los ${p.age} llega un bebé inesperado.');
        return '¡Bienvenido/a!';
      case 'breakup':
        if (opt == 'therapy') {
          _pay(p, 300 * f);
          p.bond = min(100, p.bond + 25);
          return 'La terapia ayuda: se reconcilian.';
        }
        if (p.married) {
          final lost = (p.savings + p.invest) * 0.25;
          p.savings *= 0.75;
          p.invest *= 0.75;
          _pay(p, 600 * f);
          p.story.add('A los ${p.age} te separas: el divorcio cuesta ${vMoney(lost + 600 * f)}.');
        } else {
          p.story.add('A los ${p.age} terminas tu relación.');
        }
        p.partner = false;
        p.married = false;
        p.partnerWorks = false;
        p.bond = 0;
        p.happy -= 12;
        return 'Se separan: tu ánimo cae.';
      case 'burnout':
        if (opt == 'rest') {
          _pay(p, 400 * f);
          p.happy += 15;
          p.health = min(100, p.health + 3);
          return 'Descansas y recuperas energía.';
        }
        p.health = max(0, p.health - 8);
        p.happy -= 3;
        return 'Sigues adelante a costa de tu salud.';
      case 'course':
        if (opt == 'accept') {
          p.trainedNext = true;
          return 'Te capacitas gratis: más posibilidades de ascenso.';
        }
        return 'No lo aprovechas.';
      case 'robbery':
        _pay(p, 300 * f);
        p.happy -= 3;
        return 'Pierdes ${vMoney(300 * f)}.';
      case 'wedding':
        if (opt == 'go') {
          _pay(p, 150 * f);
          p.happy += 3;
          return 'Gastas ${vMoney(150 * f)} y la pasas muy bien.';
        }
        p.happy -= 1;
        return 'Te excusas.';
      case 'sale':
        if (opt == 'buy') {
          _pay(p, 400 * f);
          p.happy += 4;
          return 'Compras cosas que no necesitabas.';
        }
        return 'Resistes la tentación.';
    }
    return '';
  }

  // ------------------------------------------------------------------
  // Flujo de la partida
  // ------------------------------------------------------------------
  String apply(String cmd) {
    String err = '';
    if (over) return 'La partida terminó';
    final p = me;
    if (cmd.startsWith('a:')) {
      if (phase != 'plan') return 'No es momento de decidir';
      err = _act(p, cmd.substring(2));
    } else if (cmd == 'end') {
      if (phase != 'plan') return 'Ya terminaste el año';
      _simulateYear(p);
      p.pending = p.done && p.freedomAge != null ? null : (p.age >= vEndAge ? null : _draw(p));
      phase = 'report';
    } else if (cmd.startsWith('e:')) {
      final ev = p.pending;
      if (phase != 'report' || ev == null) return 'No hay evento';
      final opt = cmd.substring(2);
      if (!ev.opts.any((o) => o.id == opt)) return 'Opción inválida';
      final res = _resolve(p, ev, opt);
      p.report = [...p.report, '${ev.title}: $res'];
      p.story.add('A los ${p.age}: ${ev.title.replaceAll(RegExp(r'^[^A-Za-zÁÉÍÓÚ¡]+'), '')} → $res');
      p.pending = null;
    } else if (cmd == 'next') {
      if (phase != 'report' || p.pending != null) return 'Falta decidir el evento';
      _advance();
    } else {
      return 'Comando desconocido';
    }
    if (err.isEmpty) journal.add(cmd);
    if (err.isEmpty && cmd == 'next') runBots();
    return err;
  }

  void _advance() {
    phase = 'plan';
    for (var i = 0; i < ps.length; i++) {
      cur++;
      if (cur >= ps.length) {
        cur = 0;
        year++;
      }
      if (!me.done) return;
    }
    over = true;
  }

  List<int> standings() {
    final idx = List<int>.generate(ps.length, (i) => i);
    idx.sort((a, b) {
      final fa = ps[a].freedomAge, fb = ps[b].freedomAge;
      if (fa != null && fb == null) return -1;
      if (fb != null && fa == null) return 1;
      if (fa != null && fb != null && fa - ps[a].startAge != fb - ps[b].startAge) {
        return (fa - ps[a].startAge).compareTo(fb - ps[b].startAge);
      }
      return netWorth(ps[b]).compareTo(netWorth(ps[a]));
    });
    return idx;
  }

  // ------------------------------------------------------------------
  // Jugadores controlados por la PC
  // ------------------------------------------------------------------
  void runBots() {
    if (_replaying) return;
    var guard = 0;
    while (!over && me.bot && guard++ < 200) {
      if (phase == 'plan') {
        _botPlan();
        apply('end');
      } else {
        final ev = me.pending;
        if (ev != null) apply('e:${_botChoose(me, ev)}');
        apply('next');
        return; // apply('next') ya vuelve a llamar a runBots
      }
    }
  }

  void _botPlan() {
    final p = me;
    final f = pf(p);
    final st = p.style;
    void a(String id) => apply('a:$id');
    bool can(String id) => actions(p).any((x) => x.id == id && x.ok);

    if (p.age == p.startAge && p.edu == 0 && p.age < 26) {
      if (st == 'equilibrado' && can('study_uni')) a('study_uni');
      if (st == 'ahorrador' && can('study_tec')) a('study_tec');
    }
    if (st != 'arriesgado' && !p.insHealth && p.age >= 24 && can('ins_on')) a('ins_on');
    var want = st == 'ahorrador' ? 0 : (st == 'arriesgado' ? 2 : 1);
    if (badDebt(p) || p.studyLeft > 0) want = 0;
    if (p.life != want && can('life:$want')) a('life:$want');
    final moveAge = st == 'ahorrador' ? 29 : 25;
    if (!p.ownsHome && p.housing == 'padres' && p.age >= moveAge && !p.partner && can('house:cuarto')) a('house:cuarto');
    if (st != 'arriesgado' && p.age.isEven && p.studyLeft == 0 && can('train')) a('train');
    // pareja
    if (!p.partner && p.age >= 24 && p.age <= 36 && can('date')) a('date');
    if (p.partner) {
      if (p.housing == 'padres' && !p.ownsHome && can('house:cuarto')) a('house:cuarto');
      if (p.bond < 60 && can('date')) a('date');
      if (!p.married && p.bond >= 60 && p.age >= 27 && can('wedding_civil')) a('wedding_civil');
      if (p.kids.isEmpty && p.kidsBorn == 0 && p.married && p.age >= 29 && st == 'equilibrado' && can('kid')) a('kid');
    }
    if (st == 'equilibrado' && p.age % 3 == 0 && p.cash > 2500 * f && can('vacation')) a('vacation');
    if (p.age % 3 == 0 && can('checkup')) a('checkup');
    // deudas
    if (debt(p) > 1 && p.cash > 1) a('pay:all');
    final exp = expenseMonth(p) + loanPayments(p);
    final buffer = exp * (st == 'arriesgado' ? 1.5 : 3);
    // negocio y propiedades
    if (st == 'arriesgado') {
      if (p.bizCap == 0 && p.age >= 22 && p.cash > buffer + 1500 * f && can('biz_start')) a('biz_start');
      if (p.bizCap > 0 && p.cash > buffer + 1000 * f && can('biz_inv')) a('biz_inv');
      if (p.bizCap >= 4000 * f && can('biz_mgr')) a('biz_mgr');
    }
    final homeAge = st == 'ahorrador' ? 32 : (st == 'equilibrado' ? 30 : 28);
    if (!p.ownsHome && p.age >= homeAge && p.age <= 48 && !badDebt(p) && p.studyLeft == 0) {
      final c = actions(p).where((x) => x.id == 'buy:depto' && !x.why.startsWith('La cuota')).toList();
      if (c.isNotEmpty && liquid(p) >= c.first.cost + buffer) {
        _raise(p, c.first.cost.toDouble() + 1);
        a('buy:depto');
      }
    }
    if (st != 'ahorrador' && p.age >= 28 && p.age <= 48 && !badDebt(p) && p.rentals.length < 3 && p.studyLeft == 0) {
      for (final t in ['depto', 'cuarto']) {
        final c = actions(p).where((x) => x.id == 'buy_r:$t' && !x.why.startsWith('La cuota')).toList();
        if (c.isNotEmpty && liquid(p) >= c.first.cost + buffer * 1.5) {
          _raise(p, c.first.cost.toDouble() + 1);
          a('buy_r:$t');
          break;
        }
      }
    }
    // ahorro e inversión
    final surplus = p.cash - buffer;
    if (surplus > 1) {
      final emergency = exp * 6;
      final toSav = p.savings < emergency ? min(surplus, emergency - p.savings) : (st == 'ahorrador' ? surplus * 0.4 : 0.0);
      if (toSav > 1) apply('a:mv:cash:sav:${toSav.floor()}');
      final rest = p.cash - buffer;
      if (rest > 1) apply('a:mv:cash:inv:${rest.floor()}');
    }
  }

  void _raise(VPlayer p, double amt) {
    var need = amt - p.cash;
    if (need <= 0) return;
    final s = min(need, p.savings);
    if (s > 0) apply('a:mv:sav:cash:${s.ceil()}');
    need = amt - p.cash;
    if (need > 0) {
      final i = min(need, p.invest);
      if (i > 0) apply('a:mv:inv:cash:${i.ceil()}');
    }
  }

  String _botChoose(VPlayer p, VEvent ev) {
    final st = p.style;
    final f = pf(p);
    switch (ev.id) {
      case 'illness':
        return liquid(p) > 1500 * f || p.insHealth ? 'priv' : 'pub';
      case 'layoff':
        return liquid(p) > exp3(p) ? 'search' : 'gig';
      case 'carfix':
        return 'fix';
      case 'phone':
        return st == 'arriesgado' ? 'pro' : 'cheap';
      case 'bonus':
        return 'invest';
      case 'offer':
        return st == 'arriesgado' ? 'accept' : 'stay';
      case 'friend':
        return st == 'arriesgado' ? 'invest' : 'no';
      case 'crypto':
        return st == 'arriesgado' ? 'yolo' : 'no';
      case 'scam':
        return 'ignore';
      case 'family':
        return 'half';
      case 'tv':
        return st == 'arriesgado' ? 'credit' : 'skip';
      case 'inherit':
        return badDebt(p) ? 'debts' : 'invest';
      case 'rent_hike':
        return 'accept';
      case 'repair':
        return 'fix';
      case 'tenant':
        return 'evict';
      case 'breakup':
        return 'therapy';
      case 'burnout':
        return 'rest';
      case 'course':
        return 'accept';
      case 'wedding':
        return st == 'ahorrador' ? 'skip' : 'go';
      case 'sale':
        return st == 'arriesgado' ? 'buy' : 'skip';
    }
    return ev.opts.first.id;
  }

  double exp3(VPlayer p) => (expenseMonth(p) + loanPayments(p)) * 3;

  // ------------------------------------------------------------------
  // Guardado
  // ------------------------------------------------------------------
  Map<String, dynamic> toJson() => {
        'seed': seed,
        'players': [for (final s in setups) s.toJson()],
        'journal': journal,
      };

  static VGame fromJson(Map<String, dynamic> j) {
    final setups = [for (final x in (j['players'] as List)) VSetup.fromJson(Map<String, dynamic>.from(x as Map))];
    final g = VGame(j['seed'] as int, setups, replay: true);
    for (final c in (j['journal'] as List)) {
      g.apply(c as String);
    }
    g._replaying = false;
    g.runBots();
    return g;
  }

  bool _replaying = false;
}

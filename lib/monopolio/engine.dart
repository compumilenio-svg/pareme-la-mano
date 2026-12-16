// Motor de "Dueños de Ecuador": juego clásico de comprar, rentar y arruinar a los rivales.
// Determinista (Random(seed)) y con diario de comandos para guardar/reanudar.
import 'dart:math';

const int mStartCash = 1500;
const int mGoPay = 200;
const int mJailFee = 50;
const int mHousesTotal = 32;
const int mHotelsTotal = 12;

class MSq {
  final String name, short, emoji, kind, group;
  final int price, hc;
  final List<int> rent;
  final int tax;
  const MSq(this.name, this.short, this.emoji, this.kind,
      {this.price = 0, this.group = '', this.rent = const [], this.hc = 0, this.tax = 0});
}

/// 40 casillas, mecánica clásica con lugares de Ecuador.
const List<MSq> mSquares = [
  MSq('Salida', 'SALIDA', '🏁', 'go'),
  MSq('Barrio Las Peñas', 'Las Peñas', '🏘️', 'prop', price: 60, group: 'marron', rent: [2, 10, 30, 90, 160, 250], hc: 50),
  MSq('Comunidad', 'Comunidad', '🤝', 'chest'),
  MSq('Mercado Central', 'Mercado', '🧺', 'prop', price: 60, group: 'marron', rent: [4, 20, 60, 180, 320, 450], hc: 50),
  MSq('Impuesto a la renta (SRI)', 'SRI \$200', '🧾', 'tax', tax: 200),
  MSq('Terminal Quitumbe', 'T. Quitumbe', '🚌', 'trans', price: 200, group: 'trans'),
  MSq('Latacunga', 'Latacunga', '🌋', 'prop', price: 100, group: 'celeste', rent: [6, 30, 90, 270, 400, 550], hc: 50),
  MSq('Suerte', 'Suerte', '🍀', 'chance'),
  MSq('Ambato', 'Ambato', '🌸', 'prop', price: 100, group: 'celeste', rent: [6, 30, 90, 270, 400, 550], hc: 50),
  MSq('Riobamba', 'Riobamba', '🚂', 'prop', price: 120, group: 'celeste', rent: [8, 40, 100, 300, 450, 600], hc: 50),
  MSq('Cárcel (de visita)', 'Cárcel', '⛓️', 'jail'),
  MSq('Cuenca', 'Cuenca', '⛪', 'prop', price: 140, group: 'rosa', rent: [10, 50, 150, 450, 625, 750], hc: 100),
  MSq('Empresa Eléctrica', 'Eléctrica', '💡', 'util', price: 150, group: 'util'),
  MSq('Loja', 'Loja', '🎶', 'prop', price: 140, group: 'rosa', rent: [10, 50, 150, 450, 625, 750], hc: 100),
  MSq('Ibarra', 'Ibarra', '🍦', 'prop', price: 160, group: 'rosa', rent: [12, 60, 180, 500, 700, 900], hc: 100),
  MSq('Terminal Guayaquil', 'T. Guayaquil', '🚌', 'trans', price: 200, group: 'trans'),
  MSq('Manta', 'Manta', '🐟', 'prop', price: 180, group: 'naranja', rent: [14, 70, 200, 550, 750, 950], hc: 100),
  MSq('Comunidad', 'Comunidad', '🤝', 'chest'),
  MSq('Salinas', 'Salinas', '🏖️', 'prop', price: 180, group: 'naranja', rent: [14, 70, 200, 550, 750, 950], hc: 100),
  MSq('Montañita', 'Montañita', '🏄', 'prop', price: 200, group: 'naranja', rent: [16, 80, 220, 600, 800, 1000], hc: 100),
  MSq('Descanso (parqueadero gratis)', 'Descanso', '🅿️', 'park'),
  MSq('Baños de Agua Santa', 'Baños', '♨️', 'prop', price: 220, group: 'rojo', rent: [18, 90, 250, 700, 875, 1050], hc: 150),
  MSq('Suerte', 'Suerte', '🍀', 'chance'),
  MSq('Tena', 'Tena', '🌿', 'prop', price: 220, group: 'rojo', rent: [18, 90, 250, 700, 875, 1050], hc: 150),
  MSq('Puyo', 'Puyo', '🦜', 'prop', price: 240, group: 'rojo', rent: [20, 100, 300, 750, 925, 1100], hc: 150),
  MSq('Aeropuerto Quito', 'Aerop. Quito', '✈️', 'trans', price: 200, group: 'trans'),
  MSq('Mindo', 'Mindo', '🦋', 'prop', price: 260, group: 'amarillo', rent: [22, 110, 330, 800, 975, 1150], hc: 150),
  MSq('Otavalo', 'Otavalo', '🧶', 'prop', price: 260, group: 'amarillo', rent: [22, 110, 330, 800, 975, 1150], hc: 150),
  MSq('Empresa de Agua', 'Agua', '🚰', 'util', price: 150, group: 'util'),
  MSq('Cotopaxi', 'Cotopaxi', '🏔️', 'prop', price: 280, group: 'amarillo', rent: [24, 120, 360, 850, 1025, 1200], hc: 150),
  MSq('¡Ve a la cárcel!', 'A la cárcel', '👮', 'gojail'),
  MSq('Mitad del Mundo', 'Mitad Mundo', '🌎', 'prop', price: 300, group: 'verde', rent: [26, 130, 390, 900, 1100, 1275], hc: 200),
  MSq('Isla de la Plata', 'I. de la Plata', '🐦', 'prop', price: 300, group: 'verde', rent: [26, 130, 390, 900, 1100, 1275], hc: 200),
  MSq('Comunidad', 'Comunidad', '🤝', 'chest'),
  MSq('Malecón 2000', 'Malecón', '🌉', 'prop', price: 320, group: 'verde', rent: [28, 150, 450, 1000, 1200, 1400], hc: 200),
  MSq('Tren Crucero', 'Tren', '🚆', 'trans', price: 200, group: 'trans'),
  MSq('Suerte', 'Suerte', '🍀', 'chance'),
  MSq('Isla Santa Cruz', 'Santa Cruz', '🐢', 'prop', price: 350, group: 'azul', rent: [35, 175, 500, 1100, 1300, 1500], hc: 200),
  MSq('Impuesto al lujo (IVA)', 'IVA \$100', '💎', 'tax', tax: 100),
  MSq('Isla Isabela', 'Isabela', '🦎', 'prop', price: 400, group: 'azul', rent: [50, 200, 600, 1400, 1700, 2000], hc: 200),
];

const Map<String, String> mGroupNames = {
  'marron': 'Marrón',
  'celeste': 'Celeste',
  'rosa': 'Rosa',
  'naranja': 'Naranja',
  'rojo': 'Rojo',
  'amarillo': 'Amarillo',
  'verde': 'Verde',
  'azul': 'Azul',
  'trans': 'Transportes',
  'util': 'Servicios',
};

List<int> mGroup(String g) => [for (var i = 0; i < mSquares.length; i++) if (mSquares[i].group == g) i];

class MCard {
  final String text, kind;
  final int a, b;
  const MCard(this.text, this.kind, [this.a = 0, this.b = 0]);
}

const List<MCard> mSuerte = [
  MCard('Avanza a la SALIDA y cobra \$200.', 'goto', 0),
  MCard('Avanza a Cuenca. Si pasas por la Salida, cobra \$200.', 'goto', 11),
  MCard('Avanza a Montañita. Si pasas por la Salida, cobra \$200.', 'goto', 19),
  MCard('Avanza al transporte más cercano: si tiene dueño, paga el doble de la renta.', 'nearTrans'),
  MCard('Avanza al servicio más cercano: si tiene dueño, paga 10 veces lo que marquen los dados.', 'nearUtil'),
  MCard('El banco te paga dividendos de \$50.', 'collect', 50),
  MCard('Sal gratis de la cárcel. Conserva esta carta.', 'jailfree'),
  MCard('Retrocede 3 casillas.', 'back', 3),
  MCard('¡Ve directo a la cárcel! No pasas por la Salida.', 'jail'),
  MCard('Reparaciones en tus propiedades: \$25 por casa y \$100 por hotel.', 'repairs', 25, 100),
  MCard('Multa de tránsito: paga \$15.', 'pay', 15),
  MCard('Viaja al Terminal Quitumbe. Si pasas por la Salida, cobra \$200.', 'goto', 5),
  MCard('Avanza a Isla Isabela.', 'goto', 39),
  MCard('Eres el presidente de la junta: paga \$50 a cada jugador.', 'payEach', 50),
  MCard('Tu inversión rinde frutos: cobra \$150.', 'collect', 150),
  MCard('Ganas un concurso de cocina: cobra \$100.', 'collect', 100),
];

const List<MCard> mComunidad = [
  MCard('Avanza a la SALIDA y cobra \$200.', 'goto', 0),
  MCard('Error del banco a tu favor: cobra \$200.', 'collect', 200),
  MCard('Honorarios médicos: paga \$50.', 'pay', 50),
  MCard('Vendes acciones: cobra \$50.', 'collect', 50),
  MCard('Sal gratis de la cárcel. Conserva esta carta.', 'jailfree'),
  MCard('¡Ve directo a la cárcel! No pasas por la Salida.', 'jail'),
  MCard('Fondo de vacaciones: cobra \$100.', 'collect', 100),
  MCard('Devolución del SRI: cobra \$20.', 'collect', 20),
  MCard('Es tu cumpleaños: cada jugador te paga \$10.', 'collectEach', 10),
  MCard('Vence tu seguro de vida: cobra \$100.', 'collect', 100),
  MCard('Gastos del hospital: paga \$100.', 'pay', 100),
  MCard('Matrícula escolar: paga \$50.', 'pay', 50),
  MCard('Cobras \$25 por servicios de consultoría.', 'collect', 25),
  MCard('Arreglo de calles: paga \$40 por casa y \$115 por hotel.', 'repairs', 40, 115),
  MCard('Ganas el segundo premio de un concurso: cobra \$10.', 'collect', 10),
  MCard('Heredas \$100.', 'collect', 100),
];

class MSetup {
  final String name, token, style;
  final bool bot;
  const MSetup(this.name, this.token, {this.bot = false, this.style = 'equilibrado'});
  Map<String, dynamic> toJson() => {'n': name, 't': token, 'b': bot, 's': style};
  static MSetup fromJson(Map<String, dynamic> j) =>
      MSetup(j['n'] as String, j['t'] as String, bot: j['b'] as bool, style: j['s'] as String);
}

class MPlayer {
  final String name, token, style;
  final bool bot;
  MPlayer(this.name, this.token, this.bot, this.style);
  int cash = mStartCash;
  int pos = 0;
  bool inJail = false;
  int jailTries = 0;
  int cards = 0; // cartas de "sal gratis de la cárcel"
  bool alive = true;
  int rentPaid = 0, rentGot = 0;
}

class MGame {
  final int seed;
  final List<MSetup> setups;
  final int maxRounds; // 0 = hasta que quede uno
  late final Random rng;
  final List<MPlayer> ps = [];
  final Map<int, int> owner = {};
  final Map<int, int> houses = {}; // 0..4 casas, 5 hotel
  final Set<int> mort = {};
  int cur = 0;
  int round = 1;
  String phase = 'pre'; // pre | buy | post | over
  List<int> dice = [1, 1];
  bool lastDouble = false;
  bool forcedEnd = false;
  int doubles = 0;
  int housesLeft = mHousesTotal;
  int hotelsLeft = mHotelsTotal;
  final List<String> log = [];
  final List<int> eliminated = [];
  int? winner;
  bool over = false;
  final List<String> journal = [];
  late final List<int> _suerteDeck, _comunidadDeck;
  int _si = 0, _ci = 0;
  int _suerteHeld = 0, _comunidadHeld = 0;
  bool _replaying = false;

  MGame(this.seed, this.setups, {this.maxRounds = 0}) {
    rng = Random(seed);
    for (final s in setups) {
      ps.add(MPlayer(s.name, s.token, s.bot, s.style));
    }
    _suerteDeck = List<int>.generate(mSuerte.length, (i) => i)..shuffle(rng);
    _comunidadDeck = List<int>.generate(mComunidad.length, (i) => i)..shuffle(rng);
    _say('¡Empieza la partida! Todos tienen ${_m(mStartCash)}.');
  }

  MPlayer get me => ps[cur];

  String _m(int n) => '\$$n';

  void _say(String s) {
    log.add(s);
    if (log.length > 60) log.removeAt(0);
  }

  // ------------------------------------------------------------------
  // Consultas
  // ------------------------------------------------------------------
  int houseOf(int sq) => houses[sq] ?? 0;

  int countOwned(int pi, String group) => mGroup(group).where((i) => owner[i] == pi).length;

  bool ownsGroup(int pi, String group) => mGroup(group).every((i) => owner[i] == pi);

  int rentOf(int sq, int diceSum) {
    final s = mSquares[sq];
    final o = owner[sq];
    if (o == null || mort.contains(sq)) return 0;
    if (s.kind == 'trans') return 25 * (1 << (countOwned(o, 'trans') - 1));
    if (s.kind == 'util') return diceSum * (countOwned(o, 'util') == 2 ? 10 : 4);
    final h = houseOf(sq);
    if (h == 0) return s.rent[0] * (ownsGroup(o, s.group) ? 2 : 1);
    return s.rent[h];
  }

  int netWorth(int pi) {
    final p = ps[pi];
    var v = p.cash;
    for (final e in owner.entries) {
      if (e.value != pi) continue;
      final s = mSquares[e.key];
      v += mort.contains(e.key) ? s.price ~/ 2 : s.price;
      v += houseOf(e.key) * s.hc;
    }
    return v;
  }

  List<int> propsOf(int pi) => [for (final e in owner.entries) if (e.value == pi) e.key]..sort();

  bool _groupHasMort(String g) => mGroup(g).any(mort.contains);

  bool canBuild(int pi, int sq) {
    final s = mSquares[sq];
    final p = ps[pi];
    if (s.kind != 'prop' || owner[sq] != pi || !ownsGroup(pi, s.group) || _groupHasMort(s.group)) return false;
    final h = houseOf(sq);
    if (h >= 5 || p.cash < s.hc) return false;
    final minH = mGroup(s.group).map(houseOf).reduce(min);
    if (h != minH) return false;
    return h < 4 ? housesLeft > 0 : hotelsLeft > 0;
  }

  bool canSell(int pi, int sq) {
    final s = mSquares[sq];
    if (s.kind != 'prop' || owner[sq] != pi) return false;
    final h = houseOf(sq);
    if (h == 0) return false;
    final maxH = mGroup(s.group).map(houseOf).reduce(max);
    if (h != maxH) return false;
    return h < 5 || housesLeft >= 4;
  }

  bool canMortgage(int pi, int sq) {
    final s = mSquares[sq];
    if (owner[sq] != pi || mort.contains(sq)) return false;
    if (s.kind != 'prop' && s.kind != 'trans' && s.kind != 'util') return false;
    if (s.kind == 'prop' && mGroup(s.group).any((i) => houseOf(i) > 0)) return false;
    return true;
  }

  int unmortgageCost(int sq) => (mSquares[sq].price ~/ 2 * 1.1).ceil();

  bool canUnmortgage(int pi, int sq) => owner[sq] == pi && mort.contains(sq) && ps[pi].cash >= unmortgageCost(sq);

  // ------------------------------------------------------------------
  // Dinero
  // ------------------------------------------------------------------
  void _give(int pi, int amt) => ps[pi].cash += amt;

  /// Cobra a un jugador; si no le alcanza, vende casas e hipoteca automáticamente; si aún no, quiebra.
  void _charge(int pi, int amt, int? to, String why) {
    final p = ps[pi];
    if (p.cash < amt) _raise(pi, amt);
    if (p.cash >= amt) {
      p.cash -= amt;
      if (to != null) ps[to].cash += amt;
      return;
    }
    _bankrupt(pi, to, why);
  }

  void _raise(int pi, int need) {
    final p = ps[pi];
    var guard = 0;
    while (p.cash < need && guard++ < 200) {
      final mortgageable = propsOf(pi).where((s) => canMortgage(pi, s)).toList()
        ..sort((a, b) => mSquares[a].price.compareTo(mSquares[b].price));
      if (mortgageable.isNotEmpty) {
        final s = mortgageable.first;
        mort.add(s);
        p.cash += mSquares[s].price ~/ 2;
        _say('🏦 ${p.name} hipoteca ${mSquares[s].name} por ${_m(mSquares[s].price ~/ 2)} para poder pagar.');
        continue;
      }
      final sellable = propsOf(pi).where((s) => canSell(pi, s)).toList()
        ..sort((a, b) => houseOf(b).compareTo(houseOf(a)));
      if (sellable.isNotEmpty) {
        _sell(pi, sellable.first, auto: true);
        continue;
      }
      // hotel que no puede venderse por falta de casas: se vende por partes
      final stuck = propsOf(pi).where((s) => houseOf(s) == 5).toList();
      if (stuck.isNotEmpty) {
        final s = stuck.first;
        houses[s] = 0;
        hotelsLeft++;
        p.cash += mSquares[s].hc * 5 ~/ 2;
        _say('🏨 ${p.name} vende el hotel de ${mSquares[s].name} al banco.');
        continue;
      }
      break;
    }
  }

  void _sell(int pi, int sq, {bool auto = false}) {
    final p = ps[pi];
    final s = mSquares[sq];
    final h = houseOf(sq);
    if (h == 5) {
      hotelsLeft++;
      housesLeft -= 4;
      houses[sq] = 4;
    } else {
      housesLeft++;
      houses[sq] = h - 1;
    }
    p.cash += s.hc ~/ 2;
    _say('🏠 ${p.name} vende ${h == 5 ? 'el hotel' : 'una casa'} de ${s.name} por ${_m(s.hc ~/ 2)}${auto ? ' para poder pagar' : ''}.');
  }

  void _bankrupt(int pi, int? to, String why) {
    final p = ps[pi];
    p.alive = false;
    eliminated.add(pi);
    _say('💥 ¡${p.name} quiebra${to != null ? ' y todo pasa a ${ps[to].name}' : ' y todo vuelve al banco'}! ($why)');
    if (to != null) ps[to].cash += p.cash;
    p.cash = 0;
    for (final sq in propsOf(pi)) {
      if (to != null) {
        owner[sq] = to;
      } else {
        owner.remove(sq);
        mort.remove(sq);
      }
      final h = houseOf(sq);
      if (h > 0) {
        if (h == 5) {
          hotelsLeft++;
        } else {
          housesLeft += h;
        }
        houses[sq] = 0;
      }
    }
    if (to != null) {
      ps[to].cards += p.cards;
    } else {
      for (var k = 0; k < p.cards; k++) {
        _returnCard();
      }
    }
    p.cards = 0;
    final alive = [for (var i = 0; i < ps.length; i++) if (ps[i].alive) i];
    if (alive.length <= 1) {
      over = true;
      phase = 'over';
      winner = alive.isEmpty ? null : alive.first;
      if (winner != null) _say('🏆 ¡${ps[winner!].name} gana la partida!');
    }
  }

  // ------------------------------------------------------------------
  // Movimiento y casillas
  // ------------------------------------------------------------------
  void _moveTo(int pi, int target, {bool collect = true}) {
    final p = ps[pi];
    if (collect && target < p.pos) {
      _give(pi, mGoPay);
      _say('🏁 ${p.name} pasa por la Salida y cobra ${_m(mGoPay)}.');
    }
    p.pos = target;
  }

  void _goJail(int pi, String why) {
    final p = ps[pi];
    p.pos = 10;
    p.inJail = true;
    p.jailTries = 0;
    doubles = 0;
    forcedEnd = true;
    _say('⛓️ ${p.name} va a la cárcel ($why).');
  }

  void _land(int pi, {int rentMult = 1, int? diceOverride}) {
    final p = ps[pi];
    final s = mSquares[p.pos];
    switch (s.kind) {
      case 'go':
        _say('🏁 ${p.name} cae en la Salida.');
        break;
      case 'prop':
      case 'trans':
      case 'util':
        final o = owner[p.pos];
        if (o == null) {
          if (p.cash >= s.price) {
            phase = 'buy';
            _say('${s.emoji} ${p.name} cae en ${s.name} (${_m(s.price)}), que está libre.');
          } else {
            _say('${s.emoji} ${p.name} cae en ${s.name} (${_m(s.price)}) pero no le alcanza el dinero.');
          }
        } else if (o != pi) {
          if (mort.contains(p.pos)) {
            _say('${s.emoji} ${p.name} cae en ${s.name}, que está hipotecada: no paga renta.');
          } else {
            final sum = diceOverride ?? (dice[0] + dice[1]);
            final r = rentOf(p.pos, sum) * rentMult;
            _say('${s.emoji} ${p.name} cae en ${s.name} de ${ps[o].name} y paga ${_m(r)} de renta.');
            final before = ps[pi].alive;
            _charge(pi, r, o, 'renta de ${s.name}');
            if (before && ps[pi].alive) {
              ps[pi].rentPaid += r;
              ps[o].rentGot += r;
            }
          }
        } else {
          _say('${s.emoji} ${p.name} cae en su propia propiedad: ${s.name}.');
        }
        break;
      case 'tax':
        _say('${s.emoji} ${p.name} paga ${_m(s.tax)} de ${s.name.toLowerCase()}.');
        _charge(pi, s.tax, null, s.name);
        break;
      case 'chance':
        _drawCard(pi, true);
        break;
      case 'chest':
        _drawCard(pi, false);
        break;
      case 'jail':
        _say('⛓️ ${p.name} visita la cárcel.');
        break;
      case 'park':
        _say('🅿️ ${p.name} descansa en el parqueadero gratis.');
        break;
      case 'gojail':
        _goJail(pi, 'cayó en "¡Ve a la cárcel!"');
        break;
    }
  }

  void _drawCard(int pi, bool suerte) {
    final p = ps[pi];
    final deck = suerte ? _suerteDeck : _comunidadDeck;
    final cards = suerte ? mSuerte : mComunidad;
    var c = cards[deck[0]];
    var guard = 0;
    while (true) {
      final i = suerte ? _si++ : _ci++;
      c = cards[deck[i % deck.length]];
      final out = (suerte ? _suerteHeld : _comunidadHeld) > 0;
      if (c.kind == 'jailfree' && out && guard++ < 40) continue;
      break;
    }
    _say('${suerte ? '🍀 Suerte' : '🤝 Comunidad'}: ${c.text}');
    switch (c.kind) {
      case 'goto':
        _moveTo(pi, c.a);
        _land(pi);
        break;
      case 'nearTrans':
        var t = p.pos;
        do {
          t = (t + 1) % 40;
        } while (mSquares[t].kind != 'trans');
        _moveTo(pi, t);
        _landMult(pi, 2);
        break;
      case 'nearUtil':
        var t = p.pos;
        do {
          t = (t + 1) % 40;
        } while (mSquares[t].kind != 'util');
        _moveTo(pi, t);
        final o = owner[t];
        if (o != null && o != pi && !mort.contains(t)) {
          final r = (dice[0] + dice[1]) * 10;
          _say('${mSquares[t].emoji} ${p.name} paga ${_m(r)} a ${ps[o].name} (10 veces los dados).');
          _charge(pi, r, o, 'servicio');
        } else {
          _land(pi);
        }
        break;
      case 'back':
        p.pos = (p.pos - c.a + 40) % 40;
        _land(pi);
        break;
      case 'jail':
        _goJail(pi, 'por una carta');
        break;
      case 'jailfree':
        p.cards++;
        if (suerte) {
          _suerteHeld++;
        } else {
          _comunidadHeld++;
        }
        break;
      case 'collect':
        _give(pi, c.a);
        break;
      case 'pay':
        _charge(pi, c.a, null, 'carta');
        break;
      case 'payEach':
        for (var j = 0; j < ps.length; j++) {
          if (j == pi || !ps[j].alive || !p.alive) continue;
          _charge(pi, c.a, j, 'carta');
        }
        break;
      case 'collectEach':
        for (var j = 0; j < ps.length; j++) {
          if (j == pi || !ps[j].alive) continue;
          _charge(j, c.a, pi, 'carta');
          if (over) return;
        }
        break;
      case 'repairs':
        var tot = 0;
        for (final sq in propsOf(pi)) {
          final h = houseOf(sq);
          tot += h == 5 ? c.b : h * c.a;
        }
        if (tot > 0) {
          _say('🔧 ${p.name} paga ${_m(tot)} en reparaciones.');
          _charge(pi, tot, null, 'reparaciones');
        }
        break;
    }
  }

  void _returnCard() {
    if (_suerteHeld > 0) {
      _suerteHeld--;
    } else if (_comunidadHeld > 0) {
      _comunidadHeld--;
    }
  }

  void _landMult(int pi, int mult) {
    final p = ps[pi];
    final o = owner[p.pos];
    if (o != null && o != pi && !mort.contains(p.pos)) {
      final r = rentOf(p.pos, dice[0] + dice[1]) * mult;
      _say('${mSquares[p.pos].emoji} ${p.name} paga ${_m(r)} (el doble) a ${ps[o].name}.');
      _charge(pi, r, o, 'renta');
    } else {
      _land(pi);
    }
  }

  // ------------------------------------------------------------------
  // Comandos
  // ------------------------------------------------------------------
  String apply(String cmd) {
    if (over) return 'La partida terminó';
    final pi = cur;
    final p = me;
    String err = '';
    if (cmd == 'roll') {
      if (phase != 'pre') return 'Ahora no puedes tirar los dados';
      _roll(pi);
    } else if (cmd == 'jailpay') {
      if (phase != 'pre' || !p.inJail) return 'No estás en la cárcel';
      if (p.cash < mJailFee) return 'No tienes ${_m(mJailFee)}';
      p.cash -= mJailFee;
      p.inJail = false;
      p.jailTries = 0;
      _say('⛓️ ${p.name} paga ${_m(mJailFee)} y sale de la cárcel.');
    } else if (cmd == 'jailcard') {
      if (phase != 'pre' || !p.inJail || p.cards == 0) return 'No tienes carta de salida';
      p.cards--;
      _returnCard();
      p.inJail = false;
      p.jailTries = 0;
      _say('🎫 ${p.name} usa su carta y sale de la cárcel.');
    } else if (cmd == 'buy') {
      if (phase != 'buy') return 'No hay nada que comprar';
      final s = mSquares[p.pos];
      if (p.cash < s.price) return 'No te alcanza el dinero';
      p.cash -= s.price;
      owner[p.pos] = pi;
      _say('✅ ${p.name} compra ${s.name} por ${_m(s.price)}.');
      phase = 'post';
    } else if (cmd == 'skip') {
      if (phase != 'buy') return 'No hay nada que comprar';
      _say('🚫 ${p.name} decide no comprar ${mSquares[p.pos].name}.');
      phase = 'post';
    } else if (cmd == 'end') {
      if (phase != 'post') return 'Aún no puedes terminar el turno';
      _endTurn();
    } else if (cmd.startsWith('b:') || cmd.startsWith('s:') || cmd.startsWith('m:') || cmd.startsWith('u:')) {
      if (phase != 'pre' && phase != 'post') return 'Ahora no puedes administrar propiedades';
      final sq = int.tryParse(cmd.substring(2));
      if (sq == null || sq < 0 || sq >= 40) return 'Casilla inválida';
      final s = mSquares[sq];
      switch (cmd[0]) {
        case 'b':
          if (!canBuild(pi, sq)) return 'No puedes construir ahí (necesitas todo el color, sin hipotecas, construir parejo y tener dinero)';
          p.cash -= s.hc;
          if (houseOf(sq) == 4) {
            houses[sq] = 5;
            housesLeft += 4;
            hotelsLeft--;
            _say('🏨 ${p.name} construye un hotel en ${s.name} (${_m(s.hc)}).');
          } else {
            houses[sq] = houseOf(sq) + 1;
            housesLeft--;
            _say('🏠 ${p.name} construye una casa en ${s.name} (${_m(s.hc)}).');
          }
          break;
        case 's':
          if (!canSell(pi, sq)) return 'No puedes vender ahí (se vende parejo)';
          _sell(pi, sq);
          break;
        case 'm':
          if (!canMortgage(pi, sq)) return 'No puedes hipotecar eso (vende antes las casas del color)';
          mort.add(sq);
          p.cash += s.price ~/ 2;
          _say('🏦 ${p.name} hipoteca ${s.name} y recibe ${_m(s.price ~/ 2)}.');
          break;
        case 'u':
          if (!canUnmortgage(pi, sq)) return 'No puedes deshipotecar (te falta dinero)';
          p.cash -= unmortgageCost(sq);
          mort.remove(sq);
          _say('🏦 ${p.name} paga ${_m(unmortgageCost(sq))} y recupera ${s.name}.');
          break;
      }
    } else {
      return 'Comando desconocido';
    }
    if (err.isEmpty) journal.add(cmd);
    if (!over && !me.alive) _nextPlayer();
    return err;
  }

  void _roll(int pi) {
    final p = ps[pi];
    dice = [rng.nextInt(6) + 1, rng.nextInt(6) + 1];
    final dbl = dice[0] == dice[1];
    final sum = dice[0] + dice[1];
    lastDouble = false;
    forcedEnd = false;
    _say('🎲 ${p.name} saca ${dice[0]} y ${dice[1]}${dbl ? ' (¡dobles!)' : ''}.');
    if (p.inJail) {
      if (dbl) {
        p.inJail = false;
        p.jailTries = 0;
        _say('⛓️ ¡Dobles! ${p.name} sale de la cárcel.');
      } else {
        p.jailTries++;
        if (p.jailTries >= 3) {
          _say('⛓️ Tercer intento: ${p.name} paga ${_m(mJailFee)} y sale.');
          _charge(pi, mJailFee, null, 'multa de cárcel');
          if (!p.alive) {
            phase = 'post';
            return;
          }
          p.inJail = false;
          p.jailTries = 0;
        } else {
          _say('⛓️ ${p.name} sigue en la cárcel (intento ${p.jailTries} de 3).');
          phase = 'post';
          forcedEnd = true;
          return;
        }
      }
      // al salir de la cárcel con dobles no hay turno extra
      _moveBy(pi, sum);
      lastDouble = false;
      return;
    }
    if (dbl) {
      doubles++;
      if (doubles >= 3) {
        _goJail(pi, 'tres dobles seguidos');
        phase = 'post';
        return;
      }
      lastDouble = true;
    } else {
      doubles = 0;
    }
    _moveBy(pi, sum);
  }

  void _moveBy(int pi, int sum) {
    final p = ps[pi];
    final target = (p.pos + sum) % 40;
    _moveTo(pi, target);
    phase = 'post';
    _land(pi);
    if (over) return;
    if (!p.alive) phase = 'post';
  }

  void _endTurn() {
    final p = me;
    if (lastDouble && p.alive && !p.inJail && !forcedEnd) {
      phase = 'pre';
      lastDouble = false;
      _say('🎲 ${p.name} tira de nuevo por sacar dobles.');
      return;
    }
    _nextPlayer();
  }

  void _nextPlayer() {
    doubles = 0;
    lastDouble = false;
    forcedEnd = false;
    var guard = 0;
    do {
      final n = (cur + 1) % ps.length;
      if (n <= cur) round++;
      cur = n;
      guard++;
    } while (!ps[cur].alive && guard < 20);
    if (round > (maxRounds > 0 ? maxRounds : 250)) {
      _finishByRounds();
      return;
    }
    phase = 'pre';
  }

  void _finishByRounds() {
    over = true;
    phase = 'over';
    final alive = [for (var i = 0; i < ps.length; i++) if (ps[i].alive) i];
    alive.sort((a, b) => netWorth(b).compareTo(netWorth(a)));
    winner = alive.isEmpty ? null : alive.first;
    _say('⏱️ Se acabaron las rondas: gana ${ps[winner!].name} con el mayor patrimonio (${_m(netWorth(winner!))}).');
  }

  /// Clasificación final: vivos por patrimonio, luego eliminados del último al primero.
  List<int> standings() {
    final alive = [for (var i = 0; i < ps.length; i++) if (ps[i].alive) i];
    alive.sort((a, b) => netWorth(b).compareTo(netWorth(a)));
    return [...alive, ...eliminated.reversed];
  }

  // ------------------------------------------------------------------
  // Robots
  // ------------------------------------------------------------------
  int _reserve(MPlayer p) => p.style == 'agresivo' ? 80 : (p.style == 'prudente' ? 400 : 200);

  /// Siguiente comando del jugador actual si es un robot (o null).
  String? botCommand() {
    if (over || !me.bot) return null;
    final p = me;
    final pi = cur;
    switch (phase) {
      case 'pre':
        if (p.inJail) {
          if (p.cards > 0) return 'jailcard';
          if (p.cash >= mJailFee + 250 && round < 40) return 'jailpay';
        }
        return 'roll';
      case 'buy':
        final s = mSquares[p.pos];
        final after = p.cash - s.price;
        var completes = false;
        if (s.kind == 'prop') {
          final grp = mGroup(s.group);
          completes = grp.every((i) => i == p.pos || owner[i] == pi);
        }
        final threshold = p.style == 'agresivo' ? 0 : (p.style == 'prudente' ? 250 : 100);
        return (completes || after >= threshold) ? 'buy' : 'skip';
      case 'post':
        final res = _reserve(p);
        // deshipotecar si sobra dinero
        for (final sq in propsOf(pi)) {
          if (mort.contains(sq) && p.cash - unmortgageCost(sq) >= res + 100) return 'u:$sq';
        }
        // construir en lo más caro primero
        final cand = [for (final sq in propsOf(pi)) if (canBuild(pi, sq) && p.cash - mSquares[sq].hc >= res) sq];
        if (cand.isNotEmpty) {
          cand.sort((a, b) {
            final h = houseOf(a).compareTo(houseOf(b));
            return h != 0 ? h : mSquares[b].price.compareTo(mSquares[a].price);
          });
          return 'b:${cand.first}';
        }
        return 'end';
    }
    return null;
  }

  /// Juega todos los turnos de robots hasta que le toque a una persona (o termine la partida).
  void runBots({int maxSteps = 100000}) {
    var n = 0;
    while (!over && me.bot && n++ < maxSteps) {
      final c = botCommand();
      if (c == null) break;
      final e = apply(c);
      if (e.isNotEmpty) {
        // comando inválido del robot: pasa de turno para no atascarse
        if (phase == 'buy') {
          apply('skip');
        } else if (phase == 'post') {
          apply('end');
        } else {
          apply('roll');
        }
      }
    }
  }

  // ------------------------------------------------------------------
  // Guardado
  // ------------------------------------------------------------------
  Map<String, dynamic> toJson() => {
        'seed': seed,
        'players': [for (final s in setups) s.toJson()],
        'rounds': maxRounds,
        'journal': journal,
      };

  static MGame fromJson(Map<String, dynamic> j) {
    final setups = [for (final x in (j['players'] as List)) MSetup.fromJson(Map<String, dynamic>.from(x as Map))];
    final g = MGame(j['seed'] as int, setups, maxRounds: (j['rounds'] as int?) ?? 0);
    for (final c in (j['journal'] as List)) {
      g.apply(c as String);
    }
    return g;
  }
}

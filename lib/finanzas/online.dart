// Imperio de Negocios en línea: cada jugador con su celular.
//
// Todos los celulares crean el mismo juego (misma semilla y jugadores) y se pasan,
// turno a turno, la lista de acciones de cada jugador. Como el motor es determinista,
// todos ven exactamente lo mismo. Si alguien se sale, al volver repite todo y queda al día.
import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../game_service.dart';
import 'engine.dart';

String _cleanName(Object? n) {
  var s = (n as String? ?? '').replaceAll(RegExp(r'[|<>]'), ' ').trim();
  if (s.length > 14) s = s.substring(0, 14);
  return s.isEmpty ? 'Jugador' : s;
}

class FinanzasOnline {
  static const botNames = ['Ana', 'Beto'];
  static const botStyles = ['ahorrador', 'arriesgado'];

  static Future<String> create(String name, int size, int bots, bool coop, int months) async {
    svc.name = name;
    String code;
    do {
      code = svc.newCode();
    } while ((await svc.roomRef(code).get()).exists);
    await svc.roomRef(code).set({
      'game': 'finanzas',
      'hostId': svc.uid,
      'status': 'lobby',
      'size': size,
      'bots': bots,
      'coop': coop,
      'months': months,
      'players': [
        {'uid': svc.uid, 'name': _cleanName(name)}
      ],
      'turnN': 0,
      'turns': <Object>[],
      'createdAt': nowMs(),
    });
    return code;
  }

  /// null si todo bien, o un mensaje de error.
  static Future<String?> join(String code, String name) async {
    code = cleanCode(code);
    svc.name = name;
    final ref = svc.roomRef(code);
    String? err;
    await svc.db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data()!['game'] != 'finanzas') {
        err = 'No existe una sala de Imperio de Negocios con ese código.';
        return;
      }
      final d = snap.data()!;
      final list = List<Map<String, dynamic>>.from(
          (d['players'] as List).map((e) => Map<String, dynamic>.from(e as Map)));
      if (list.any((p) => p['uid'] == svc.uid)) return; // reingreso
      if (d['status'] != 'lobby') {
        err = 'La partida ya comenzó.';
        return;
      }
      final size = (d['size'] as num).toInt();
      if (list.length >= size) {
        err = 'La sala está llena.';
        return;
      }
      list.add({'uid': svc.uid, 'name': _cleanName(name)});
      tx.update(ref, {'players': list});
    });
    return err;
  }

  static Future<void> start(String code) async {
    final ref = svc.roomRef(code);
    await svc.db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data();
      if (d == null || d['hostId'] != svc.uid || d['status'] != 'lobby') return;
      if ((d['players'] as List).length != (d['size'] as num).toInt()) return;
      tx.update(ref, {'status': 'playing', 'seed': Random().nextInt(1 << 30), 'turnN': 0, 'turns': <Object>[]});
    });
  }

  /// Envía el turno completo de un jugador. false si otro turno se adelantó.
  static Future<bool> sendTurn(String code, int expectedN, int slot, List<String> acts) async {
    final ref = svc.roomRef(code);
    var ok = false;
    await svc.db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data();
      if (d == null) return;
      if ((d['turnN'] as num?)?.toInt() != expectedN) return;
      final turns = List<Object?>.from((d['turns'] as List?) ?? const []);
      turns.add({'n': expectedN, 's': slot, 'a': acts});
      tx.update(ref, {'turns': turns, 'turnN': expectedN + 1});
      ok = true;
    });
    return ok;
  }
}

/// Estado de la partida en línea de este celular.
class OnlineCtl extends ChangeNotifier {
  final String code;
  OnlineCtl(this.code);

  Map<String, dynamic>? room;
  Finanzas? g;
  int applied = 0;
  int mySlot = -1;
  String? error;
  bool _busy = false;
  Map<String, dynamic>? _pending;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  bool _disposed = false;

  void start() {
    _sub = svc.roomStream(code).listen(_onRoom, onError: (Object e) {
      error = 'Sin conexión: $e';
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }

  bool get isHost => room?['hostId'] == svc.uid;
  String get status => (room?['status'] as String?) ?? 'lobby';
  int get size => (room?['size'] as num?)?.toInt() ?? 2;
  List<Map<String, dynamic>> get humans => ((room?['players'] as List?) ?? const [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  void _onRoom(DocumentSnapshot<Map<String, dynamic>> snap) {
    final d = snap.data();
    if (d == null) {
      error = 'La sala ya no existe.';
      _notify();
      return;
    }
    if (_busy) {
      _pending = d;
      return;
    }
    _process(d);
  }

  void _build(Map<String, dynamic> d) {
    final hs = humans;
    final bots = (d['bots'] as num?)?.toInt() ?? 0;
    final players = <Player>[
      for (final h in hs) Player(_cleanName(h['name'])),
      for (var i = 0; i < bots && i < 2; i++)
        Player(FinanzasOnline.botNames[i], bot: true, style: FinanzasOnline.botStyles[i]),
    ];
    final gg = Finanzas(players,
        length: (d['months'] as num).toInt(),
        coop: d['coop'] == true,
        seed: (d['seed'] as num).toInt());
    gg.runBots();
    g = gg;
    applied = 0;
  }

  void _process(Map<String, dynamic> d) {
    room = d;
    mySlot = humans.indexWhere((p) => p['uid'] == svc.uid);
    if (d['status'] == 'playing' && d['seed'] != null) {
      if (g == null) _build(d);
      final turns = (d['turns'] as List?) ?? const [];
      // Si ya hice acciones y mi turno fue saltado por el anfitrión, rehago todo.
      if (applied < turns.length && g!.journal.isNotEmpty) {
        final t = Map<String, dynamic>.from(turns[applied] as Map);
        if ((t['s'] as num).toInt() == mySlot) _build(d);
      }
      while (applied < turns.length) {
        final gg = g!;
        if (gg.over) break;
        final t = Map<String, dynamic>.from(turns[applied] as Map);
        if ((t['s'] as num).toInt() != gg.cur) {
          error = 'La partida se desincronizó. Sal y vuelve a entrar con el código.';
          break;
        }
        for (final a in List<String>.from(t['a'] as List)) {
          gg.apply(a);
        }
        gg.journal.clear();
        gg.endTurn();
        gg.runBots();
        applied++;
      }
    }
    _notify();
  }

  /// Envía mi turno y lo cierra aquí. Devuelve si se resolvió el mes, o null si falló.
  Future<bool?> sendMyTurn() async {
    final gg = g;
    if (gg == null) return null;
    _busy = true;
    bool? result;
    try {
      final ok = await FinanzasOnline.sendTurn(code, applied, mySlot, List<String>.from(gg.journal));
      if (!ok) {
        // Alguien se adelantó (por ejemplo, el anfitrión saltó mi turno): rehacer desde la sala.
        g = null;
        applied = 0;
        result = null;
      } else {
        gg.journal.clear();
        final r1 = gg.endTurn();
        final r2 = gg.runBots();
        applied++;
        result = r1 || r2;
      }
    } catch (e) {
      error = 'No se pudo enviar tu turno: $e';
      result = null;
    } finally {
      _busy = false;
      final p = _pending ?? (g == null ? room : null);
      _pending = null;
      if (p != null) {
        _process(p);
      } else {
        _notify();
      }
    }
    return result;
  }

  /// El anfitrión salta el turno de un jugador que no responde.
  Future<void> skipTurn() async {
    final gg = g;
    if (gg == null || !isHost) return;
    try {
      await FinanzasOnline.sendTurn(code, applied, gg.cur, const []);
    } catch (e) {
      error = 'No se pudo saltar el turno: $e';
      _notify();
    }
  }
}

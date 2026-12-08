// Pantallas del billar: menú, jugadores locales, sala en línea y la mesa.
import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../game_service.dart';
import '../sfx.dart';
import 'art.dart';
import 'engine.dart';

// ======================================================================
// Jugador y perfil guardado
// ======================================================================

class BPlayer {
  String name;
  int avatar;
  int cue;
  String uid;
  BPlayer({this.name = '', this.avatar = 2, this.cue = 0, this.uid = ''});

  CueModel get model => cueModels[cue.clamp(0, cueModels.length - 1)];

  Map<String, dynamic> toMap() => {'uid': uid, 'name': name, 'av': avatar, 'cue': cue};

  static BPlayer fromMap(Map<String, dynamic> m) {
    var name = (m['name'] as String?) ?? '';
    if (name.length > 20) name = name.substring(0, 20);
    return BPlayer(
      name: name,
      avatar: ((m['av'] as num?)?.toInt() ?? 2).clamp(0, avatarEmoji.length - 1),
      cue: ((m['cue'] as num?)?.toInt() ?? 0).clamp(0, cueModels.length - 1),
      uid: (m['uid'] as String?) ?? '',
    );
  }
}

class BillarProfile {
  static Future<BPlayer> load() async {
    final p = BPlayer();
    try {
      final sp = await SharedPreferences.getInstance();
      p.name = sp.getString('billar_name') ?? '';
      p.avatar = (sp.getInt('billar_avatar') ?? 2).clamp(0, avatarEmoji.length - 1);
      p.cue = (sp.getInt('billar_cue') ?? 0).clamp(0, cueModels.length - 1);
    } catch (_) {}
    return p;
  }

  static Future<void> save(BPlayer p) async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('billar_name', p.name);
      await sp.setInt('billar_avatar', p.avatar);
      await sp.setInt('billar_cue', p.cue);
    } catch (_) {}
  }
}

// ======================================================================
// Servicio en línea (Firestore)
// ======================================================================

class BillarOnline {
  static Future<String> create(BPlayer me, int mode, int size, int rails) async {
    svc.name = me.name;
    me.uid = svc.uid;
    String code;
    do {
      code = svc.newCode();
    } while ((await svc.roomRef(code).get()).exists);
    await svc.roomRef(code).set({
      'game': 'billar',
      'hostId': svc.uid,
      'status': 'lobby',
      'mode': mode,
      'size': size,
      'rails': rails,
      'players': [me.toMap()],
      'shotN': 0,
      'state': null,
      'last': null,
      'createdAt': nowMs(),
    });
    return code;
  }

  /// null si todo bien, o un mensaje de error.
  static Future<String?> join(String code, BPlayer me) async {
    code = cleanCode(code);
    svc.name = me.name;
    me.uid = svc.uid;
    final ref = svc.roomRef(code);
    String? err;
    await svc.db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data()!['game'] != 'billar') {
        err = 'No existe una sala de Billar con ese código.';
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
      list.add(me.toMap());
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
      final size = (d['size'] as num).toInt();
      if ((d['players'] as List).length != size) return;
      final g = BillarGame.create((d['mode'] as num).toInt(), size, Random().nextInt(1 << 30),
          rails: (d['rails'] as num?)?.toInt() ?? 3);
      tx.update(ref, {
        'status': 'playing',
        'state': g.toMap(),
        'shotN': 0,
        'last': null,
      });
    });
  }

  static Future<bool> sendShot(String code, int expectedN, int slot, ShotParams p,
      Map<String, dynamic> state, bool over) async {
    final ref = svc.roomRef(code);
    var ok = false;
    await svc.db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data();
      if (d == null) return;
      if ((d['shotN'] as num?)?.toInt() != expectedN) return;
      final cur = d['state'];
      if (cur is Map && (cur['t'] as num?)?.toInt() != slot) return;
      tx.update(ref, {
        'state': state,
        'shotN': expectedN + 1,
        'last': {'slot': slot, 'p': p.toMap()},
        'status': over ? 'finished' : 'playing',
      });
      ok = true;
    });
    return ok;
  }
}

// ======================================================================
// Editor de jugador: nombre, avatar y taco
// ======================================================================

class _PlayerEditor extends StatefulWidget {
  final BPlayer p;
  final String label;
  final VoidCallback onChanged;
  const _PlayerEditor({required this.p, required this.label, required this.onChanged});

  @override
  State<_PlayerEditor> createState() => _PlayerEditorState();
}

class _PlayerEditorState extends State<_PlayerEditor> {
  late final TextEditingController ctrl;

  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: widget.p.name);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final t = Theme.of(context).textTheme;
    final cm = p.model;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.label, style: t.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            inputFormatters: [LengthLimitingTextInputFormatter(20)],
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
            onChanged: (v) {
              p.name = v.trim();
              widget.onChanged();
            },
          ),
          const SizedBox(height: 10),
          const Text('Avatar'),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < avatarEmoji.length; i++)
              GestureDetector(
                onTap: () {
                  setState(() => p.avatar = i);
                  widget.onChanged();
                },
                child: SizedBox(
                  width: 64,
                  child: Column(children: [
                    AvatarBadge(avatar: i, size: 46, selected: p.avatar == i),
                    const SizedBox(height: 2),
                    Text(avatarNames[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: p.avatar == i ? FontWeight.bold : FontWeight.normal)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 10),
          const Text('Modelo de taco'),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < cueModels.length; i++)
              GestureDetector(
                onTap: () {
                  setState(() => p.cue = i);
                  widget.onChanged();
                },
                child: Column(children: [
                  CuePreview(model: i, selected: p.cue == i, width: 120),
                  Text(cueModels[i].name,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: p.cue == i ? FontWeight.bold : FontWeight.normal)),
                ]),
              ),
          ]),
          const SizedBox(height: 4),
          Text(
              '${cm.name}: potencia ${(cm.power * 100).round()}% · control del efecto '
              '${(cm.control * 100).round()}% · mira ${cm.guide <= 1.0 ? "normal" : (cm.guide < 1.4 ? "larga" : "muy larga")}',
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
      ),
    );
  }
}

// ======================================================================
// Menú
// ======================================================================

class BillarMenuPage extends StatefulWidget {
  const BillarMenuPage({super.key});

  @override
  State<BillarMenuPage> createState() => _BillarMenuPageState();
}

class _BillarMenuPageState extends State<BillarMenuPage> {
  BPlayer me = BPlayer();
  bool loaded = false;
  int mode = modeB8;
  int size = 2;
  int rails = 3;
  final codeCtrl = TextEditingController();
  String? error;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    BillarProfile.load().then((p) {
      if (!mounted) return;
      setState(() {
        me = p;
        loaded = true;
      });
    });
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  bool _needName() {
    if (me.name.trim().isEmpty) {
      setState(() => error = 'Escribe tu nombre.');
      return true;
    }
    return false;
  }

  Future<void> _create() async {
    if (_needName()) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await BillarProfile.save(me);
      final code = await BillarOnline.create(me, mode, size, rails);
      _open(BillarMatchPage.online(code));
    } catch (e) {
      setState(() => error = 'No se pudo crear la sala: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _join() async {
    if (_needName()) return;
    final code = cleanCode(codeCtrl.text);
    if (code.length != 5) {
      setState(() => error = 'El código tiene 5 caracteres.');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await BillarProfile.save(me);
      final err = await BillarOnline.join(code, me);
      if (err != null) {
        setState(() => error = err);
      } else {
        _open(BillarMatchPage.online(code));
      }
    } catch (e) {
      setState(() => error = 'No se pudo entrar: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Billar')),
      body: SafeArea(
        child: !loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Juego', style: t.titleLarge),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    for (var i = 0; i < modeNames.length; i++)
                      ChoiceChip(
                        label: Text(modeNames[i]),
                        selected: mode == i,
                        onSelected: (_) => setState(() => mode = i),
                      ),
                  ]),
                  const SizedBox(height: 6),
                  Text(modeInfo[mode], style: const TextStyle(color: Colors.black54)),
                  if (mode == modeCar) ...[
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('Libre (a 10)')),
                        ButtonSegment(value: 3, label: Text('Tres bandas (a 5)')),
                      ],
                      selected: {rails},
                      onSelectionChanged: (s) => setState(() => rails = s.first),
                    ),
                    const SizedBox(height: 4),
                    Text(
                        rails == 0
                            ? 'Libre: basta tocar las otras dos bolas con la tuya.'
                            : 'Tres bandas: tu bola debe tocar 3 bandas antes de tocar la segunda bola.',
                        style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                  const SizedBox(height: 16),
                  Text('Jugadores y equipos', style: t.titleLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 2, label: Text('1 contra 1')),
                      ButtonSegment(value: 4, label: Text('2 contra 2')),
                    ],
                    selected: {size},
                    onSelectionChanged: (s) => setState(() => size = s.first),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                      'En 2 contra 2 los turnos alternan: A1, B1, A2, B2. Cada equipo suma como uno solo.',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 12),
                  _PlayerEditor(p: me, label: 'Mi jugador', onChanged: () {}),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () async {
                      if (_needName()) return;
                      await BillarProfile.save(me);
                      if (!mounted) return;
                      _open(BillarLocalSetupPage(mode: mode, size: size, first: me, rails: rails));
                    },
                    icon: const Icon(Icons.phone_android),
                    label: const Text('Jugar en este celular'),
                  ),
                  const Divider(height: 36),
                  Text('En línea', style: t.titleLarge),
                  const SizedBox(height: 4),
                  Text('Quien crea la sala es el jugador A1 y elige el juego ($size jugadores).'),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: loading ? null : _create,
                    icon: const Icon(Icons.add),
                    label: const Text('Crear sala'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 5,
                    decoration: const InputDecoration(
                        labelText: 'Código de sala', border: OutlineInputBorder()),
                  ),
                  OutlinedButton.icon(
                    onPressed: loading ? null : _join,
                    icon: const Icon(Icons.login),
                    label: const Text('Unirme a una sala'),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(error!, style: const TextStyle(color: Colors.red)),
                    ),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
      ),
    );
  }
}

// ======================================================================
// Jugadores en el mismo celular
// ======================================================================

class BillarLocalSetupPage extends StatefulWidget {
  final int mode;
  final int size;
  final BPlayer first;
  final int rails;
  const BillarLocalSetupPage(
      {super.key,
      required this.mode,
      required this.size,
      required this.first,
      required this.rails});

  @override
  State<BillarLocalSetupPage> createState() => _BillarLocalSetupPageState();
}

class _BillarLocalSetupPageState extends State<BillarLocalSetupPage> {
  late final List<BPlayer> players;

  @override
  void initState() {
    super.initState();
    final f = widget.first;
    players = [BPlayer(name: f.name, avatar: f.avatar, cue: f.cue)];
    const defAv = [3, 0, 1, 4];
    for (var i = 1; i < widget.size; i++) {
      players.add(BPlayer(name: 'Jugador ${i + 1}', avatar: defAv[i % defAv.length], cue: i % cueModels.length));
    }
  }

  String _label(int i) {
    final team = i % 2 == 0 ? 'A' : 'B';
    final n = i ~/ 2 + 1;
    return 'Jugador ${i + 1} · equipo $team$n';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${modeNames[widget.mode]} · en este celular')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Cada jugador elige su nombre, avatar y taco. Se juegan los turnos pasándose el celular.'),
            const SizedBox(height: 8),
            for (var i = 0; i < players.length; i++)
              _PlayerEditor(p: players[i], label: _label(i), onChanged: () {}),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                for (var i = 0; i < players.length; i++) {
                  if (players[i].name.trim().isEmpty) players[i].name = 'Jugador ${i + 1}';
                }
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => BillarMatchPage.local(widget.mode, players, widget.rails)));
              },
              icon: const Icon(Icons.sports_bar),
              label: const Text('¡A jugar!'),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Partida
// ======================================================================

class BillarMatchPage extends StatefulWidget {
  final bool online;
  final int gameMode;
  final List<BPlayer> players;
  final String? code;
  final int rails;
  const BillarMatchPage._(this.online, this.gameMode, this.players, this.code, this.rails,
      {super.key});

  factory BillarMatchPage.local(int mode, List<BPlayer> players, int rails) =>
      BillarMatchPage._(false, mode, players, null, rails);
  factory BillarMatchPage.online(String code) =>
      BillarMatchPage._(true, 0, const [], code, 3);

  @override
  State<BillarMatchPage> createState() => _BillarMatchPageState();
}

class _BillarMatchPageState extends State<BillarMatchPage> with SingleTickerProviderStateMixin {
  BillarGame? g;
  List<BPlayer> players = [];
  int gameMode = 0;
  int size = 2;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  double angle = 0;
  double power = 0.5;
  double sx = 0, sy = 0;
  bool dragCue = false;
  bool animating = false;
  bool remoteAnim = false;
  ShotParams? _myParams;
  Map<String, dynamic>? room;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? sub;
  int appliedN = 0;
  String banner = '';
  Timer? _bannerTimer;
  bool endShown = false;
  int _evHits = 0, _evRails = 0, _evPockets = 0;
  DateTime _lastHitSnd = DateTime.fromMillisecondsSinceEpoch(0);

  bool get online => widget.online;
  String get code => widget.code ?? '';

  int get mySlot {
    if (!online) return g?.turn ?? 0;
    for (var i = 0; i < players.length; i++) {
      if (players[i].uid == svc.uid) return i;
    }
    return -1;
  }

  bool get _myTurn {
    final gg = g;
    if (gg == null || gg.over || animating) return false;
    if (!online) return true;
    if (room == null || room!['status'] != 'playing') return false;
    return mySlot == gg.turn;
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]).catchError((Object _) {});
    if (online) {
      sub = svc.roomStream(code).listen(_onRoom);
    } else {
      players = widget.players;
      gameMode = widget.gameMode;
      size = players.length;
      g = BillarGame.create(gameMode, size, Random().nextInt(1 << 30), rails: widget.rails);
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values).catchError((Object _) {});
    sub?.cancel();
    _repeatTimer?.cancel();
    _ticker?.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------- en línea

  void _onRoom(DocumentSnapshot<Map<String, dynamic>> snap) {
    if (!snap.exists || !mounted) return;
    final d = snap.data()!;
    room = d;
    players = [
      for (final p in (d['players'] as List)) BPlayer.fromMap(Map<String, dynamic>.from(p as Map))
    ];
    gameMode = ((d['mode'] as num?)?.toInt() ?? 0).clamp(0, 2);
    size = (d['size'] as num?)?.toInt() ?? 2;
    final state = d['state'];
    final shotN = (d['shotN'] as num?)?.toInt() ?? 0;
    if (state is Map) {
      final gg = g;
      if (gg == null) {
        g = BillarGame.fromMap(Map<String, dynamic>.from(state));
        appliedN = shotN;
        _afterShot(silent: true);
      } else if (shotN > appliedN && !animating) {
        final last = d['last'];
        final slotLast = last is Map ? ((last['slot'] as num?)?.toInt() ?? -1) : -1;
        if (shotN == appliedN + 1 && last is Map && slotLast != mySlot && !gg.shotActive) {
          final p = ShotParams.fromMap(Map<String, dynamic>.from(last['p'] as Map));
          _evHits = _evRails = _evPockets = 0;
          gg.begin(p);
          animating = true;
          remoteAnim = true;
          _startTicker();
        } else {
          g = BillarGame.fromMap(Map<String, dynamic>.from(state));
          appliedN = shotN;
          _afterShot(silent: true);
        }
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _sendMyShot(ShotParams p) async {
    final gg = g;
    if (gg == null) return;
    final expected = appliedN;
    final slot = mySlot;
    appliedN = expected + 1;
    try {
      final ok = await BillarOnline.sendShot(code, expected, slot, p, gg.toMap(), gg.over);
      if (!ok) {
        final s = await svc.roomRef(code).get(const GetOptions(source: Source.server));
        final st = s.data()?['state'];
        if (mounted && st is Map) {
          g = BillarGame.fromMap(Map<String, dynamic>.from(st));
          appliedN = (s.data()!['shotN'] as num?)?.toInt() ?? appliedN;
          setState(() {});
        }
      }
    } catch (_) {
      // sin conexión: se vuelve a sincronizar con la próxima actualización
    }
  }

  // ----------------------------------------------------------- animación

  void _startTicker() {
    _ticker ??= createTicker(_tick);
    if (!_ticker!.isActive) {
      _last = Duration.zero;
      _ticker!.start();
    }
  }

  void _tick(Duration d) {
    final gg = g;
    if (gg == null || !animating) return;
    final dt = _last == Duration.zero ? 0.0 : ((d - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = d;
    final rest = gg.advance(dt * 1.25);
    _sounds(gg);
    if (rest) {
      _finishAnim();
    }
    if (mounted) setState(() {});
  }

  void _sounds(BillarGame gg) {
    final now = DateTime.now();
    if (gg.ev.hits > _evHits || gg.ev.rails > _evRails) {
      if (now.difference(_lastHitSnd).inMilliseconds > 70) {
        _lastHitSnd = now;
        Sfx.play('tick');
      }
    }
    if (gg.ev.pockets > _evPockets) Sfx.play('pop');
    _evHits = gg.ev.hits;
    _evRails = gg.ev.rails;
    _evPockets = gg.ev.pockets;
  }

  void _finishAnim() {
    animating = false;
    _ticker?.stop();
    final gg = g;
    if (gg == null) return;
    if (remoteAnim) {
      remoteAnim = false;
      final st = room?['state'];
      if (st is Map) {
        g = BillarGame.fromMap(Map<String, dynamic>.from(st));
        appliedN = (room!['shotN'] as num?)?.toInt() ?? appliedN;
      } else {
        gg.resolve();
      }
    } else {
      gg.resolve();
      final p = _myParams;
      if (online && p != null) _sendMyShot(p);
    }
    _afterShot();
  }

  void _afterShot({bool silent = false}) {
    final gg = g;
    if (gg == null) return;
    if (!silent && gg.msg.isNotEmpty) {
      final who = (gg.turn < players.length && !gg.over) ? ' Turno de ${players[gg.turn].name}.' : '';
      _setBanner('${gg.msg}$who');
    } else if (!silent && !gg.over && gg.turn < players.length) {
      _setBanner('Turno de ${players[gg.turn].name}.');
    }
    if (gg.over && !endShown) {
      endShown = true;
      Sfx.play('win');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showEnd();
      });
    }
  }

  void _setBanner(String m) {
    banner = m;
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => banner = '');
    });
  }

  void _showEnd() {
    final gg = g;
    if (gg == null) return;
    final names = <String>[];
    for (var i = 0; i < players.length; i++) {
      if (i % 2 == gg.winner) names.add(players[i].name);
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('¡Ganó el equipo ${gg.winner == 0 ? "A" : "B"}! 🏆'),
        content: Text('${names.join(" y ")}\n${gg.msg}'),
        actions: [
          if (!online)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  endShown = false;
                  g = BillarGame.create(gameMode, size, Random().nextInt(1 << 30),
                      rails: gg.carRails);
                  banner = '';
                });
              },
              child: const Text('Revancha'),
            ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Salir'),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- tiro

  void _shoot() {
    final gg = g;
    if (gg == null || !_myTurn) return;
    final cm = players[gg.turn].model;
    final p = ShotParams(
      angle: angle,
      power: power,
      sx: sx,
      sy: sy,
      cx: gg.inHand ? gg.cue.x : null,
      cy: gg.inHand ? gg.cue.y : null,
      powMul: cm.power,
      ctrlMul: cm.control,
    );
    _myParams = p;
    _evHits = _evRails = _evPockets = 0;
    gg.begin(p);
    animating = true;
    remoteAnim = false;
    Sfx.play('click');
    _startTicker();
    setState(() {});
  }

  void _aimTo(Offset t) {
    final gg = g;
    if (gg == null) return;
    final dx = t.dx - gg.cue.x, dy = t.dy - gg.cue.y;
    if (dx * dx + dy * dy < 4) return;
    angle = atan2(dy, dx);
  }

  void _panStart(Offset local, Size size) {
    final gg = g;
    if (gg == null || !_myTurn) return;
    final t = _lay(size).toTable(local);
    final dx = t.dx - gg.cue.x, dy = t.dy - gg.cue.y;
    dragCue = gg.inHand && dx * dx + dy * dy < (3.5 * bR) * (3.5 * bR);
    if (!dragCue) _aimTo(t);
    setState(() {});
  }

  void _panUpdate(Offset local, Size size) {
    final gg = g;
    if (gg == null || !_myTurn) return;
    final t = _lay(size).toTable(local);
    if (dragCue) {
      var x = t.dx, y = t.dy;
      if (gg.kitchenOnly && x > tW * 0.25) x = tW * 0.25;
      x = x.clamp(bR, tW - bR).toDouble();
      y = y.clamp(bR, tH - bR).toDouble();
      if (gg.isFree(x, y, ignore: 0)) {
        gg.cue
          ..x = x
          ..y = y;
      }
    } else {
      _aimTo(t);
    }
    setState(() {});
  }

  // ---------------------------------------------------------------- UI

  String _groupName(int gr) => gr < 0 ? 'abierta' : (gr == 0 ? 'lisas' : 'rayadas');

  String _status(BillarGame gg) {
    switch (gg.mode) {
      case modeB8:
        return 'A: ${_groupName(gg.groups[0])} · B: ${_groupName(gg.groups[1])}';
      case modeCar:
        return 'A (blanca) ${gg.scores[0]} · B (amarilla) ${gg.scores[1]} · meta ${gg.carTarget}'
            '${gg.carRails > 0 ? " · ${gg.carRails} bandas" : ""}';
      default:
        return 'A ${gg.scores[0]} · B ${gg.scores[1]} · baja: ${gg.lowestOnTable}';
    }
  }

  Widget _topBar(BillarGame? gg) {
    return Container(
      height: 46,
      color: const Color(0xFF1B1B1B),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(children: [
        IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop()),
        Text(modeNames[gameMode],
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Expanded(
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < players.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Container(
                  padding: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: gg != null && gg.turn == i && !gg.over
                        ? Colors.white24
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    AvatarBadge(
                        avatar: players[i].avatar,
                        size: 32,
                        ring: i % 2 == 0 ? teamAColor : teamBColor),
                    const SizedBox(width: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 90),
                      child: Text(players[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        if (gg != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(_status(gg),
                style: const TextStyle(color: Colors.amber, fontSize: 12)),
          ),
      ]),
    );
  }

  Widget _lobby() {
    final host = room != null && room!['hostId'] == svc.uid;
    final full = players.length == size;
    return Center(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Código de la sala', style: TextStyle(color: Colors.white70)),
          Text(code,
              style: const TextStyle(
                  color: Colors.amber, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 6)),
          const SizedBox(height: 8),
          Wrap(spacing: 14, children: [
            for (var i = 0; i < size; i++)
              Column(children: [
                if (i < players.length)
                  AvatarBadge(
                      avatar: players[i].avatar,
                      size: 52,
                      ring: i % 2 == 0 ? teamAColor : teamBColor)
                else
                  const SizedBox(width: 52, height: 52, child: Icon(Icons.hourglass_empty, color: Colors.white38)),
                Text(i < players.length ? players[i].name : 'Esperando…',
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
                Text('equipo ${i % 2 == 0 ? "A" : "B"}${i ~/ 2 + 1}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
              ]),
          ]),
          const SizedBox(height: 10),
          if (host)
            FilledButton(
              onPressed: full ? () => BillarOnline.start(code) : null,
              child: Text(full ? '¡Empezar!' : 'Faltan jugadores (${players.length}/$size)'),
            )
          else
            Text(full ? 'Esperando que el anfitrión empiece…' : 'Esperando jugadores (${players.length}/$size)',
                style: const TextStyle(color: Colors.white70)),
        ]),
      ),
    );
  }

  // ---- zoom con dos dedos ----
  double zoom = 1;
  Offset pan = Offset.zero;
  double _zoom0 = 1;
  Offset _pan0 = Offset.zero;
  Offset _focal0 = Offset.zero;
  bool _multi = false;

  TableLayout _lay(Size sz) =>
      TableLayout.of(sz, vertical: true, zoom: zoom, pan: pan);

  Offset _clampPan(Offset p, Size sz) {
    final mx = (zoom - 1) * sz.width / 2 + 40;
    final my = (zoom - 1) * sz.height / 2 + 40;
    return Offset(p.dx.clamp(-mx, mx).toDouble(), p.dy.clamp(-my, my).toDouble());
  }

  void _resetZoom() => setState(() {
        zoom = 1;
        pan = Offset.zero;
      });

  Widget _table(BillarGame gg) {
    final showAim = _myTurn && !gg.over;
    final cm = (gg.turn < players.length) ? players[gg.turn].model : cueModels[0];
    return LayoutBuilder(builder: (ctx, c) {
      final sz = Size(c.maxWidth, c.maxHeight);
      return ClipRect(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (d) {
            _multi = d.pointerCount >= 2;
            _zoom0 = zoom;
            _pan0 = pan;
            _focal0 = d.localFocalPoint;
            if (!_multi) _panStart(d.localFocalPoint, sz);
          },
          onScaleUpdate: (d) {
            if (d.pointerCount >= 2) {
              _multi = true;
              dragCue = false;
              setState(() {
                zoom = (_zoom0 * d.scale).clamp(1.0, 3.0).toDouble();
                pan = _clampPan(_pan0 + (d.localFocalPoint - _focal0), sz);
                if (zoom <= 1.001) pan = Offset.zero;
              });
            } else if (!_multi) {
              _panUpdate(d.localFocalPoint, sz);
            }
          },
          onScaleEnd: (_) => setState(() {
            dragCue = false;
            _multi = false;
          }),
          onTapDown: (d) {
            if (!_myTurn) return;
            _aimTo(_lay(sz).toTable(d.localPosition));
            setState(() {});
          },
          child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(
                painter: TablePainter(
                  g: gg,
                  showAim: showAim,
                  angle: angle,
                  power: power,
                  cueModel: cm.body,
                  guide: cm.guide,
                  zoom: zoom,
                  pan: pan,
                ),
              ),
            ),
            if (banner.isNotEmpty || (_myTurn && gg.inHand))
              Positioned(
                top: 4,
                left: 10,
                right: 10,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      banner.isNotEmpty
                          ? banner
                          : (gg.kitchenOnly
                              ? 'Arrastra la blanca (en la cocina) y apunta'
                              : 'Bola en mano: arrastra la blanca donde quieras'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 6,
              bottom: 6,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _zoomBtn(Icons.remove, () {
                  setState(() {
                    zoom = (zoom - 0.5).clamp(1.0, 3.0).toDouble();
                    pan = zoom <= 1.001 ? Offset.zero : _clampPan(pan, sz);
                  });
                }),
                const SizedBox(width: 6),
                _zoomBtn(Icons.add, () {
                  setState(() {
                    zoom = (zoom + 0.5).clamp(1.0, 3.0).toDouble();
                    pan = _clampPan(pan, sz);
                  });
                }),
                if (zoom > 1.001) ...[
                  const SizedBox(width: 6),
                  _zoomBtn(Icons.zoom_out_map, _resetZoom),
                ],
              ]),
            ),
          ]),
        ),
      );
    });
  }

  Widget _zoomBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(17)),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _controls(bool enabled) {
    final spinText = '${sy > 0.15 ? "arriba" : (sy < -0.15 ? "abajo" : "centro")}'
        '${sx > 0.15 ? " · der." : (sx < -0.15 ? " · izq." : "")}';
    return Container(
      color: const Color(0xFF1B1B1B),
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: IgnorePointer(
          ignoring: !enabled,
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Punto de golpe',
                  style: TextStyle(color: Colors.white70, fontSize: 10)),
              const SizedBox(height: 2),
              SpinPicker(
                sx: sx,
                sy: sy,
                size: 84,
                onChanged: (x, y) => setState(() {
                  sx = x;
                  sy = y;
                }),
              ),
              Text(spinText, style: const TextStyle(color: Colors.amber, fontSize: 10)),
            ]),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Fuerza ${(power * 100).round()}%',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Slider(
                  value: power,
                  min: 0.05,
                  max: 1,
                  activeColor: Colors.amber,
                  onChanged: (v) => setState(() => power = v),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _fineBtn(Icons.rotate_left, -0.003),
                  const Text('ajuste fino',
                      style: TextStyle(color: Colors.white38, fontSize: 10)),
                  _fineBtn(Icons.rotate_right, 0.003),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: _shoot,
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 22)),
              child: const Text('¡TIRAR!', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _fineBtn(IconData icon, double step) {
    return GestureDetector(
      onTap: () => setState(() => angle += step),
      onLongPressStart: (_) => _repeat(step),
      onLongPressEnd: (_) => _repeatTimer?.cancel(),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }

  Timer? _repeatTimer;
  void _repeat(double step) {
    _repeatTimer?.cancel();
    _repeatTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted) return;
      setState(() => angle += step);
    });
  }

  @override
  Widget build(BuildContext context) {
    final gg = g;
    return Scaffold(
      backgroundColor: const Color(0xFF101010),
      body: SafeArea(
        child: Column(children: [
          _topBar(gg),
          Expanded(
            child: gg != null ? _table(gg) : _lobby(),
          ),
          if (gg != null) _controls(_myTurn),
        ]),
      ),
    );
  }
}

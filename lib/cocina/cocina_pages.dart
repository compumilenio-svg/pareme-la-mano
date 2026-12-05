// Pantallas de "Cocina divertida": menú de recetas y la cocina interactiva.
import 'dart:math';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../music.dart';
import '../sfx.dart';
import 'catalog.dart';
import 'cocina_art.dart';
import 'engine.dart';
import 'model.dart';
import 'recipes.dart';

/// Estrellas ganadas por receta, guardadas en el dispositivo.
class CocinaSave {
  final Map<String, int> stars = {};

  static Future<CocinaSave> load() async {
    final s = CocinaSave();
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString('cocina_stars') ?? '';
      for (final part in raw.split(',')) {
        final kv = part.split(':');
        if (kv.length == 2) {
          final n = int.tryParse(kv[1]);
          if (n != null) s.stars[kv[0]] = n.clamp(0, 3);
        }
      }
    } catch (_) {}
    return s;
  }

  Future<void> record(String id, int n) async {
    if ((stars[id] ?? 0) >= n) return;
    stars[id] = n;
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('cocina_stars', stars.entries.map((e) => '${e.key}:${e.value}').join(','));
    } catch (_) {}
  }

  int get total => stars.values.fold(0, (a, b) => a + b);
}

// ======================================================================= MENÚ
class CocinaMenuPage extends StatefulWidget {
  const CocinaMenuPage({super.key});
  @override
  State<CocinaMenuPage> createState() => _CocinaMenuPageState();
}

class _CocinaMenuPageState extends State<CocinaMenuPage> {
  CocinaSave save = CocinaSave();
  Cat? filter;

  @override
  void initState() {
    super.initState();
    CocinaSave.load().then((s) {
      if (mounted) setState(() => save = s);
    });
  }

  Future<void> _open(Recipe r) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CocinaGamePage(recipe: r, save: save)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final list = [for (final r in kRecipes) if (filter == null || r.cat == filter) r];
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3E0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEF6C00),
        foregroundColor: Colors.white,
        title: Text('👩‍🍳 Cocina divertida  ·  ⭐ ${save.total}'),
        actions: const [MusicButton()],
      ),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('Todas (${kRecipes.length})'),
                  selected: filter == null,
                  onSelected: (_) => setState(() => filter = null),
                ),
              ),
              for (final c in Cat.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text('${catEmoji[c]} ${catNames[c]}'),
                    selected: filter == c,
                    onSelected: (_) => setState(() => filter = c),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 150, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.95),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final r = list[i];
              final st = save.stars[r.id] ?? 0;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _open(r),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: st == 3 ? const Color(0xFFFFB300) : const Color(0xFFFFCC80), width: 2),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(r.emoji, style: const TextStyle(fontSize: 38)),
                    const SizedBox(height: 4),
                    Text(r.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(List.generate(3, (k) => k < st ? '⭐' : '☆').join(),
                        style: const TextStyle(fontSize: 14)),
                    Text(['', 'Fácil', 'Medio', 'Difícil'][r.level.clamp(1, 3)],
                        style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ====================================================================== JUEGO
class CocinaGamePage extends StatefulWidget {
  final Recipe recipe;
  final CocinaSave save;
  const CocinaGamePage({super.key, required this.recipe, required this.save});
  @override
  State<CocinaGamePage> createState() => _CocinaGamePageState();
}

class _CocinaGamePageState extends State<CocinaGamePage> with SingleTickerProviderStateMixin {
  late Cook c;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double t = 0;
  String? sel;
  String msg = '';
  bool help = true;
  bool _ended = false;
  final Map<String, int> _lastSfx = {};
  final TransformationController _view = TransformationController();
  final ScrollController _scroll = ScrollController();
  int _lastIdx = -1;
  static const double _rowH = 52;

  Recipe get r => widget.recipe;

  @override
  void initState() {
    super.initState();
    // Cocina original: pantalla horizontal completa
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]).catchError((Object _) {});
    c = Cook(r);
    msg = '¡Vamos a cocinar ${r.name}! Primero lávate las manos 🧼';
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values).catchError((Object _) {});
    _ticker.dispose();
    _view.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _tick(Duration d) {
    final dt = _last == Duration.zero ? 0.0 : ((d - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = d;
    t += dt;
    final wasBurnt = c.burnt;
    c.tick(dt);
    if (c.burnt && !wasBurnt) {
      _sound('lose');
      msg = '¡Se quemó! 🔥';
      _showEnd();
    }
    if (mounted) setState(() {});
  }

  void _sound(String n) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_lastSfx[n] ?? 0) < 120) return;
    _lastSfx[n] = now;
    Sfx.play(n);
  }

  void _res(Res x) {
    if (x.msg.isNotEmpty) msg = x.msg;
    switch (x.kind) {
      case 'place':
        _sound('click');
        break;
      case 'add':
      case 'lift':
      case 'take':
        _sound('pop');
        break;
      case 'pour':
        _sound('pour');
        break;
      case 'cut':
        _sound('chop');
        break;
      case 'stir':
        _sound('click');
        break;
      case 'turn':
        _sound('click');
        break;
      case 'wash':
        _sound('wash');
        break;
      case 'step':
        _sound('ding');
        break;
      case 'sizzle':
        _sound('sizzle');
        break;
      case 'early':
      case 'bad':
        _sound('oops');
        break;
      case 'done':
        _sound('ding');
        break;
    }
    if (c.done) {
      Future<void>.delayed(const Duration(milliseconds: 500), _showEnd);
    }
    setState(() {});
  }

  // ------------------------------------------------------------ acciones
  void _selectChip(String id) {
    setState(() => sel = sel == id ? null : id);
    _sound('click');
  }

  void _act(String target) {
    final s = sel;
    if (s == null) return;
    final it = itemOf(s);
    if (it == null) return;
    final e = c.exp;
    Res x;
    if (it.kind == Kind.tool && e != null && e.k == SK.tap && e.a == s) {
      x = c.tapOn(s, target);
    } else {
      x = c.put(s, target);
    }
    if (x.ok && !(it.kind == Kind.tool && (x.kind == 'cut' || x.kind == 'stir'))) sel = null;
    _res(x);
  }

  void _tapVessel(String v) {
    if (sel == v) {
      setState(() => sel = null);
      return;
    }
    if (sel != null) {
      _act(v);
      return;
    }
    final e = c.exp;
    if (e != null && e.k == SK.turn && e.a == v) {
      _res(c.turn(v));
      return;
    }
    if (e != null && e.k == SK.put && e.a == v) {
      setState(() => sel = v);
      _sound('click');
      return;
    }
    if (v == 'licuadora' && c.placed[v] != null) {
      _res(c.turn(v));
      return;
    }
    if (c.placed[v] == 'hornilla') {
      _res(c.turn(v));
      return;
    }
    setState(() => sel = v);
  }

  void _burner(int i) {
    final list = c.onStation('hornilla');
    if (sel != null) {
      _act('hornilla');
      return;
    }
    _res(c.turn(i < list.length ? list[i] : ''));
  }

  void _knob(int i) {
    final list = c.onStation('hornilla');
    _res(c.turn(i < list.length ? list[i] : ''));
  }

  void _oven() {
    if (sel != null) {
      _act('horno');
    } else {
      _res(c.turn('horno'));
    }
  }

  void _openStore(String store) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF8E1),
      isScrollControlled: true,
      builder: (ctx) {
        String note = store == kGrifo ? 'Lávate las manos antes de cocinar 🧼' : 'Toca lo que necesitas';
        return StatefulBuilder(builder: (ctx, setS) {
          final items = itemsIn(store);
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(storeNames[store] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(note, style: const TextStyle(color: Colors.black54)),
                  const SizedBox(height: 8),
                  if (store == kGrifo)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FilledButton.icon(
                        onPressed: () {
                          final x = c.washHands();
                          _res(x);
                          setS(() => note = x.msg);
                        },
                        icon: const Text('🧼'),
                        label: Text(c.washed ? 'Manos limpias ✓' : 'Lavarme las manos'),
                      ),
                    ),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final it in items)
                      ActionChip(
                        backgroundColor: c.taken.contains(it.id) ? const Color(0xFFC8E6C9) : Colors.white,
                        avatar: Text(it.emoji, style: const TextStyle(fontSize: 20)),
                        label: Text(c.taken.contains(it.id) ? '${it.name} ✓' : it.name),
                        onPressed: () {
                          final x = c.take(it.id);
                          _res(x);
                          setS(() => note = x.msg.isEmpty ? note : x.msg);
                        },
                      ),
                  ]),
                ]),
              ),
            ),
          );
        });
      },
    );
  }

  void _showRecipe() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF8E1),
      isScrollControlled: true,
      builder: (ctx) {
        final e = c.expIdx;
        final uses = <String>[...r.needs];
        if (r.steps.any((s) => s.a == 'manos' || s.b == 'manos')) uses.add('manos');
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
            child: ListView(padding: const EdgeInsets.all(14), children: [
              Text('${r.emoji} ${r.name}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(r.tip, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final id in uses) Chip(label: Text('${emojiOf(id)} ${r.qty[id] ?? itemOf(id)?.name ?? id}')),
              ]),
              const Divider(),
              const Text('Receta paso a paso', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              for (var i = 0; i < r.steps.length; i++)
                _stepRow(i, r.steps[i], i == e && help),
            ]),
          ),
        );
      },
    );
  }

  Widget _recipePanel() {
    final e = c.expIdx;
    if (e != _lastIdx) {
      _lastIdx = e;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        final off = (e * _rowH).clamp(0.0, _scroll.position.maxScrollExtent).toDouble();
        _scroll.animateTo(off, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      });
    }
    return Container(
      color: const Color(0xFFFFF8E1),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
          child: Row(children: [
            Text('📖 Receta', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(r.tip,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.black54)),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            itemExtent: _rowH,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: r.steps.length,
            itemBuilder: (_, i) => _stepRow(i, r.steps[i], i == e && help),
          ),
        ),
      ]),
    );
  }

  Widget _stepRow(int i, Step s, bool current) {
    final done = s.free ? c.freeDone.contains(i) : (c.idx >= r.steps.length || i < c.idx);
    final extra = s.k == SK.wait && s.real.isNotEmpty ? '  (≈ ${s.real})' : (s.free ? '  (cuando quieras)' : '');
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: current ? const Color(0xFFFFE082) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(done ? '✅' : '${i + 1}.', style: const TextStyle(fontSize: 15)),
        const SizedBox(width: 8),
        Expanded(child: Text('${describe(s, r.qty)}$extra', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(decoration: done ? TextDecoration.lineThrough : null))),
      ]),
    );
  }

  void _showEnd() {
    if (_ended || !mounted) return;
    _ended = true;
    final ok = c.done && !c.burnt;
    if (ok) widget.save.record(r.id, c.stars);
    final idx = kRecipes.indexWhere((x) => x.id == r.id);
    final next = idx >= 0 && idx + 1 < kRecipes.length ? kRecipes[idx + 1] : null;
    if (ok) {
      _sound('win');
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(ok ? '¡${r.name} listo! ${r.emoji}' : '¡Se quemó! 🔥'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (ok)
            Text(List.generate(3, (k) => k < c.stars ? '⭐' : '☆').join(), style: const TextStyle(fontSize: 34)),
          const SizedBox(height: 6),
          Text(ok
              ? (c.stars == 3 ? '¡Cocinaste como un chef!' : 'Muy bien. Intenta cocinar sin errores para ganar 3 estrellas.')
              : 'Dejaste la comida demasiado tiempo al fuego. ¡Inténtalo otra vez!'),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Menú'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() {
                c = Cook(r);
                sel = null;
                _ended = false;
                msg = '¡Otra vez! Lávate las manos 🧼';
              });
            },
            child: const Text('Repetir'),
          ),
          if (ok && next != null)
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => CocinaGamePage(recipe: next, save: widget.save)));
              },
              child: const Text('Siguiente'),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- resplandor
  String? _glowStore() {
    if (!help || c.done || c.burnt) return null;
    if (!c.washed) return kGrifo;
    final e = c.exp;
    if (e == null) return null;
    for (final id in [e.a, e.b]) {
      if (id.isEmpty || isStation(id)) continue;
      if (!c.taken.contains(id)) return itemOf(id)?.store;
    }
    return null;
  }

  String? _glowChip() {
    if (!help || sel != null) return null;
    final e = c.exp;
    if (e == null) return null;
    if (e.k == SK.put || e.k == SK.tap) return c.taken.contains(e.a) ? e.a : null;
    return null;
  }

  // ------------------------------------------------------------ dibujo
  Color? _liquidOf(String v) {
    Color? out;
    for (final x in c.contents[v] ?? const <String>[]) {
      switch (x) {
        case 'agua':
          out = const Color(0xFF81D4FA);
          break;
        case 'leche':
          out = const Color(0xFFFFFDE7);
          break;
        case 'aceite':
          out = const Color(0xFFFFD54F);
          break;
        case 'miel':
          out = const Color(0xFFFFB300);
          break;
      }
    }
    return out;
  }

  Color? _tintOf(String v) {
    final list = c.contents[v] ?? const <String>[];
    final solid = list.where((x) => !(itemOf(x)?.tiny ?? false) && !(itemOf(x)?.liquid ?? false)).toList();
    if (solid.isEmpty) return null;
    if (c.burnt && c.heated(v)) return const Color(0xFF212121);
    var ratio = 0.0;
    if (c.waiting && c.placed[v] != null && c.heated(v)) ratio = (c.waitT / max(1.0, c.cur!.t2)).clamp(0.0, 1.4);
    return Color.lerp(const Color(0xFFFFE9A8), const Color(0xFF8D5A2B), (ratio / 1.4));
  }

  Widget _vessel(String v, double x, double y, {double scale = 1}) {
    final lit = c.lit.contains(v) || (c.placed[v] == 'horno' && c.lit.contains('horno'));
    final cont = c.contents[v] ?? const <String>[];
    double smoke = 0;
    final s = c.cur;
    if (c.waiting && s != null && s.vessel.isNotEmpty && c.waitT > s.t2 && c.heated(v)) {
      smoke = ((c.waitT - s.t2) / max(0.1, c.burnAt(s) - s.t2)).clamp(0.0, 1.0);
    }
    final emojis = <String>[];
    for (final i in cont) {
      final it = itemOf(i);
      if (it == null || it.tiny || it.liquid) continue;
      if (!emojis.contains(it.emoji)) emojis.add(it.emoji);
    }
    final glow = sel == null && help && c.exp != null && c.exp!.k == SK.turn && c.exp!.a == v;
    return Positioned(
      left: x,
      top: y,
      width: 60 * scale,
      height: 56 * scale,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapVessel(v),
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 60,
            height: 56,
            child: Stack(clipBehavior: Clip.none, children: [
              if (sel == v || glow)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFFFC107), width: 3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              CustomPaint(
                size: const Size(60, 56),
                painter: VesselPainter(v, _liquidOf(v), _tintOf(v), lit,
                    lit && cont.isNotEmpty, t, smoke),
              ),
              if (emojis.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  top: (VesselPainter.rim[v] ?? 30) - 18,
                  child: Center(
                    child: Text(emojis.take(3).join(), style: const TextStyle(fontSize: 14)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _hit(Rect rc, VoidCallback f, {bool glow = false}) {
    return Positioned(
      left: rc.left,
      top: rc.top,
      width: rc.width,
      height: rc.height,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: f,
        child: glow
            ? DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                      color: Color.lerp(const Color(0xFFFFEB3B), const Color(0xFFFF9800), (sin(t * 6) + 1) / 2)!,
                      width: 4),
                  borderRadius: BorderRadius.circular(10),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }


  List<Widget> _sceneChildrenV() {
    final g = _glowStore();
    final burners = [for (final b in kVBurner) false];
    final onH = c.onStation('hornilla');
    for (var i = 0; i < onH.length && i < 4; i++) {
      burners[i] = c.lit.contains(onH[i]);
    }
    final out = <Widget>[
      Positioned.fill(child: CustomPaint(painter: KitchenPainterV(t, burners, c.lit.contains('horno')))),
      _hit(const Rect.fromLTWH(4, 4, 124, 236), () => _openStore(kRefri), glow: g == kRefri),
      _hit(const Rect.fromLTWH(136, 4, 260, 78), () => _openStore(kAlacena), glow: g == kAlacena),
      _hit(const Rect.fromLTWH(136, 88, 84, 66), () => _openStore(kFrutero), glow: g == kFrutero),
      _hit(const Rect.fromLTWH(226, 88, 84, 66), () => _openStore(kCajon), glow: g == kCajon),
      _hit(const Rect.fromLTWH(316, 88, 80, 66), () => _openStore(kGabinete), glow: g == kGabinete),
      _hit(const Rect.fromLTWH(136, 160, 260, 70), () => _openStore(kGrifo), glow: g == kGrifo),
      _hit(const Rect.fromLTWH(136, 238, 260, 68), () => _act('tabla')),
      _hit(const Rect.fromLTWH(136, 312, 260, 284), () => _act('mesa')),
      for (var i = 0; i < 4; i++)
        _hit(Rect.fromCenter(center: kVBurner[i], width: 58, height: 58), () => _burner(i)),
      _hit(const Rect.fromLTWH(4, 418, 124, 176), _oven),
    ];
    final tabla = [for (final e in c.where.entries) if (e.value == 'tabla') emojiOf(e.key)];
    if (tabla.isNotEmpty) {
      out.add(Positioned(
          left: 150,
          top: 258,
          child: IgnorePointer(child: Text(tabla.take(7).join(), style: const TextStyle(fontSize: 26)))));
    }
    final mesa = [for (final e in c.where.entries) if (e.value == 'mesa') emojiOf(e.key)];
    if (mesa.isNotEmpty) {
      out.add(Positioned(
          left: 146,
          top: 556,
          child: IgnorePointer(child: Text(mesa.take(8).join(), style: const TextStyle(fontSize: 24)))));
    }
    final h = c.onStation('hornilla');
    for (var i = 0; i < h.length && i < 4; i++) {
      out.add(_vessel(h[i], kVBurner[i].dx - 24, kVBurner[i].dy - 22, scale: 0.8));
    }
    final m = c.onStation('mesa');
    for (var i = 0; i < m.length && i < 4; i++) {
      out.add(_vessel(m[i], kVMesa[i].dx - 36, kVMesa[i].dy - 34, scale: 1.2));
    }
    final o = c.onStation('horno');
    for (var i = 0; i < o.length && i < 2; i++) {
      out.add(_vessel(o[i], 34, 462 + i * 40.0, scale: 0.9));
    }
    return out;
  }

  List<Widget> _sceneChildren() {
    final g = _glowStore();
    final burners = [for (final v in kBurnerX) false];
    final onH = c.onStation('hornilla');
    for (var i = 0; i < onH.length && i < 4; i++) {
      burners[i] = c.lit.contains(onH[i]);
    }
    final out = <Widget>[
      Positioned.fill(child: CustomPaint(painter: KitchenPainter(t, burners, c.lit.contains('horno')))),
      _hit(const Rect.fromLTWH(6, 10, 130, 306), () => _openStore(kRefri), glow: g == kRefri),
      _hit(const Rect.fromLTWH(148, 10, 172, 92), () => _openStore(kAlacena), glow: g == kAlacena),
      _hit(const Rect.fromLTWH(150, 176, 94, 64), () => _openStore(kFrutero), glow: g == kFrutero),
      _hit(const Rect.fromLTWH(156, 266, 88, 44), () => _openStore(kCajon), glow: g == kCajon),
      _hit(const Rect.fromLTWH(250, 266, 116, 44), () => _openStore(kGabinete), glow: g == kGabinete),
      _hit(const Rect.fromLTWH(822, 150, 134, 150), () => _openStore(kGrifo), glow: g == kGrifo),
      _hit(const Rect.fromLTWH(250, 160, 130, 82), () => _act('tabla')),
      _hit(const Rect.fromLTWH(384, 160, 212, 82), () => _act('mesa')),
      for (var i = 0; i < 4; i++) _hit(Rect.fromLTWH(kBurnerX[i] - 27, 150, 54, 92), () => _burner(i)),
      for (var i = 0; i < 4; i++) _hit(Rect.fromLTWH(kBurnerX[i] - 15, kBase + 12, 30, 30), () => _knob(i)),
      _hit(const Rect.fromLTWH(612, kBase + 44, 160, 34), _oven),
      _hit(const Rect.fromLTWH(770, kBase + 44, 32, 32), () => _res(c.turn('horno'))),
    ];
    // comida suelta sobre la tabla y la mesa
    final tabla = [for (final e in c.where.entries) if (e.value == 'tabla') emojiOf(e.key)];
    if (tabla.isNotEmpty) {
      out.add(Positioned(
          left: 256,
          top: kBase - 46,
          child: IgnorePointer(child: Text(tabla.take(5).join(), style: const TextStyle(fontSize: 22)))));
    }
    final mesa = [for (final e in c.where.entries) if (e.value == 'mesa') emojiOf(e.key)];
    if (mesa.isNotEmpty) {
      out.add(Positioned(
          left: 392,
          top: kBase - 90,
          child: IgnorePointer(child: Text(mesa.take(6).join(), style: const TextStyle(fontSize: 22)))));
    }
    // recipientes
    final h = c.onStation('hornilla');
    for (var i = 0; i < h.length && i < 4; i++) {
      out.add(_vessel(h[i], kBurnerX[i] - 30, kBase - 50));
    }
    final m = c.onStation('mesa');
    for (var i = 0; i < m.length && i < 4; i++) {
      out.add(_vessel(m[i], kMesaX[i] - 30, kBase - 52));
    }
    final o = c.onStation('horno');
    for (var i = 0; i < o.length && i < 2; i++) {
      out.add(_vessel(o[i], 624 + i * 56.0, kBase + 44, scale: 0.55));
    }
    return out;
  }

  Widget _chip(String id, {bool big = false}) {
    final it = itemOf(id)!;
    final isSel = sel == id;
    final glow = _glowChip() == id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () => _selectChip(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.symmetric(horizontal: big ? 10 : 8, vertical: big ? 5 : 3),
          decoration: BoxDecoration(
            color: isSel ? const Color(0xFFFFE082) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: isSel
                    ? const Color(0xFFFF6F00)
                    : (glow ? const Color(0xFFFFA000) : const Color(0xFFBCAAA4)),
                width: isSel || glow ? 3 : 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(it.emoji, style: TextStyle(fontSize: big ? 22 : 20)),
            const SizedBox(width: 4),
            Text(r.qty[id] ?? it.name, style: TextStyle(fontSize: big ? 14 : 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  List<String> _trayIds() {
    final out = <String>[];
    for (final id in c.taken) {
      final it = itemOf(id);
      if (it == null) continue;
      if (id == 'manos') {
        if (r.steps.any((s) => s.a == 'manos' || s.b == 'manos')) out.add(id);
        continue;
      }
      if (it.kind == Kind.vessel) {
        if (c.placed[id] == null || sel == id) out.add(id);
      } else if (c.canUse(id)) {
        out.add(id);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final step = c.exp;
    final s = c.cur;
    final showBar = c.waiting && s != null;
    final mq = MediaQuery.of(context).size;
    // La cocina original es horizontal; la vista vertical queda desactivada.
    final portrait = false && mq.height > mq.width;
    final hint = help && step != null && c.washed ? 'Ahora: ${describe(step, r.qty)}' : '';
    final sceneArea = Stack(children: [
      Positioned.fill(
        child: InteractiveViewer(
          transformationController: _view,
          minScale: 1,
          maxScale: 3,
          boundaryMargin: EdgeInsets.zero,
          child: FittedBox(
            fit: BoxFit.contain,
            child: portrait
                ? SizedBox(width: kVW, height: kVH, child: Stack(children: _sceneChildrenV()))
                : SizedBox(width: kSW, height: kSH, child: Stack(children: _sceneChildren())),
          ),
        ),
      ),
      Positioned(
        right: 4,
        bottom: 4,
        child: SizedBox(
          width: 34,
          height: 34,
          child: FloatingActionButton.small(
            heroTag: 'cocina_reset',
            backgroundColor: Colors.white70,
            onPressed: () => _view.value = Matrix4.identity(),
            child: const Icon(Icons.zoom_out_map, size: 18, color: Colors.black87),
          ),
        ),
      ),
              if (showBar)
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 260,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(s.say.isNotEmpty ? s.say : 'Espera…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12)),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 12,
                          child: CustomPaint(
                            size: const Size(240, 12),
                            painter: WaitBarPainter(s.t1, s.t2,
                                s.vessel.isNotEmpty ? c.burnAt(s) : s.t2 + (s.t2 - s.t1) + 4, c.waitT),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
    ]);
    return Scaffold(
      backgroundColor: const Color(0xFF3E2723),
      body: SafeArea(
        child: Column(children: [
          Container(
            color: const Color(0xFFEF6C00),
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(children: [
              IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop()),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r.emoji} ${r.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  Text(hint.isNotEmpty ? hint : msg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ]),
              ),
              IconButton(
                  tooltip: 'Receta',
                  icon: const Text('📖', style: TextStyle(fontSize: 22)),
                  onPressed: _showRecipe),
              IconButton(
                  tooltip: 'Ayuda',
                  icon: Text('💡', style: TextStyle(fontSize: 22, color: help ? null : Colors.white38)),
                  onPressed: () => setState(() => help = !help)),
              const MusicButton(),
            ]),
          ),
          if (hint.isNotEmpty && msg.isNotEmpty)
            Container(
              width: double.infinity,
              color: const Color(0xFF5D4037),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: Text(msg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          if (portrait) ...[
            SizedBox(height: 108, child: _recipePanel()),
            Expanded(child: sceneArea),
          ] else
            Expanded(child: sceneArea),
          if (portrait)
            SizedBox(
              height: 96,
              child: Container(
                width: double.infinity,
                color: const Color(0xFFFFF3E0),
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                child: SingleChildScrollView(
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    if (_trayIds().isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Toma cosas del refrigerador, la alacena y los cajones 👆',
                            style: TextStyle(color: Colors.black54, fontSize: 14)),
                      ),
                    for (final id in _trayIds()) _chip(id, big: true),
                    if (sel != null)
                      ActionChip(
                          label: const Text('Soltar'),
                          avatar: const Icon(Icons.close, size: 16),
                          onPressed: () => setState(() => sel = null)),
                  ]),
                ),
              ),
            )
          else
          Container(
            color: const Color(0xFFFFF3E0),
            height: 50,
            child: Row(children: [
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  children: [
                    if (_trayIds().isEmpty)
                      const Center(
                          child: Text('Toma cosas del refrigerador, la alacena y los cajones 👆',
                              style: TextStyle(color: Colors.black54, fontSize: 12))),
                    for (final id in _trayIds()) _chip(id),
                  ],
                ),
              ),
              if (sel != null)
                IconButton(
                    icon: const Icon(Icons.close), onPressed: () => setState(() => sel = null)),
            ]),
          ),
        ]),
      ),
    );
  }
}

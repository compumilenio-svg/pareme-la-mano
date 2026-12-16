// Pantallas de "Lana, la oveja detective".
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../sfx.dart';
import 'cases.dart';
import 'engine.dart';
import 'model.dart';
import 'lana_art.dart';

final ThemeData _dtheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF8E6CF0), brightness: Brightness.dark),
  scaffoldBackgroundColor: const Color(0xFF14101F),
);

class DetectiveStore {
  static Future<Map<String, int>> load() async {
    final out = <String, int>{};
    try {
      final sp = await SharedPreferences.getInstance();
      for (final c in detectiveCases) {
        out[c.id] = (sp.getInt('det_stars_${c.id}') ?? 0).clamp(0, 3);
      }
    } catch (_) {}
    return out;
  }

  static Future<void> save(String id, int stars) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final old = sp.getInt('det_stars_$id') ?? 0;
      if (stars > old) await sp.setInt('det_stars_$id', stars);
    } catch (_) {}
  }
}

String _stars(int n) => '⭐' * n + '☆' * (3 - n);

// ======================================================================
// Menú de casos
// ======================================================================

class DetectiveMenuPage extends StatefulWidget {
  const DetectiveMenuPage({super.key});
  @override
  State<DetectiveMenuPage> createState() => _DetectiveMenuPageState();
}

class _DetectiveMenuPageState extends State<DetectiveMenuPage> {
  Map<String, int> stars = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await DetectiveStore.load();
    if (mounted) setState(() => stars = s);
  }

  static const _levels = ['', 'Fácil', 'Medio', 'Difícil'];

  @override
  Widget build(BuildContext context) {
    final total = stars.values.fold<int>(0, (a, b) => a + b);
    return Theme(
      data: _dtheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Lana, la oveja detective')),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                    colors: [Color(0xFF2B1F4D), Color(0xFF4A2C6E)]),
              ),
              child: Row(
                children: [
                  const LanaDetective(size: 96),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '¡Hola! Soy Lana. Ayúdame a resolver crímenes y misterios: busca pistas, '
                      'interroga a los sospechosos y descubre quién fue, cómo lo hizo y por qué.\n'
                      'Estrellas: $total / ${detectiveCases.length * 3}',
                      style: const TextStyle(fontSize: 14, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final c in detectiveCases)
              Card(
                child: ListTile(
                  leading: Text(c.emoji, style: const TextStyle(fontSize: 34)),
                  title: Text(c.title),
                  subtitle: Text('${_levels[c.level]} · ${c.suspects.length} sospechosos · '
                      '${c.locs.length} lugares'),
                  trailing: Text(_stars(stars[c.id] ?? 0),
                      style: const TextStyle(fontSize: 14)),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => DetectivePlayPage(data: c)),
                    );
                    _load();
                  },
                ),
              ),
            const SizedBox(height: 8),
            const Text(
              'Consejo: si te equivocas 3 veces al acusar, el caso se cierra. '
              'Cuantas menos acciones y errores, más estrellas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 12),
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

class DetectivePlayPage extends StatefulWidget {
  final CaseData data;
  const DetectivePlayPage({super.key, required this.data});
  @override
  State<DetectivePlayPage> createState() => _DetectivePlayPageState();
}

class _DetectivePlayPageState extends State<DetectivePlayPage> {
  late Detective g;
  int tab = 0;
  String? selCulprit, selHow, selWhy;
  String lana = '';

  @override
  void initState() {
    super.initState();
    g = Detective(widget.data);
    lana = '¡Busca pistas en cada lugar y habla con todos! Cuando lo tengas claro, ve a ⚖️ Acusar.';
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  CaseData get c => widget.data;

  void _showIntro() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => Theme(data: _dtheme, child: AlertDialog(
        title: Text('${c.emoji} ${c.title}'),
        content: SingleChildScrollView(child: Text(c.intro)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('¡A investigar!')),
        ],
      )),
    );
  }

  Widget _clueCard(Clue cl, {bool isNew = false}) => Card(
        color: isNew ? const Color(0xFF3A2A66) : null,
        child: ListTile(
          leading: Text(cl.emoji, style: const TextStyle(fontSize: 28)),
          title: Text(cl.name,
              style: TextStyle(fontWeight: FontWeight.bold, color: isNew ? Colors.white : null)),
          subtitle: Text(cl.text, style: TextStyle(color: isNew ? const Color(0xFFEDE7F6) : null)),
        ),
      );

  void _search(Loc l) {
    final r = g.search(l.id);
    Sfx.play(r.got.isNotEmpty ? 'pop' : 'tick');
    setState(() {});
    showDialog<void>(
      context: context,
      builder: (_) => Theme(data: _dtheme, child: AlertDialog(
        title: Text('${l.emoji} ${l.name}'),
        content: SingleChildScrollView(
          child: r.got.isEmpty
              ? Text(r.msg)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final f in r.got) ...[
                      Text(f.story),
                      _clueCard(c.clue(f.clue), isNew: true),
                    ],
                  ],
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Seguir')),
        ],
      )),
    );
  }

  void _interrogate(Suspect s) {
    String? answer;
    String? question;
    Clue? newClue;
    bool locked = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Theme(data: _dtheme, child: StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(s.emoji, style: const TextStyle(fontSize: 40)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(s.role, style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text(s.bio, style: const TextStyle(color: Colors.white60)),
                  const Divider(),
                  if (answer != null) ...[
                    Text('🐑 «$question»',
                        style: const TextStyle(fontStyle: FontStyle.italic)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: locked ? const Color(0xFF3B2A2A) : const Color(0xFF26324A),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('${s.emoji} «$answer»', style: const TextStyle(height: 1.35)),
                    ),
                    if (newClue != null) _clueCard(newClue!, isNew: true),
                    const SizedBox(height: 8),
                  ],
                  const Text('Preguntar:', style: TextStyle(fontWeight: FontWeight.bold)),
                  for (var i = 0; i < s.topics.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: OutlinedButton(
                        onPressed: () {
                          final r = g.ask(s.id, i);
                          Sfx.play(r.clue != null ? 'pop' : 'tick');
                          setS(() {
                            question = s.topics[i].q;
                            answer = r.answer;
                            newClue = r.clue;
                            locked = r.locked;
                          });
                          setState(() {});
                        },
                        child: Align(
                            alignment: Alignment.centerLeft, child: Text(s.topics[i].q)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      )),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _hint() {
    final h = g.hint();
    setState(() => lana = h);
    Sfx.play('click');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('💡 $h (cuesta 2 acciones)'), duration: const Duration(seconds: 5)),
    );
  }

  Future<void> _accuse() async {
    final r = g.accuse(selCulprit!, selHow!, selWhy!);
    setState(() {});
    if (r.solved) {
      Sfx.play('win');
      await DetectiveStore.save(c.id, g.stars);
    } else {
      Sfx.play('tick');
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Theme(data: _dtheme, child: AlertDialog(
        title: Text(r.solved
            ? '🎉 ¡Caso resuelto! ${_stars(g.stars)}'
            : (r.failed ? '😿 Caso cerrado' : '🤔 No cuadra')),
        content: SingleChildScrollView(
          child: Text(r.solved || r.failed
              ? c.solution
              : 'Tienes ${r.correct} de 3 partes correctas. Revisa tu libreta y vuelve a intentarlo. '
                  'Intentos restantes: ${Detective.maxWrong - g.wrong}.'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (r.solved || r.failed) Navigator.pop(context);
            },
            child: Text(r.solved || r.failed ? 'Volver a los casos' : 'Seguir investigando'),
          ),
        ],
      )),
    );
  }

  Widget _statusBar() => Container(
        color: const Color(0xFF211A33),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('📓 ${g.found.length}/${g.total}'),
            Text('🔎 ${g.actions} acciones'),
            Text('❌ ${g.wrong}/${Detective.maxWrong}'),
          ],
        ),
      );

  Widget _tabPlaces() => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFF2B2342), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const LanaDetective(size: 52),
              const SizedBox(width: 10),
              Expanded(child: Text(lana, style: const TextStyle(height: 1.3))),
            ]),
          ),
          const SizedBox(height: 8),
          for (final l in c.locs)
            Card(
              child: ListTile(
                leading: Text(g.unlocked(l) ? l.emoji : '🔒', style: const TextStyle(fontSize: 30)),
                title: Text(l.name),
                subtitle: Text(g.unlocked(l) ? l.desc : 'Cerrado'),
                trailing: g.unlocked(l) && g.pending(l).isNotEmpty
                    ? const Text('✨', style: TextStyle(fontSize: 20))
                    : const Icon(Icons.chevron_right),
                onTap: () => _search(l),
              ),
            ),
        ],
      );

  Widget _tabSuspects() => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final s in c.suspects)
            Card(
              child: ListTile(
                leading: Text(s.emoji, style: const TextStyle(fontSize: 32)),
                title: Text('${s.name} · ${s.role}'),
                subtitle: Text(s.bio),
                trailing: g.newToAsk(s)
                    ? const Text('💬', style: TextStyle(fontSize: 20))
                    : const Icon(Icons.chevron_right),
                onTap: () => _interrogate(s),
              ),
            ),
        ],
      );

  Widget _tabNotebook() {
    if (g.order.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('📓 Tu libreta está vacía.\nBusca en los lugares y habla con los sospechosos.',
              textAlign: TextAlign.center),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final id in g.order) _clueCard(c.clue(id)),
      ],
    );
  }

  Widget _chips<T>(String title, List<T> items, String Function(T) id,
      String Function(T) label, String? sel, void Function(String) pick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final it in items)
              ChoiceChip(
                label: Text(label(it)),
                selected: sel == id(it),
                onSelected: (g.solved || g.failed) ? null : (_) => setState(() => pick(id(it))),
              ),
          ],
        ),
      ],
    );
  }

  Widget _tabAccuse() {
    final done = g.solved || g.failed;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('⚖️ Hora de acusar',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('Elige al culpable, cómo lo hizo y por qué. '
            'Te quedan ${Detective.maxWrong - g.wrong} intentos.'),
        _chips<Suspect>('¿Quién fue?', c.suspects, (s) => s.id, (s) => '${s.emoji} ${s.name}',
            selCulprit, (v) => selCulprit = v),
        _chips<Opt>(c.howLabel, c.hows, (o) => o.id, (o) => '${o.emoji} ${o.label}', selHow,
            (v) => selHow = v),
        _chips<Opt>(c.whyLabel, c.whys, (o) => o.id, (o) => '${o.emoji} ${o.label}', selWhy,
            (v) => selWhy = v),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: (!done && selCulprit != null && selHow != null && selWhy != null)
              ? _accuse
              : null,
          icon: const Text('⚖️'),
          label: const Padding(
              padding: EdgeInsets.all(10),
              child: Text('¡ACUSAR!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
        ),
        if (done) ...[
          const SizedBox(height: 14),
          Text(g.solved ? '🎉 Caso resuelto ${_stars(g.stars)}' : '😿 Caso cerrado',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(c.solution),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = [_tabPlaces(), _tabSuspects(), _tabNotebook(), _tabAccuse()][tab];
    return Theme(
      data: _dtheme,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${c.emoji} ${c.title}', style: const TextStyle(fontSize: 16)),
          actions: [
            IconButton(
                tooltip: 'Historia', onPressed: _showIntro, icon: const Icon(Icons.menu_book)),
            IconButton(
                tooltip: 'Pista de Lana (2 acciones)',
                onPressed: (g.solved || g.failed) ? null : _hint,
                icon: const Icon(Icons.lightbulb)),
          ],
        ),
        body: Column(children: [
          _statusBar(),
          Expanded(child: body),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            const NavigationDestination(icon: Text('🔎'), label: 'Lugares'),
            const NavigationDestination(icon: Text('🕵️'), label: 'Sospechosos'),
            NavigationDestination(
                icon: Badge(
                    isLabelVisible: g.found.isNotEmpty,
                    label: Text('${g.found.length}'),
                    child: const Text('📓')),
                label: 'Libreta'),
            const NavigationDestination(icon: Text('⚖️'), label: 'Acusar'),
          ],
        ),
      ),
    );
  }
}

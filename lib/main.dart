import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const NaturoApp());

class NaturoApp extends StatelessWidget {
  const NaturoApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NaturoConseil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E6F40), surface: const Color(0xFFF7F9F7)),
      ),
      home: const HomeScreen(),
    );
  }
}

class FicheNaturo {
  final String id, titre, resume;
  final List<String> tags, sources, hygieneVie, solutionsNaturelles;
  FicheNaturo({required this.id, required this.titre, required this.tags, required this.resume, required this.sources, required this.hygieneVie, required this.solutionsNaturelles});
  factory FicheNaturo.fromJson(Map<String, dynamic> j) => FicheNaturo(
    id: j['id'], titre: j['titre'], tags: List<String>.from(j['tags']), resume: j['resume'],
    sources: List<String>.from(j['sources']), hygieneVie: List<String>.from(j['hygiene_vie']), solutionsNaturelles: List<String>.from(j['solutions_naturelles']),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _ctrl = TextEditingController();
  List<FicheNaturo> _all = [], _filtered = [];
  bool _loading = true;
  final _tags = ['stress boutons', 'fatigue', 'digestion', 'sommeil', 'mal de tete', 'immunite'];

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data.json').then((s) {
      final list = (json.decode(s) as List).map((e) => FicheNaturo.fromJson(e)).toList();
      setState(() { _all = _filtered = list; _loading = false; });
    });
  }

  String _norm(String t) {
    const a = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ';
    const b = 'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUY';
    String r = t.toLowerCase();
    for (int i = 0; i < a.length; i++) { r = r.replaceAll(a[i], b[i]); }
    return r;
  }

  void _search(String q) {
    if (q.trim().isEmpty) { setState(() => _filtered = _all); return; }
    final mots = _norm(q).split(RegExp(r'[\s,+]+')).where((m) => m.length > 1).toList();
    final scored = <MapEntry<FicheNaturo, int>>[];
    for (var f in _all) {
      int score = 0;
      final txt = _norm('${f.titre} ${f.tags.join(' ')} ${f.resume}');
      for (var m in mots) {
        if (f.tags.any((t) => _norm(t).contains(m))) score += 3;
        else if (txt.contains(m)) score += 1;
      }
      if (score > 0) scored.add(MapEntry(f, score));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    setState(() => _filtered = scored.map((e) => e.key).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.spa, color: Color(0xFF2E6F40)), SizedBox(width: 8), Text('NaturoConseil', style: TextStyle(fontWeight: FontWeight.bold))]),
        actions: [IconButton(icon: const Icon(Icons.info_outline), onPressed: () => showDialog(context: context, builder: (c) => AlertDialog(
          title: const Text('Avertissement Santé'),
          content: const Text("Ces conseils relèvent de l'hygiène de vie et de la naturopathie. Ils ne remplacent pas un avis médical."),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Compris'))],
        )))],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SearchBar(
            controller: _ctrl, hintText: 'Ex: stress boutons, fatigue...', leading: const Icon(Icons.search, color: Color(0xFF2E6F40)),
            trailing: [if (_ctrl.text.isNotEmpty) IconButton(icon: const Icon(Icons.clear), onPressed: () { _ctrl.clear(); _search(''); })],
            onChanged: _search, elevation: WidgetStateProperty.all(1), backgroundColor: WidgetStateProperty.all(Colors.white),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: _tags.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ActionChip(
                label: Text(_tags[i], style: const TextStyle(fontSize: 12)), backgroundColor: const Color(0xFFE8F3EA), side: BorderSide.none,
                onPressed: () { _ctrl.text = _tags[i]; _search(_tags[i]); },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _filtered.isEmpty ? const Center(child: Text("Aucune fiche trouvée.\nEssayez d'autres mots-clés.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.all(16), itemCount: _filtered.length,
              itemBuilder: (_, i) {
                final f = _filtered[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12), elevation: 0, color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(fiche: f))),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(f.titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1B4326))),
                        const SizedBox(height: 6),
                        Text(f.resume, style: TextStyle(fontSize: 14, color: Colors.grey.shade700)),
                        const SizedBox(height: 10),
                        Wrap(spacing: 6, runSpacing: -6, children: f.tags.take(4).map((t) => Chip(
                          label: Text('#$t', style: const TextStyle(fontSize: 11)), padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact, backgroundColor: const Color(0xFFF2F6F3), side: BorderSide.none,
                        )).toList()),
                      ]),
                    ),
                  ),
                );
              },
            ),
        ),
      ]),
    );
  }
}

class DetailScreen extends StatelessWidget {
  final FicheNaturo fiche;
  const DetailScreen({super.key, required this.fiche});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyse Holistique')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fiche.titre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1B4326))),
          const SizedBox(height: 8),
          Text(fiche.resume, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 20),
          _sec('1. Sources possibles (Le Terrain)', Icons.psychology_alt, Colors.orange.shade800, fiche.sources),
          _sec("2. Conseils d'hygiène de vie", Icons.favorite_border, Colors.blue.shade700, fiche.hygieneVie),
          _sec('3. Solutions naturelles', Icons.eco, const Color(0xFF2E6F40), fiche.solutionsNaturelles),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)),
            child: const Text('⚠️ Précaution : Plantes et huiles essentielles déconseillées aux femmes enceintes, allaitantes ou sous traitement médical.', style: TextStyle(fontSize: 12)),
          ),
        ]),
      ),
    );
  }

  Widget _sec(String titre, IconData icone, Color couleur, List<String> items) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icone, color: couleur), const SizedBox(width: 8), Expanded(child: Text(titre, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: couleur)))]),
        const Divider(height: 20),
        ...items.map((item) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('• ', style: TextStyle(color: couleur, fontWeight: FontWeight.bold)), Expanded(child: Text(item, style: const TextStyle(height: 1.3))),
        ]))),
      ]),
    );
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.spa, color: Color(0xFF2E6F40)), SizedBox(width: 8), Text('NaturoConseil', style: TextStyle(fontWeight: FontWeight.bold))]),
        actions: [
          if (_ctrl.text.isNotEmpty) IconButton(icon: const Icon(Icons.refresh), onPressed: _reset),
          IconButton(icon: const Icon(Icons.info_outline), onPressed: () => showDialog(context: context, builder: (c) => AlertDialog(
            title: const Text('Avertissement Santé'),
            content: const Text("Ces conseils relèvent de l'hygiène de vie et de la naturopathie. Ils ne remplacent pas un avis médical."),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Compris'))],
          ))),
        ],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _ctrl, onChanged: _search, textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Tapez vos symptômes (ex: stress boutons)...', prefixIcon: const Icon(Icons.search, color: Color(0xFF2E6F40)),
              suffixIcon: _ctrl.text.isNotEmpty ? IconButton(icon: const Icon(Icons.close), onPressed: _reset) : null,
              filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: _tags.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ActionChip(label: Text(_tags[i], style: const TextStyle(fontSize: 12)), backgroundColor: const Color(0xFFE8F3EA), side: BorderSide.none, onPressed: () { _ctrl.text = _tags[i]; _search(_tags[i]); }),
            ),
          ),
        ),
        if (_ctrl.text.isNotEmpty) Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${_filtered.length} résultat(s)', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            TextButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh, size: 16), label: const Text('Tout afficher')),
          ]),
        ),
        Expanded(
          child: _filtered.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("Aucune fiche trouvée.", style: TextStyle(color: Colors.grey)), const SizedBox(height: 12),
            ElevatedButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh), label: const Text('Réinitialiser')),
          ]))
          : ListView.builder(
              padding: const EdgeInsets.all(16), itemCount: _filtered.length,
              itemBuilder: (_, i) {
                final f = _filtered[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12), elevation: 0, color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(fiche: f))),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(f.titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1B4326))),
                        const SizedBox(height: 6), Text(f.resume, style: TextStyle(fontSize: 14, color: Colors.grey.shade700)), const SizedBox(height: 10),
                        Wrap(spacing: 6, runSpacing: -6, children: f.tags.take(4).map((t) => Chip(label: Text('#$t', style: const TextStyle(fontSize: 11)), padding: EdgeInsets.zero, visualDensity: VisualDensity.compact, backgroundColor: const Color(0xFFF2F6F3), side: BorderSide.none)).toList()),
                      ]),
                    ),
                  ),
                );
              },
            ),
        ),
      ]),
    );
  }
}

class DetailScreen extends StatelessWidget {
  final FicheNaturo fiche;
  const DetailScreen({super.key, required this.fiche});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyse Holistique')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fiche.titre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1B4326))),
          const SizedBox(height: 8), Text(fiche.resume, style: const TextStyle(fontSize: 15, height: 1.4)), const SizedBox(height: 20),
          _sec('1. Sources possibles (Le Terrain)', Icons.psychology_alt, Colors.orange.shade800, fiche.sources),
          _sec("2. Conseils d'hygiène de vie", Icons.favorite_border, Colors.blue.shade700, fiche.hygieneVie),
          _sec('3. Solutions naturelles complètes', Icons.eco, const Color(0xFF2E6F40), fiche.solutionsNaturelles),
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)), child: const Text('⚠️ Précaution : Plantes et huiles essentielles déconseillées aux femmes enceintes, allaitantes ou sous traitement médical.', style: TextStyle(fontSize: 12))),
        ]),
      ),
    );
  }
  Widget _sec(String titre, IconData icone, Color couleur, List<String> items) => Container(
    margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icone, color: couleur), const SizedBox(width: 8), Expanded(child: Text(titre, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: couleur)))]),
      const Divider(height: 20),
      ...items.map((item) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('• ', style: TextStyle(color: couleur, fontWeight: FontWeight.bold)), Expanded(child: Text(item, style: const TextStyle(height: 1.35)))]))),
    ]),
  );
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NaturoApp());
}

class NaturoApp extends StatelessWidget {
  const NaturoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NaturoConseil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E6F40), // Vert forêt apaisant
          surface: const Color(0xFFF7F9F7),
        ),
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}

class FicheNaturo {
  final String id;
  final String titre;
  final List<String> tags;
  final String resume;
  final List<String> sources;
  final List<String> hygieneVie;
  final List<String> solutionsNaturelles;

  FicheNaturo({
    required this.id,
    required this.titre,
    required this.tags,
    required this.resume,
    required this.sources,
    required this.hygieneVie,
    required this.solutionsNaturelles,
  });

  factory FicheNaturo.fromJson(Map<String, dynamic> json) {
    return FicheNaturo(
      id: json['id'],
      titre: json['titre'],
      tags: List<String>.from(json['tags']),
      resume: json['resume'],
      sources: List<String>.from(json['sources']),
      hygieneVie: List<String>.from(json['hygiene_vie']),
      solutionsNaturelles: List<String>.from(json['solutions_naturelles']),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<FicheNaturo> _toutesLesFiches = [];
  List<FicheNaturo> _fichesAffichees = [];
  bool _isLoading = true;

  final List<String> _suggestions = [
    'stress boutons',
    'fatigue',
    'digestion',
    'sommeil',
    'mal de tete',
    'immunite'
  ];

  @override
  void initState() {
    super.initState();
    _chargerDonnees();
  }

  Future<void> _chargerDonnees() async {
    final String response = await rootBundle.loadString('assets/data.json');
    final List<dynamic> data = json.decode(response);
    setState(() {
      _toutesLesFiches = data.map((item) => FicheNaturo.fromJson(item)).toList();
      _fichesAffichees = _toutesLesFiches;
      _isLoading = false;
    });
  }

  // Normalisation : enlève les accents et met en minuscule
  String _normaliser(String texte) {
    const avecAccents = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ';
    const sansAccents = 'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUY';
    String resultat = texte.toLowerCase();
    for (int i = 0; i < avecAccents.length; i++) {
      resultat = resultat.replaceAll(avecAccents[i], sansAccents[i]);
    }
    return resultat;
  }

  // Algorithme de recherche avec score de pertinence
  void _filtrerFiches(String requete) {
    if (requete.trim().isEmpty) {
      setState(() => _fichesAffichees = _toutesLesFiches);
      return;
    }

    final motsCles = _normaliser(requete)
        .split(RegExp(r'[\s,+]+'))
        .where((m) => m.length > 1)
        .toList();

    List<MapEntry<FicheNaturo, int>> fichesScorees = [];

    for (var fiche in _toutesLesFiches) {
      int score = 0;
      final texteRecherche = _normaliser(
        '${fiche.titre} ${fiche.tags.join(' ')} ${fiche.resume}',
      );

      for (var mot in motsCles) {
        if (fiche.tags.any((t) => _normaliser(t).contains(mot))) {
          score += 3; // Forte priorité si le mot est dans les symptômes (tags)
        } else if (texteRecherche.contains(mot)) {
          score += 1; // Priorité secondaire si dans le texte
        }
      }

      if (score > 0) {
        fichesScorees.add(MapEntry(fiche, score));
      }
    }

    // Trie du score le plus élevé au plus bas
    fichesScorees.sort((a, b) => b.value.compareTo(a.value));

    setState(() {
      _fichesAffichees = fichesScorees.map((e) => e.key).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.spa, color: Color(0xFF2E6F40)),
            SizedBox(width: 8),
            Text('NaturoConseil', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _afficherAvertissement(context),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Barre de recherche
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Ex: stress boutons, fatigue...',
                    leading: const Icon(Icons.search, color: Color(0xFF2E6F40)),
                    trailing: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _filtrerFiches('');
                          },
                        ),
                    ],
                    onChanged: _filtrerFiches,
                    elevation: WidgetStateProperty.all(1),
                    backgroundColor: WidgetStateProperty.all(Colors.white),
                  ),
                ),

                // Suggestions rapides
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _suggestions.length,
                    itemBuilder: (context, index) {
                      final suggestion = _suggestions[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ActionChip(
                          label: Text(suggestion, style: const TextStyle(fontSize: 12)),
                          backgroundColor: const Color(0xFFE8F3EA),
                          side: BorderSide.none,
                          onPressed: () {
                            _searchController.text = suggestion;
                            _filtrerFiches(suggestion);
                          },
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 8),

                // Liste des résultats
                Expanded(
                  child: _fichesAffichees.isEmpty
                      ? const Center(
                          child: Text(
                            'Aucune fiche trouvée pour ces symptômes.\nEssayez d\'autres mots-clés.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _fichesAffichees.length,
                          itemBuilder: (context, index) {
                            final fiche = _fichesAffichees[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: Colors.grey.shade200),
                              ),
                              color: Colors.white,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DetailScreen(fiche: fiche),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        fiche.titre,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1B4326),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        fiche.resume,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: -6,

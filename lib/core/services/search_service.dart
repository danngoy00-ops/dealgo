import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

// Ton widget pour afficher les articles
import '../../widgets/product_card_grid.dart'; 

class SearchLogic {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Sauvegarde dans l'historique (Mots-clés)
  Future<void> saveSearchToHistory(String term) async {
    final user = _auth.currentUser;
    if (user == null || term.trim().length < 2) return;
    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('search_history')
          .doc(term.trim().toLowerCase())
          .set({
        'term': term.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Erreur historique : $e");
    }
  }

  // Récupération de l'historique
  Stream<List<String>> getSearchHistory() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('search_history')
        .orderBy('timestamp', descending: true)
        .limit(5)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc['term'] as String).toList());
  }

  // RECHERCHE ADAPTÉE À TES IMAGES (title pour produits, name pour users)
  Future<Map<String, List<DocumentSnapshot>>> globalSearch(String term) async {
    final query = term.trim().toLowerCase();
    Map<String, List<DocumentSnapshot>> results = {
      'products': [],
      'sellers': [],
    };

    try {
      // 1. Recherche Produits (Champ 'title')
      // Note: Firestore est sensible à la casse. Si l'utilisateur tape "iphone" 
      // et que ton titre est "iphone 13", ça fonctionnera.
      final pSnap = await _firestore
          .collection('products')
          .where('status', isEqualTo: 'active')
          .where('title', isGreaterThanOrEqualTo: query)
          .where('title', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(20)
          .get();
      results['products'] = pSnap.docs;

      // 2. Recherche Vendeurs (Champ 'name' et role 'seller' d'après ta photo)
      final sSnap = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'seller') 
          .where('name', isGreaterThanOrEqualTo: query)
          .where('name', isLessThanOrEqualTo: '$query\uf8ff')
          .limit(10)
          .get();
      results['sellers'] = sSnap.docs;

    } catch (e) {
      debugPrint("Erreur Firestore : $e");
    }
    return results;
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final SearchLogic _logic = SearchLogic();
  Map<String, List<DocumentSnapshot>> _allResults = {};
  bool _isSearching = false;
  Timer? _debounce;

  void _onTextChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    if (value.trim().isEmpty) {
      setState(() { _allResults = {}; _isSearching = false; });
      return;
    }
    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final results = await _logic.globalSearch(value);
      if (mounted) {
        setState(() { _allResults = results; _isSearching = false; });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: CupertinoSearchTextField(
          controller: _searchController,
          placeholder: "Rechercher sur dealGO",
          onChanged: _onTextChanged,
          onSubmitted: (val) => _logic.saveSearchToHistory(val),
        ),
      ),
      body: _searchController.text.isEmpty
          ? _buildHistory()
          : _isSearching 
              ? const Center(child: CupertinoActivityIndicator())
              : _buildResults(scheme),
    );
  }

  Widget _buildResults(ColorScheme scheme) {
    final products = _allResults['products'] ?? [];
    final sellers = _allResults['sellers'] ?? [];

    if (products.isEmpty && sellers.isEmpty) {
      return const Center(child: Text("Aucun résultat trouvé"));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (sellers.isNotEmpty) ...[
          const Text("VENDEURS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          ...sellers.map((doc) => ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(doc['name'] ?? 'Vendeur'),
            onTap: () => _logic.saveSearchToHistory(doc['name']),
          )),
          const SizedBox(height: 20),
        ],
        if (products.isNotEmpty) ...[
          const Text("ARTICLES", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 16,
              childAspectRatio: 0.72,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final doc = products[index];
              final data = doc.data() as Map<String, dynamic>;
              data['id'] = doc.id; // Crucial pour ton ProductCardGrid
              
              return ProductCardGrid(
                productData: data,
                onTap: () => _logic.saveSearchToHistory(data['title']),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildHistory() {
    return StreamBuilder<List<String>>(
      stream: _logic.getSearchHistory(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text("RÉCENT", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            ...snapshot.data!.map((term) => ListTile(
              leading: const Icon(CupertinoIcons.time, size: 18),
              title: Text(term),
              onTap: () {
                _searchController.text = term;
                _onTextChanged(term);
              },
            )),
          ],
        );
      },
    );
  }
}
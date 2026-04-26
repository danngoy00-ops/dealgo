import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../widgets/headers/header.dart'; 
import '../../widgets/product_card_grid.dart';
import '../../widgets/empty_state.dart'; 

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  String? selectedCategory;
  String? selectedSubCategory;
  String sortBy = 'Nouveautés';
  
  List<DocumentSnapshot>? searchResults;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      selectedCategory = args['category'];
      selectedSubCategory = args['subCategory'];
      if (args['searchResults'] != null) {
        searchResults = List<DocumentSnapshot>.from(args['searchResults']);
      }
    }
  }

  /// Récupère le flux de données filtré et trié
  Stream<QuerySnapshot> _getFilteredStream() {
    Query query = FirebaseFirestore.instance
        .collection('products')
        .where('status', isEqualTo: 'active');

    if (selectedCategory != null) {
      query = query.where('category', isEqualTo: selectedCategory);
    }
    if (selectedSubCategory != null) {
      query = query.where('subCategory', isEqualTo: selectedSubCategory);
    }

    // Application du tri selon le choix de l'utilisateur
    switch (sortBy) {
      case 'Prix : Croissant':
        query = query.orderBy('price', descending: false);
        break;
      case 'Prix : Décroissant':
        query = query.orderBy('price', descending: true);
        break;
      default: // Nouveautés par défaut
        query = query.orderBy('createdAt', descending: true);
    }

    return query.snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final double topPadding = MediaQuery.of(context).padding.top;
    final double headerHeight = topPadding + 65; 

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: StreamBuilder<QuerySnapshot>(
          stream: searchResults == null ? _getFilteredStream() : const Stream.empty(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text("Erreur de chargement"));
            
            final List<DocumentSnapshot> docs = searchResults ?? (snapshot.data?.docs ?? []);

            if (snapshot.connectionState == ConnectionState.waiting && searchResults == null) {
              return const Center(child: CupertinoActivityIndicator());
            }

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Header adaptatif
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _AdaptiveHeaderDelegate(
                    maxHeight: headerHeight,
                    minHeight: headerHeight,
                    title: searchResults != null ? "Résultats" : (selectedCategory ?? 'Boutique'),
                    showFilterInHeader: false, 
                  ),
                ),

                // Barre de filtres épinglée
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _FilterBarDelegate(
                    child: _buildFilterBar(theme),
                  ),
                ),

                // Contenu : Liste ou état vide
                docs.isEmpty 
                ? const EmptyState.sliver(
                    title: "Aucun produit", 
                    message: "Modifiez vos filtres pour voir plus d'articles", 
                    icon: CupertinoIcons.search
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 100),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.86, 
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final data = docs[index].data() as Map<String, dynamic>;
                          data['id'] = docs[index].id; 
                          return ProductCardGrid(key: ValueKey(docs[index].id), productData: data);
                        },
                        childCount: docs.length, 
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterBar(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.08))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (selectedCategory != null || searchResults != null)
                    _buildFilterChip(
                      theme, 
                      label: searchResults != null ? "Recherche" : (selectedSubCategory ?? selectedCategory!),
                      onDelete: () => setState(() {
                        selectedCategory = null;
                        selectedSubCategory = null;
                        searchResults = null;
                      }),
                    )
                  else
                    Text("Tous les produits", 
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withValues(alpha: 0.4))),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          _buildActionButton(icon: CupertinoIcons.slider_horizontal_3, label: "Filtres", onTap: () {}),
          const SizedBox(width: 8),
          _buildActionButton(icon: CupertinoIcons.sort_down, label: "Trier", onTap: _showSortMenu),
        ],
      ),
    );
  }

  Widget _buildFilterChip(ThemeData theme, {required String label, required VoidCallback onDelete}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.primaryColor)),
          const SizedBox(width: 6),
          GestureDetector(onTap: onDelete, child: Icon(CupertinoIcons.multiply_circle_fill, size: 14, color: theme.primaryColor)),
        ],
      ),
    );
  }

  Widget _buildActionButton({required IconData icon, required String label, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10)
        ),
        child: Row(
          children: [
            Icon(icon, size: 14),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(width: 35, height: 4, decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 15),
            const Text("Trier par", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            _buildSortOption("Nouveautés"),
            _buildSortOption("Prix : Croissant"),
            _buildSortOption("Prix : Décroissant"),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String value) {
    bool isSelected = sortBy == value;
    return ListTile(
      title: Text(value, style: TextStyle(
        fontSize: 14,
        color: isSelected ? Theme.of(context).primaryColor : null, 
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500
      )),
      trailing: isSelected ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor, size: 20) : null,
      onTap: () {
        setState(() => sortBy = value);
        Navigator.pop(context);
      },
    );
  }
}

// --- Delegates pour le CustomScrollView ---

class _FilterBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _FilterBarDelegate({required this.child});
  @override double get minExtent => 55.0;
  @override double get maxExtent => 55.0;
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;
  @override bool shouldRebuild(covariant _FilterBarDelegate oldDelegate) => true;
}

class _AdaptiveHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double maxHeight;
  final double minHeight;
  final String title;
  final bool showFilterInHeader;
  _AdaptiveHeaderDelegate({required this.maxHeight, required this.minHeight, required this.title, required this.showFilterInHeader});
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return AppHeader(title: title, currentHeight: maxHeight, maxHeight: maxHeight, minHeight: minHeight, showFilter: showFilterInHeader, isHome: false);
  }
  @override double get maxExtent => maxHeight;
  @override double get minExtent => minHeight;
  @override bool shouldRebuild(covariant _AdaptiveHeaderDelegate oldDelegate) => oldDelegate.title != title;
}
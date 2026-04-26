// ignore_for_file: use_build_context_synchronously

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/headers/secondary_header.dart';
import '../../features/profile/pages/notifications_page.dart'; 

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  // --- SYSTÈME DE CACHE STATIQUE POUR ÉLIMINER LE RELOAD ---
  static List<QueryDocumentSnapshot>? _globalCachedDocs;
  static Stream<QuerySnapshot>? _sharedFirestoreStream;

  final Stream<User?> _authStream = FirebaseAuth.instance.authStateChanges();

  @override
  void initState() {
    super.initState();
    // On initialise le flux Firestore une seule fois pour toute la session
    _sharedFirestoreStream ??= FirebaseFirestore.instance
        .collection('categories')
        .orderBy('name')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, authSnapshot) {
        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: SecondaryHeader(
            title: "Catégories",
            actionIcon: authSnapshot.hasData ? CupertinoIcons.bell_fill : CupertinoIcons.search,
            onActionPressed: () {
              if (authSnapshot.hasData) {
                Navigator.push(
                  context,
                  CupertinoPageRoute(builder: (context) => const NotificationsPage()),
                );
              }
            },
            backgroundColor: theme.colorScheme.surface,
            titleColor: theme.colorScheme.onSurface,
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: _sharedFirestoreStream,
            builder: (context, snapshot) {
              // 1. Si on reçoit de nouvelles données, on met à jour le cache
              if (snapshot.hasData) {
                _globalCachedDocs = snapshot.data!.docs;
              }

              // 2. Si on a du cache (même si le snapshot est en attente), on l'affiche direct
              if (_globalCachedDocs != null) {
                return _buildGrid(_globalCachedDocs!, theme);
              }

              // 3. Uniquement au tout premier lancement si le cache est vide
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CupertinoActivityIndicator());
              }

              return const Center(child: Text("Aucune catégorie trouvée"));
            },
          ),
        );
      },
    );
  }

  // --- GRILLE PRINCIPALE ---
  Widget _buildGrid(List<QueryDocumentSnapshot> docs, ThemeData theme) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(15, 20, 15, 20),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 15,
        crossAxisSpacing: 15,
        childAspectRatio: 0.9,
      ),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final data = docs[index].data() as Map<String, dynamic>;
        return _buildPremiumGridCard(context, data, theme);
      },
    );
  }

  // --- MODAL DES SOUS-CATÉGORIES ---
  void _showSubCategories(BuildContext context, Map<String, dynamic> category) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final String categoryName = category['name'] ?? "Catégorie";
    final List<dynamic> subList = (category['subCategories'] is List) ? category['subCategories'] : [];

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      isScrollControlled: true,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 25),
            Text(categoryName, style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: -0.8)),
            const SizedBox(height: 25),
            _buildActionTile(
              theme,
              icon: CupertinoIcons.square_grid_2x2_fill,
              title: "Voir tout : $categoryName",
              isPrimary: true,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/shop', arguments: {
                  'category': categoryName,
                  'subCategory': null,
                  'searchResults': null,
                });
              },
            ),
            const SizedBox(height: 20),
            if (subList.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(child: Divider(color: colorScheme.onSurface.withValues(alpha: 0.05))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    child: Text("SOUS-CATÉGORIES", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: colorScheme.onSurface.withValues(alpha: 0.3), letterSpacing: 1.2)),
                  ),
                  Expanded(child: Divider(color: colorScheme.onSurface.withValues(alpha: 0.05))),
                ],
              ),
              const SizedBox(height: 15),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: subList.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final String subName = (subList[index] is Map) ? subList[index]['name'] : subList[index].toString();
                    return _buildActionTile(
                      theme,
                      icon: CupertinoIcons.chevron_right_circle,
                      title: subName,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/shop', arguments: {
                          'category': categoryName,
                          'subCategory': subName,
                          'searchResults': null,
                        });
                      },
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildActionTile(ThemeData theme, {required IconData icon, required String title, bool isPrimary = false, required VoidCallback onTap}) {
    final colorScheme = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isPrimary ? colorScheme.primary.withValues(alpha: 0.1) : colorScheme.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(icon, color: isPrimary ? colorScheme.primary : colorScheme.onSurface.withValues(alpha: 0.7), size: 20),
              const SizedBox(width: 15),
              Expanded(child: Text(title, style: TextStyle(color: colorScheme.onSurface, fontSize: 14, fontWeight: isPrimary ? FontWeight.w800 : FontWeight.w600))),
              Icon(CupertinoIcons.chevron_right, size: 12, color: colorScheme.onSurface.withValues(alpha: 0.2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumGridCard(BuildContext context, Map<String, dynamic> category, ThemeData theme) {
    final String? imagePath = category['imageUrl'] ?? category['mainImage'];
    final String categoryName = category['name'] ?? "Catégorie";
    final int itemCount = category['totalItems'] ?? category['items'] ?? 0;

    return GestureDetector(
      onTap: () => _showSubCategories(context, category),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))]
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: imagePath != null && imagePath.isNotEmpty
                  ? (imagePath.startsWith('http') ? Image.network(imagePath, fit: BoxFit.cover) : Image.asset(imagePath, fit: BoxFit.cover))
                  : Container(color: theme.colorScheme.onSurface.withValues(alpha: 0.05), child: const Icon(CupertinoIcons.photo, size: 40)),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.2), Colors.black.withValues(alpha: 0.8)],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 15, left: 15, right: 15,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(categoryName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                    Text("$itemCount articles", style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
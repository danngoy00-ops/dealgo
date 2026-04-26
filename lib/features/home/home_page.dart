import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Tes imports
import '../../widgets/headers/header.dart';
import '../../components/promo_carousel.dart';
import '../../widgets/product_card.dart';
import '../../widgets/product_card_grid.dart';
import '../../components/buttons/view_more_button.dart';
import '../../widgets/empty_state.dart';
import '../../components/auth_notice.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Stream<QuerySnapshot> _productsStream;
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _productsStream = FirebaseFirestore.instance
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots();
    
    _authStream = FirebaseAuth.instance.authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Harmonisation des couleurs avec ProfilePage
    final Color backgroundColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);
    final Color textColor = isDark ? Colors.white : Colors.black;
    final double minHeaderHeight = MediaQuery.of(context).padding.top + 65;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: backgroundColor, // Background harmonisé
        body: StreamBuilder<User?>(
          stream: _authStream,
          builder: (context, authSnapshot) {
            final bool isLoggedIn = authSnapshot.hasData;
            final String? uid = authSnapshot.data?.email; // On utilise l'email comme ID comme dans ProfilePage

            return StreamBuilder<QuerySnapshot>(
              stream: _productsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text("Erreur de chargement", style: TextStyle(color: textColor)));
                }

                final docs = snapshot.data?.docs ?? [];
                final bool isLoading = snapshot.connectionState == ConnectionState.waiting && docs.isEmpty;

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // 1. HEADER DYNAMIQUE
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _HomeHeaderDelegate(
                        maxHeight: 175,
                        minHeight: minHeaderHeight,
                        isLoggedIn: isLoggedIn, 
                      ),
                    ),

                    // 2. NOTICE D'AUTHENTIFICATION
                    const AuthNotice.sliver(),

                    // 3. CONTENU PRINCIPAL
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          const PromoCarousel(),
                          const SizedBox(height: 28),

                          // --- SECTION NOUVEAUTÉS ---
                          _buildSectionHeader("Nouveautés", textColor),
                          isLoading
                              ? const SizedBox(height: 220, child: Center(child: CupertinoActivityIndicator()))
                              : _buildHorizontalProductsFromDB(docs.take(8).toList()),

                          const SizedBox(height: 32),

                          // --- SECTION : VU RÉCEMMENT (Design harmonisé avec ProfilePage) ---
                          if (isLoggedIn && uid != null) ...[
                            _buildRecentlyViewedSection(uid, textColor),
                            const SizedBox(height: 32),
                          ],

                          _buildSectionHeader("Pour vous", textColor, showSeeAll: false),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),

                    // 4. GRILLE "POUR VOUS" (Design Minimaliste)
                    if (isLoading)
                      const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(60), child: CupertinoActivityIndicator()))
                    else if (docs.isEmpty)
                      const EmptyState.sliver(title: "Aucun article", message: "Revenez plus tard", icon: CupertinoIcons.bag_badge_minus)
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverGrid(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.86, // Ajusté pour un look plus "Premium"
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final data = docs[index].data() as Map<String, dynamic>;
                              data['id'] = docs[index].id; 
                              return ProductCardGrid(productData: data);
                            },
                            childCount: docs.length,
                          ),
                        ),
                      ),

                    // 5. BOUTON VOIR PLUS
                    if (docs.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: ViewMoreButton(title: "Voir plus d'articles", onPressed: () {}),
                        ),
                      ),

                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  // --- LOGIQUE DE LA PILE "VU RÉCEMMENT" ---
  Widget _buildRecentlyViewedSection(String email, Color textColor) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(email)
          .collection('recentlyViewed')
          .orderBy('viewedAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final recentDocs = snapshot.data!.docs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader("Consulté récemment", textColor, showSeeAll: false),
            Container(
              margin: const EdgeInsets.only(top: 10),
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: recentDocs.length,
                itemBuilder: (context, index) {
                  final data = recentDocs[index].data() as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCard(productData: data),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // --- HELPERS DE DESIGN ---
  Widget _buildSectionHeader(String title, Color textColor, {bool showSeeAll = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.5,
            ),
          ),
          if (showSeeAll)
            Text(
              "Tout voir",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.blueAccent.withOpacity(0.8),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHorizontalProductsFromDB(List<DocumentSnapshot> docs) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: docs.length,
        itemBuilder: (context, index) {
          final data = docs[index].data() as Map<String, dynamic>;
          data['id'] = docs[index].id;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ProductCard(productData: data),
          );
        },
      ),
    );
  }
}

// DELEGATE DU HEADER (Inchangé mais prêt pour l'intégration)
class _HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double maxHeight;
  final double minHeight;
  final bool isLoggedIn;

  _HomeHeaderDelegate({required this.maxHeight, required this.minHeight, required this.isLoggedIn});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final double currentHeight = (maxHeight - shrinkOffset).clamp(minHeight, maxHeight);
    return AppHeader(
      title: 'dealGO',
      currentHeight: currentHeight,
      maxHeight: maxHeight,
      minHeight: minHeight,
      isHome: true,
    );
  }

  @override double get maxExtent => maxHeight;
  @override double get minExtent => minHeight;
  @override bool shouldRebuild(covariant _HomeHeaderDelegate oldDelegate) => oldDelegate.isLoggedIn != isLoggedIn;
}
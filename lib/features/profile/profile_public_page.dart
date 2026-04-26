// lib/features/profile/pages/profile_public_page.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../widgets/headers/secondary_header.dart';
import '../../widgets/product_card.dart';
import '../../features/profile/profile_header_widget.dart'; // Vérifiez bien le chemin d'import

class ProfilePublicPage extends StatelessWidget {
  final String userEmail;

  const ProfilePublicPage({super.key, required this.userEmail});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(userEmail).snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const Scaffold(body: Center(child: Text("Utilisateur introuvable")));
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('products')
              .where('userEmail', isEqualTo: userEmail)
              .snapshots(),
          builder: (context, productSnapshot) {
            // Note: Le ProfileHeaderWidget extrait déjà products_count de la Map 'data'.
            // Mais pour être sûr que l'affichage public est à jour, on injecte 
            // le count du snapshot actuel dans la Map passée au widget.
            if (productSnapshot.hasData) {
              userData['products_count'] = productSnapshot.data!.docs.length;
            }

            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8),
              appBar: SecondaryHeader(
                title: userData['username'] ?? "Profil Vendeur",
                backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8),
                titleColor: textColor,
                actionIcon: CupertinoIcons.share,
                onActionPressed: () {
                  // Logique de partage
                },
              ),
              body: SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      
                      // CONFIGURATION DU HEADER (CORRIGÉE)
                      ProfileHeaderWidget(
                        data: userData, // Contient maintenant le products_count à jour
                        isUploading: false,
                        isVendorView: true, // Affiche les boutons S'abonner/Message
                        onEditProfile: (data) {}, 
                        onPickImage: (uid, url) {},
                      ),

                      const SizedBox(height: 25),
                      
                      _buildHeadline("Articles en vente", textColor),
                      
                      _buildUserProductsGrid(productSnapshot),

                      const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildHeadline(String title, Color color) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 15),
    child: Text(
      title, 
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5)
    ),
  );

  Widget _buildUserProductsGrid(AsyncSnapshot<QuerySnapshot> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CupertinoActivityIndicator());
    }

    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Text("Aucun article en vente.", 
            style: TextStyle(color: Colors.grey, fontSize: 13)),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.72,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: snapshot.data!.docs.length,
      itemBuilder: (context, index) {
        final productData = snapshot.data!.docs[index].data() as Map<String, dynamic>;
        return ProductCard(productData: productData);
      },
    );
  }
}
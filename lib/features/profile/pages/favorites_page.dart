import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../widgets/headers/secondary_header.dart';
import '../../../widgets/product_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../features/sell/sell_product_page.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Mes Favoris",
        titleColor: textColor,
        backgroundColor: bgColor,
        actionIcon: CupertinoIcons.plus_circle,
        onActionPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const SellProductPage())),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(FirebaseAuth.instance.currentUser?.email)
            .collection('favorites')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CupertinoActivityIndicator());

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const EmptyState(
              title: "C'est bien vide ici",
              message: "Enregistrez des articles pour les retrouver plus tard.",
              icon: CupertinoIcons.heart,
            );
          }
          
          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) => ProductCard(productData: snapshot.data!.docs[index].data() as Map<String, dynamic>),
          );
        },
      ),
    );
  }
}
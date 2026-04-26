import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../widgets/headers/secondary_header.dart';
import '../../../widgets/product_card.dart';
import '../../../widgets/empty_state.dart'; // Assurez-vous du chemin correct
import '../../sell/sell_product_page.dart';

class UserProductsPage extends StatelessWidget {
  const UserProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Mes annonces",
        titleColor: textColor,
        backgroundColor: bgColor,
        actionIcon: CupertinoIcons.plus_circle,
        onActionPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const SellProductPage())),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('products')
            .where('sellerEmail', isEqualTo: FirebaseAuth.instance.currentUser?.email)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CupertinoActivityIndicator());
          
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const EmptyState(
              title: "Aucune annonce",
              message: "Vous n'avez pas encore d'articles en vente.",
              icon: CupertinoIcons.square_list,
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(15),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, childAspectRatio: 0.7, crossAxisSpacing: 10, mainAxisSpacing: 10,
            ),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) => ProductCard(productData: snapshot.data!.docs[index].data() as Map<String, dynamic>),
          );
        },
      ),
    );
  }
}
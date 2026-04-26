import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../features/product/product_details_page.dart'; 

class ProductCard extends StatelessWidget {
  final Map<String, dynamic> productData;

  const ProductCard({
    super.key,
    required this.productData,
  });

  void _saveToHistory() async {
    final user = FirebaseAuth.instance.currentUser;
    final String? productId = productData['id']?.toString();
    
    if (user != null && productId != null) {
      try {
        final docRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('recentlyViewed')
            .doc(productId);

        await docRef.set({
          'id': productId,
          'title': productData['title'] ?? productData['name'] ?? 'Sans titre',
          'price': productData['price'] ?? 0,
          'images': productData['images'] ?? [],
          'category': productData['category'] ?? 'Général',
          'userId': productData['userId'],
          'viewedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Erreur historique : $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final String title = productData['title'] ?? productData['name'] ?? 'Sans titre';
    final price = productData['price']?.toString() ?? '0';
    final List images = productData['images'] ?? [];
    final String imageUrl = images.isNotEmpty ? images[0] : '';

    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white10 : Colors.black.withAlpha(13),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => _buildPlaceholder(isDark),
                            )
                          : _buildPlaceholder(isDark),
                    ),
                    Positioned.fill(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            _saveToHistory();
                            
                            // FORCE LE TYPE ICI AVANT LA NAVIGATION
                            final Map<String, dynamic> forcedData = Map<String, dynamic>.from(productData);

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProductDetailPage(
                                  productData: forcedData,
                                ),
                              ),
                            );
                          },
                          splashColor: theme.primaryColor.withAlpha(25),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "$price \$",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: theme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(bool isDark) {
    return Container(
      color: isDark ? Colors.white.withAlpha(13) : Colors.grey[200],
      child: Icon(
        Icons.image_not_supported_outlined,
        color: isDark ? Colors.white24 : Colors.grey[400],
      ),
    );
  }
}
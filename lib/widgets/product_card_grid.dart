import 'package:flutter/material.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// 1. On utilise le nom de fichier correct (sans le 's' si c'est ta structure)
import '../../features/product/product_details_page.dart'; 

class ProductCardGrid extends StatelessWidget {
  final Map<String, dynamic> productData; 
  final VoidCallback? onTap;

  final List<String> placeholderImages = const [
    'https://images.unsplash.com/photo-1542291026-7eec264c27ff?q=80&w=600&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1523275335684-37898b6baf30?q=80&w=600&auto=format&fit=crop',
  ];

  const ProductCardGrid({
    super.key,
    required this.productData, 
    this.onTap,
  });

  void _saveToHistory() async {
    final user = FirebaseAuth.instance.currentUser;
    final String? productId = productData['id']?.toString() ?? productData['uid']?.toString();
    
    if (user != null && productId != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('recentlyViewed')
            .doc(productId)
            .set({
          'id': productId,
          // Utilisation de 'name' ou 'title' selon ta structure Firestore
          'name': productData['name'] ?? productData['title'] ?? 'Sans titre',
          'price': productData['price'] ?? 0,
          'images': productData['images'] ?? [],
          'category': productData['category'] ?? 'Général',
          'viewedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Erreur historique grille: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    final String title = productData['name'] ?? productData['title'] ?? 'Sans titre';
    
    final dynamic rawPrice = productData['price'];
    final String price = "${rawPrice is num ? (rawPrice % 1 == 0 ? rawPrice.toInt() : rawPrice) : 0} \$";
    
    final List<dynamic> images = productData['images'] ?? [];
    
    final String displayImage = images.isNotEmpty 
        ? images[0] 
        : placeholderImages[Random().nextInt(placeholderImages.length)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 1.0,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isDark ? Colors.white10 : Colors.grey[100],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.network(
                      displayImage,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return _buildLoader(isDark);
                      },
                      errorBuilder: (context, error, stackTrace) => _buildError(),
                    ),
                  ),
                  
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          _saveToHistory();

                          if (onTap != null) onTap!();

                          // 2. NAVIGATION CORRIGÉE : ProductDetailPage et productData
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProductDetailPage(productData: productData),
                            ),
                          );
                        },
                        splashColor: colorScheme.primary.withValues(alpha: 0.1),
                        highlightColor: colorScheme.primary.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 8),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                price,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoader(bool isDark) {
    return Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(
            isDark ? Colors.white24 : Colors.black12,
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      color: Colors.grey.withValues(alpha: 0.1),
      child: const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.grey, size: 28),
      ),
    );
  }
}
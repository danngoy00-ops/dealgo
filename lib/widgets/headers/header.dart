import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Tes imports de projet
import '../../features/sell/sell_product_page.dart';
import '../../features/auth/auth_page.dart'; // Assure-toi que le chemin est correct
import '../../widgets/custom_dialogs.dart';

class AppHeader extends StatelessWidget {
  final String title;
  final double currentHeight;
  final double maxHeight;
  final double minHeight;
  final bool showFilter;
  final bool isHome;

  const AppHeader({
    super.key,
    required this.title,
    required this.currentHeight,
    required this.maxHeight,
    required this.minHeight,
    this.showFilter = false,
    this.isHome = false,
  });

  /// Gère l'accès à la publication via ton CustomDialogs
  void _handlePublishAction(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SellProductPage()),
      );
    } else {
      // Utilisation de ta BottomSheet personnalisée
      CustomDialogs.show(
        context,
        title: "Rejoignez l'aventure",
        message: "Vous devez être connecté pour publier une annonce sur dealGO.",
        icon: CupertinoIcons.person_crop_circle_badge_exclam,
        color: Theme.of(context).colorScheme.primary,
        buttonText: "Se connecter",
        onPressed: () {
          // Redirection vers ta page d'authentification
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AuthPage()),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    
    // t varie de 1.0 (étendu) à 0.0 (réduit)
    final double t = isHome 
        ? ((currentHeight - minHeight) / (maxHeight - minHeight)).clamp(0.0, 1.0) 
        : 0.0;

    return Container(
      height: currentHeight,
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top,
        left: 16, 
        right: 16, 
        bottom: 12,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24 * t)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.06 * (1 - t)),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Titre et icônes du haut (Uniquement en mode étendu)
          if (isHome && t > 0.1)
            Expanded(
              child: Opacity(
                opacity: ((t - 0.1) * 1.2).clamp(0.0, 1.0),
                child: _buildTopRow(context, scheme),
              ),
            ),
          
          if (isHome) SizedBox(height: 8 * t),

          // Barre de recherche avec boutons dynamiques
          Row(
            children: [
              Expanded(child: _buildSearchBar(context, scheme, isDark, t)),
              if (showFilter) ...[
                const SizedBox(width: 10),
                _buildSquareButton(
                  icon: CupertinoIcons.slider_horizontal_3,
                  scheme: scheme,
                  isDark: isDark,
                  onTap: () => debugPrint("Filtres cliqués"),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopRow(BuildContext context, ColorScheme scheme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [scheme.primary, scheme.primary.withValues(alpha: 0.7)],
          ).createShader(Offset.zero & bounds.size),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 26, 
              fontWeight: FontWeight.w900, 
              color: Colors.white, 
              letterSpacing: -1.0
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCircleIcon(CupertinoIcons.bell, scheme, () {}),
              const SizedBox(width: 8),
              _buildCircleIcon(
                CupertinoIcons.add, 
                scheme, 
                () => _handlePublishAction(context)
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context, ColorScheme scheme, bool isDark, double t) {
    final Color dividerColor = scheme.onSurface.withValues(alpha: isDark ? 0.1 : 0.08);
    // Les icônes internes n'apparaissent que si le header est réduit (t < 0.4)
    final bool showInternalActions = !isHome || t < 0.4;

    return Container(
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: dividerColor, width: 1.2),
      ),
      child: Row(
        children: [
          // Zone de clic pour la recherche
          Expanded(
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/search'),
              borderRadius: BorderRadius.horizontal(
                left: const Radius.circular(23),
                right: Radius.circular(showInternalActions ? 0 : 23),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.search, color: scheme.primary, size: 18),
                    const SizedBox(width: 10),
                    const Text(
                      "Rechercher sur dealGO", 
                      style: TextStyle(color: Colors.grey, fontSize: 14)
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          if (showInternalActions) ...[
            // Barre séparatrice verticale
            Container(height: 20, width: 1.2, color: dividerColor),
            
            _buildSmallAction(
              CupertinoIcons.bell, 
              scheme.onSurface.withValues(alpha: 0.5), 
              () {}
            ),
            
            // Bouton d'ajout (identique au header)
            _buildSmallAction(
              CupertinoIcons.add, 
              scheme.onSurface.withValues(alpha: 0.7), 
              () => _handlePublishAction(context)
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }

  // --- Widgets de base ---

  Widget _buildCircleIcon(IconData icon, ColorScheme scheme, VoidCallback onTap) {
    return Material(
      color: scheme.onSurface.withValues(alpha: 0.05),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 38, height: 38, 
          child: Icon(icon, size: 18, color: scheme.onSurface)
        ),
      ),
    );
  }

  Widget _buildSmallAction(IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }

  Widget _buildSquareButton({
    required IconData icon, 
    required ColorScheme scheme, 
    required bool isDark, 
    required VoidCallback onTap
  }) {
    return Container(
      height: 46, width: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.1 : 0.08), 
          width: 1.2
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Icon(icon, color: scheme.onSurface.withValues(alpha: 0.8), size: 20),
      ),
    );
  }
}
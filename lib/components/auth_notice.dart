// lib/components/auth_notice.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../features/auth/auth_page.dart';

class AuthNotice extends StatelessWidget {
  /// Si [isSliver] est vrai, le composant se wrappe dans un SliverToBoxAdapter
  final bool isSliver;

  const AuthNotice({super.key}) : isSliver = false;
  const AuthNotice.sliver({super.key}) : isSliver = true;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. Masquer le widget si l'utilisateur est déjà connecté
        if (snapshot.hasData) {
          return isSliver 
              ? const SliverToBoxAdapter(child: SizedBox.shrink()) 
              : const SizedBox.shrink();
        }

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final primaryColor = theme.primaryColor;

        // 2. Structure visuelle épurée et moderne
        final content = Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            // Utilisation de .withValues pour éviter les dépréciations
            color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF5F5F7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)
            ),
          ),
          child: Row(
            children: [
              // Cercle d'icône décoratif
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.person_crop_circle_badge_plus, 
                  color: primaryColor, 
                  size: 20
                ),
              ),
              const SizedBox(width: 12),
              
              // Zone de texte
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Rejoignez dealGO",
                      style: TextStyle(
                        fontSize: 14, 
                        fontWeight: FontWeight.bold, 
                        color: isDark ? Colors.white : Colors.black,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Connectez-vous pour publier.",
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54, 
                        fontSize: 12, 
                      ),
                    ),
                  ],
                ),
              ),
              
              // Bouton d'action (Corrected for Flutter 3.28+)
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                color: isDark ? Colors.white : Colors.black,
                borderRadius: BorderRadius.circular(20),
                // Remplacement de minSize par minimumSize
                minimumSize: Size.zero, 
                onPressed: () => Navigator.push(
                  context,
                  CupertinoPageRoute(builder: (context) => const AuthPage()),
                ),
                child: Text(
                  "Connexion",
                  style: TextStyle(
                    fontSize: 12, 
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );

        // 3. Gestion du mode d'affichage (Sliver ou standard)
        return isSliver ? SliverToBoxAdapter(child: content) : content;
      },
    );
  }
}
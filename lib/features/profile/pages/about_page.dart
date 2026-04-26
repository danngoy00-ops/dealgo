import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../widgets/headers/secondary_header.dart';
import '../../../core/config/theme.dart'; // Importez votre fichier de thème pour l'extension

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Récupération sécurisée du thème et de l'extension
    final theme = Theme.of(context);
    final appExt = AppThemeExtension.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: SecondaryHeader(
        title: "À propos",
        actionIcon: CupertinoIcons.info,
        backgroundColor: theme.scaffoldBackgroundColor,
        titleColor: isDark ? Colors.white : Colors.black,
        onActionPressed: () {},
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            children: [
              const SizedBox(height: 30),
              
              // LOGO UTILISANT LA COULEUR PRIMAIRE DU THÈME
              Container(
                height: 100, width: 100,
                decoration: BoxDecoration(
                  color: theme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(CupertinoIcons.rocket_fill, size: 50, color: theme.primaryColor),
              ),
              
              const SizedBox(height: 20),
              Text("MarketEase", style: theme.textTheme.displayLarge),
              Text("Version 1.0.0", style: theme.textTheme.bodyMedium),
              
              const SizedBox(height: 40),

              // SECTION UTILISANT L'EXTENSION (SIGNATURE VENDEUR)
              _buildSpecialCard(
                context,
                "Engagement Qualité",
                "Nous vérifions chaque vendeur pour garantir une expérience d'achat premium et sécurisée.",
                appExt.sellerSignature!,
                appExt.sellerBackground!,
              ),

              const SizedBox(height: 25),
              _buildSectionTitle(context, "Notre Mission"),
              _buildStandardCard(
                context, 
                "Offrir une plateforme intuitive où la confiance est le pilier central de chaque transaction.",
                isDark
              ),

              const SizedBox(height: 25),
              _buildSectionTitle(context, "Légal"),
              _buildLinkTile(context, CupertinoIcons.doc_text_fill, "Conditions d'Utilisation", isDark),
              _buildLinkTile(context, CupertinoIcons.lock_shield_fill, "Confidentialité", isDark),
              
              const SizedBox(height: 50),
              Text("© 2026 MarketEase Pro", style: theme.textTheme.bodySmall),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12, left: 4),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }

  // CARTE UTILISANT TON EXTENSION PERSONNALISÉE
  Widget _buildSpecialCard(BuildContext context, String title, String text, Color accent, Color bg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.star_fill, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 10),
          Text(text, style: TextStyle(color: accent.withOpacity(0.8), fontSize: 14, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildStandardCard(BuildContext context, String text, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
    );
  }

  Widget _buildLinkTile(BuildContext context, IconData icon, String label, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).primaryColor, size: 22),
        title: Text(label, style: const TextStyle(fontSize: 15)),
        trailing: const Icon(CupertinoIcons.chevron_right, size: 14),
        onTap: () {},
      ),
    );
  }
}
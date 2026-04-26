import 'package:flutter/material.dart';

class AppColors {
  // Couleurs Principales (Extraites du Logo)
  static const Color primary = Color.fromARGB(255, 189, 124, 27); // L'orange corail du texte "DEALGO"
  static const Color primaryDark = Color(0xFFE64A19); // Une version plus sombre pour les états pressés
  
  // Accentuation (Le jaune/doré du panier)
  static const Color accent = Color(0xFFFFD54F);  
  
  // La "petite teinte de bleu" pour le fond ou les surfaces secondaires
  // (Utilisation d'un bleu très léger, presque gris-bleu, pour le contraste)
  static const Color background = Color.fromARGB(255, 246, 249, 253); 
  static const Color surface = Colors.white;

  // Texte
  static const Color textPrimary = Color(0xFF263238); // Bleu-gris très foncé pour plus de premium
  static const Color textSecondary = Color(0xFF546E7A);
  static const Color textHint = Color(0xFF90A4AE);

  // Status & Feedback
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFB300);

  // Bordures et Diviseurs
  static const Color border = Color(0xFFCFD8DC);
  static const Color divider = Color(0xFFECEFF1);
}
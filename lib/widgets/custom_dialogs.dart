
import 'package:flutter/material.dart';

class CustomDialogs {
  /// --- 1. MODALE STYLE BOTTOM SHEET (Standard) ---
  /// Utilisée pour les formulaires, l'édition de profil, etc.
  static void show(
    BuildContext context, {
    String? title,
    String? message,
    IconData? icon,
    Color? color,
    Color? backgroundColor,
    Color? titleColor,
    String buttonText = "Continuer",
    VoidCallback? onPressed,
    bool isDismissible = true,
    Widget? child,
  }) {
    showModalBottomSheet(
      context: context,
      isDismissible: isDismissible,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true, // IMPORTANT : Affiche la modale au-dessus de tout
      builder: (context) => Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: BoxDecoration(
          color: backgroundColor ?? Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min, // S'adapte à la taille du contenu
            children: [
              // Indicateur visuel de drag (petit trait gris)
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              if (child != null)
                child
              else ...[
                if (icon != null) Icon(icon, size: 70, color: color ?? Colors.blue),
                const SizedBox(height: 16),
                if (title != null)
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      letterSpacing: -0.5,
                      color: titleColor ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black),
                    ),
                  ),
                const SizedBox(height: 12),
                if (message != null)
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                const SizedBox(height: 32),
                _buildPrimaryButton(context, buttonText, color, onPressed),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// --- 2. MODALE STYLE FLOTTANT (Popup centrale) ---
  /// Idéale pour les confirmations (Déconnexion, Supprimer) ou Alertes.
  static void showFloating(
    BuildContext context, {
    String? title,
    String? message,
    IconData? icon,
    Color? color,
    Color? backgroundColor,
    String buttonText = "Fermer",
    VoidCallback? onPressed,
    Widget? child,
  }) {
    showDialog(
      context: context,
      useRootNavigator: true,
      builder: (context) => Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: backgroundColor ?? Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Material( // Nécessaire pour que les boutons et textes s'affichent correctement
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (child != null)
                  child
                else ...[
                  if (icon != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: (color ?? Colors.blue).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 40, color: color ?? Colors.blue),
                    ),
                  const SizedBox(height: 20),
                  if (title != null)
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5),
                    ),
                  if (message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildPrimaryButton(context, buttonText, color, onPressed),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// --- HELPER : BOUTON PRINCIPAL ---
  static Widget _buildPrimaryButton(BuildContext context, String text, Color? color, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color ?? Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        onPressed: () {
          Navigator.pop(context); // Ferme toujours la modale
          if (onPressed != null) onPressed();
        },
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }
}
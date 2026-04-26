import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final String title;
  final String message;
  final IconData? icon;
  final String? buttonText;
  final VoidCallback? onAction;
  final bool isSliver;

  // Constructeur standard
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = CupertinoIcons.tray,
    this.buttonText,
    this.onAction,
  }) : isSliver = false;

  // Constructeur pour les listes en mode Sliver (CustomScrollView)
  const EmptyState.sliver({
    super.key,
    required this.title,
    required this.message,
    this.icon = CupertinoIcons.tray,
    this.buttonText,
    this.onAction,
  }) : isSliver = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icône stylisée
            if (icon != null)
              Icon(
                icon,
                size: 80,
                color: colorScheme.primary.withValues(alpha: 0.2),
              ),
            const SizedBox(height: 24),
            
            // Titre
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            
            // Message de description
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            
            // Bouton d'action (affiché uniquement si buttonText n'est pas nul)
            if (buttonText != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    buttonText!,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );

    if (isSliver) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: content,
      );
    }
    
    return content;
  }
}
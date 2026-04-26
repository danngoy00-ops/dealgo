import 'package:flutter/material.dart';

class SecondaryHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final IconData actionIcon;
  final VoidCallback onActionPressed;
  final Color backgroundColor;
  final Color titleColor;
  final bool showBackButton; // Paramètre pour corriger l'erreur

  const SecondaryHeader({
    super.key,
    required this.title,
    required this.actionIcon,
    required this.onActionPressed,
    required this.backgroundColor,
    required this.titleColor,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: titleColor,
          fontSize: 18,
        ),
      ),
      centerTitle: true,
      backgroundColor: backgroundColor,
      elevation: 0,
      
      // Utilisation du paramètre pour afficher/masquer le retour
      leading: (showBackButton && Navigator.canPop(context))
          ? IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded, 
                color: titleColor, 
                size: 20
              ),
              onPressed: () => Navigator.pop(context),
            )
          : null,

      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Container(
          color: isDark 
              ? Colors.white.withValues(alpha: 0.08) 
              : Colors.black.withValues(alpha: 0.05),
          height: 1.0,
        ),
      ),

      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12.0),
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark 
                    ? Colors.white.withValues(alpha: 0.06) 
                    : Colors.black.withValues(alpha: 0.04),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(actionIcon, color: titleColor, size: 18),
                onPressed: onActionPressed,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1.0);
}
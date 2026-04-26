
import 'package:flutter/material.dart';

class TabIcon extends StatelessWidget {
  final IconData icon; // Icône de contour
  final IconData activeIcon; // Icône remplie
  final bool focused;
  final String label;

  const TabIcon({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.focused,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    // --- RÉCUPÉRATION DES COULEURS DEPUIS LE THÈME ---
    final theme = Theme.of(context);
    
    // Le 'primary' de votre ColorScheme (Défini dans lightTheme et darkTheme)
    final Color activeColor = theme.colorScheme.primary; 
    
    // Le 'unselectedItemColor' que vous avez défini dans vos BottomNavigationBarThemeData
    final Color inactiveColor = theme.bottomNavigationBarTheme.unselectedItemColor ?? Colors.grey;

    final Color currentColor = focused ? activeColor : inactiveColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // --- ANIMATION COMBINÉE DE L'ICÔNE ---
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: focused ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOutCubic,
          builder: (context, value, child) {
            final double translateY = value * -2.0;

            return Transform.translate(
              offset: Offset(0, translateY),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 1. Icône Contour (Inactive)
                  Opacity(
                    opacity: 1.0 - value, 
                    child: Icon(icon, size: 23, color: inactiveColor),
                  ),

                  // 2. Icône Remplie (Active)
                  Opacity(
                    opacity: value,
                    child: Icon(activeIcon, size: 23, color: activeColor),
                  ),
                ],
              ),
            );
          },
        ),
        
        const SizedBox(height: 5),
        
        // --- TEXTE DE L'ONGLET ---
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: currentColor,
            fontWeight: focused ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.2,
          ),
        ),

        const SizedBox(height: 3),

        // --- PETIT POINT INDICATEUR (DOT) ANIMÉ ---
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: focused ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: activeColor,
                  shape: BoxShape.circle,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
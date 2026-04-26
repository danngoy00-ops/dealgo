import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ProductMenuWidget extends StatelessWidget {
  final VoidCallback onShare;
  final VoidCallback onReport;

  const ProductMenuWidget({
    super.key,
    required this.onShare,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 40,
          width: 40, // Largeur fixe pour rester circulaire
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white10, width: 0.5),
          ),
          child: Theme(
            // On utilise un Theme local pour forcer la couleur de fond du menu surgissant
            data: Theme.of(context).copyWith(
              cardColor: const Color(0xFF1E1E1E), 
            ),
            child: PopupMenuButton<String>(
              // Supprimez 'backgroundColor' d'ici s'il y était, 
              // car il n'existe pas sur toutes les versions de PopupMenuButton
              padding: EdgeInsets.zero,
              icon: const Icon(CupertinoIcons.ellipsis_vertical, size: 18, color: Colors.white),
              offset: const Offset(0, 45),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              onSelected: (value) {
                if (value == 'share') onShare();
                if (value == 'report') onReport();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'share',
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.share, color: Colors.white70, size: 18),
                      SizedBox(width: 10),
                      Text("Partager", style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.flag, color: Colors.redAccent, size: 18),
                      SizedBox(width: 10),
                      Text("Signaler", style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
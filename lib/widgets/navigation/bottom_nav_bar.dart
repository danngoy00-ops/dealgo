// ignore_file: use_build_context_synchronously
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/config/tab_icon.dart';
import '../../../core/config/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  // Formate l'email pour Firestore (identique à MessagesPage)
  String _safeKey(String? email) => email?.replaceAll('.', '_') ?? "";

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final navBarTheme = theme.bottomNavigationBarTheme;
    final user = FirebaseAuth.instance.currentUser;
    final String? currentUserEmail = user?.email;

    final Color navBarColor = navBarTheme.backgroundColor ?? theme.colorScheme.surface;
    final Color borderColor = theme.colorScheme.onSurface.withValues(alpha: 0.08);

    return Container(
      height: 65 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: navBarColor,
        border: Border(
          top: BorderSide(color: borderColor, width: 0.5),
        ),
      ),
      child: Theme(
        data: theme.copyWith(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: (index) async {
            if (index == currentIndex) return;

            if ((index == 3 || index == 4) && user == null) {
              HapticFeedback.lightImpact(); 
              final dynamic result = await Navigator.pushNamed(context, '/auth');
              if (result == true || FirebaseAuth.instance.currentUser != null) {
                onTap(index);
              }
              return; 
            }

            HapticFeedback.selectionClick();
            onTap(index);
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: navBarTheme.selectedItemColor,
          unselectedItemColor: navBarTheme.unselectedItemColor,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          selectedFontSize: 0,
          unselectedFontSize: 0,
          items: [
            _buildItem(0, CupertinoIcons.house, CupertinoIcons.house_fill, "Accueil"),
            _buildItem(1, CupertinoIcons.square_grid_2x2, CupertinoIcons.square_grid_2x2_fill, "Catégories"),
            _buildItem(2, CupertinoIcons.bag, CupertinoIcons.bag_fill, "Boutique"),
            
            // --- ONGLET MESSAGES AVEC BADGE DYNAMIQUE ---
            BottomNavigationBarItem(
              icon: StreamBuilder<QuerySnapshot>(
                // Écoute toutes les conversations où l'utilisateur a des messages non lus > 0
                stream: currentUserEmail == null 
                  ? const Stream.empty() 
                  : FirebaseFirestore.instance
                    .collection('conversations')
                    .where('participants', arrayContains: currentUserEmail)
                    .snapshots(),
                builder: (context, snapshot) {
                  int totalUnread = 0;
                  
                  if (snapshot.hasData) {
                    final key = _safeKey(currentUserEmail);
                    for (var doc in snapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final int count = data['unreadCount']?[key] ?? 0;
                      
                      // On n'ajoute au badge que si le dernier message n'est pas de nous
                      if (data['lastSenderId'] != currentUserEmail) {
                        totalUnread += count;
                      }
                    }
                  }

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      TabIcon(
                        icon: CupertinoIcons.chat_bubble_2,
                        activeIcon: CupertinoIcons.chat_bubble_2_fill,
                        focused: currentIndex == 3,
                        label: "Messages",
                      ),
                      if (totalUnread > 0)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: AppColors.primary, // Utilise ta couleur de marque
                              shape: BoxShape.circle,
                              border: Border.all(color: navBarColor, width: 1.5),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 12,
                              minHeight: 12,
                            ),
                            child: Center(
                              child: Text(
                                totalUnread > 9 ? "9+" : totalUnread.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 7,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              label: '',
            ),
            
            _buildItem(4, CupertinoIcons.person, CupertinoIcons.person_fill, "Profil"),
          ],
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildItem(int index, IconData icon, IconData activeIcon, String label) {
    return BottomNavigationBarItem(
      icon: TabIcon(
        icon: icon,
        activeIcon: activeIcon,
        focused: currentIndex == index,
        label: label,
      ),
      label: '', 
    );
  }
}
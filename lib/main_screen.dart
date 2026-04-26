import 'package:flutter/material.dart';
import 'features/home/home_page.dart';
import 'features/categories/categories_page.dart'; // N'oublie pas d'importer la nouvelle page
import 'features/shop/shop_page.dart';
import 'features/messages/messages_page.dart';
import 'features/profile/profile_page.dart';
import 'widgets/navigation/bottom_nav_bar.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  // L'ordre doit correspondre EXACTEMENT aux items de ta BottomNavBar
  final List<Widget> _pages = [
    const HomePage(),       // Index 0 : Accueil
    const CategoriesPage(), // Index 1 : Catégories (Nouvelle page)
    const ShopPage(),       // Index 2 : Boutique
    const MessagesPage(),   // Index 3 : Messages
    const ProfilePage(),    // Index 4 : Profil
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // extendBody est crucial si ta barre est transparente ou avec un effet flou
      extendBody: true, 
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}
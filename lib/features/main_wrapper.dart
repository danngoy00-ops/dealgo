import 'package:flutter/material.dart';
import 'home/home_page.dart';
import 'shop/shop_page.dart';        // Import de la boutique
import 'messages/messages_page.dart'; // Import des messages
import 'profile/profile_page.dart';   // Import du profil
import '../widgets/navigation/bottom_nav_bar.dart';

class MainWrapper extends StatefulWidget {
  const MainWrapper({super.key});

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper> {
  int _currentIndex = 0;

  // L'ordre doit correspondre à ton CustomBottomNavBar (index 0 à 3)
  final List<Widget> _pages = [
    const HomePage(),      // index 0
    const ShopPage(),      // index 1
    const MessagesPage(),  // index 2
    const ProfilePage(),   // index 3
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // extendBody: true est indispensable pour voir le flou sous la barre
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
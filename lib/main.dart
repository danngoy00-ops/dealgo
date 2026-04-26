import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

// Tes imports de pages
import 'package:dealgo/main_screen.dart';
import 'features/auth/auth_page.dart';
import 'features/auth/reset_password_form_page.dart'; 
import 'features/profile/profile_page.dart'; 
import 'features/shop/shop_page.dart'; 
import 'core/services/search_service.dart'; // CORRECTION : Importe la PAGE UI
import 'core/config/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialisation de Firebase
  await Firebase.initializeApp();

  // IMPORTATION : À lancer une fois pour synchroniser Firestore, puis à commenter.
  // await importCategoriesToFirestore();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  void _initDeepLinks() {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      // Logique utilisateur ici
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'dealGO',
      debugShowCheckedModeBanner: false,
      
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, 
      
      initialRoute: '/',
      onGenerateRoute: (settings) {
        if (settings.name != null && settings.name!.contains('reset-password')) {
          final uri = Uri.parse(settings.name!);
          final oobCode = uri.queryParameters['oobCode'];
          
          if (oobCode != null) {
            return MaterialPageRoute(
              builder: (context) => ResetPasswordFormPage(oobCode: oobCode),
            );
          }
        }
        return null;
      },
      routes: {
        '/': (context) => const MainScreen(),
        '/auth': (context) => const AuthPage(),
        '/profile': (context) => const ProfilePage(), 
        '/shop': (context) => const ShopPage(),
        '/search': (context) => const SearchPage(), // FIX : Utilise SearchPage (le Widget)
      },
    );
  }
}

/// Fonction pour peupler Firestore
Future<void> importCategoriesToFirestore() async {
  final firestore = FirebaseFirestore.instance;

  final List<Map<String, dynamic>> categories = [
    {
      "name": "Électronique",
      "items": "850",
      "imageUrl": "assets/images/electronique.png",
      "subCategories": [
        {"name": "Smartphones"},
        {"name": "Ordinateurs"},
        {"name": "Tablettes"},
        {"name": "Téléviseurs"},
        {"name": "Accessoires & Audio"}
      ],
    },
    {
      "name": "Véhicules",
      "items": "420",
      "imageUrl": "assets/images/vehicules.png",
      "subCategories": [
        {"name": "Voitures"},
        {"name": "Motos & Scooters"},
        {"name": "Pièces de rechange"},
        {"name": "Engins Lourds"}
      ],
    },
    {
      "name": "Immobilier",
      "items": "150",
      "imageUrl": "assets/images/immobilier.png",
      "subCategories": [
        {"name": "Vente Maison"},
        {"name": "Location"},
        {"name": "Terrains & Parcelles"},
        {"name": "Bureaux & Commerces"}
      ],
    },
    {
      "name": "Mode",
      "items": "1.2k",
      "imageUrl": "assets/images/mode.png",
      "subCategories": [
        {"name": "Vêtements Homme"},
        {"name": "Vêtements Femme"},
        {"name": "Chaussures"},
        {"name": "Montres & Bijoux"}
      ],
    },
    {
      "name": "Maison",
      "items": "640",
      "imageUrl": "assets/images/home.png",
      "subCategories": [
        {"name": "Meubles"},
        {"name": "Électroménager"},
        {"name": "Décoration"},
        {"name": "Cuisine"}
      ],
    },
    {
      "name": "Services",
      "items": "310",
      "imageUrl": "assets/images/services.png",
      "subCategories": [
        {"name": "Bâtiment & Travaux"},
        {"name": "Cours & Formations"},
        {"name": "Informatique"},
        {"name": "Offres d'emploi"}
      ],
    },
  ];

  try {
    for (var cat in categories) {
      String docId = cat['name'].toString().toLowerCase();
      await firestore.collection('categories').doc(docId).set(cat);

      for (var sub in cat['subCategories']) {
        String subId = "${cat['name']}_${sub['name']}".toLowerCase().replaceAll(' ', '_');
        await firestore.collection('subcategories').doc(subId).set({
          "name": sub['name'],
          "parentCategory": cat['name']
        });
      }
    }
    debugPrint("✅ dealGO : Catégories synchronisées avec Firestore.");
  } catch (e) {
    debugPrint("❌ Erreur d'importation : $e");
  }
}
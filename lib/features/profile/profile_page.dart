// ignore_for_file: use_build_context_synchronously
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../../widgets/headers/secondary_header.dart';
import '../sell/sell_product_page.dart';
import '../../widgets/custom_dialogs.dart';
import '../../widgets/product_card.dart';
import 'profile_header_widget.dart';

import 'pages/user_product_page.dart';
import 'pages/address_page.dart';
import 'pages/favorites_page.dart';
import 'pages/orders_page.dart';
import 'pages/settings_page.dart';
import 'pages/about_page.dart';
import 'pages/help_page.dart';
import 'pages/notifications_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isUploading = false;
  final String _imgBBKey = "5bfc1231561c5cdd90f46f9f2c329b0c";

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color primaryColor = theme.primaryColor;

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
        }
        if (!authSnapshot.hasData) return const Scaffold(body: Center(child: Text("Non connecté")));

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(authSnapshot.data!.email).snapshots(),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
            }

            final userData = userSnapshot.data!.data() as Map<String, dynamic>;
            final bool isAdmin = (userData['role'] == 'admin');

            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8),
              appBar: SecondaryHeader(
                title: "Espace Personnel",
                actionIcon: CupertinoIcons.settings,
                backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8),
                titleColor: textColor,
                onActionPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (context) => const SettingsPage())),
              ),
              body: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      
                      // APPEL DU WIDGET HEADER (Corrigé)
                      ProfileHeaderWidget(
                        data: userData,
                        isUploading: _isUploading,
                        onEditProfile: (data) => _showEditProfileDialog(context, data),
                        onPickImage: (uid, url) => _showPickImageDialog(context, uid, url),
                      ),

                      const SizedBox(height: 15),

                      _buildHeadline("Ma Boutique", textColor),
                      _buildModernCard(CupertinoIcons.plus_circle_fill, "Déposer une annonce", "Mettre un article en vente", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const SellProductPage())), isDark, primaryColor),
                      _buildModernCard(CupertinoIcons.square_list, "Mes annonces", "Gérer mes articles en vente", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const UserProductsPage())), isDark, primaryColor),
                      _buildModernCard(CupertinoIcons.bag, "Mes commandes", "Suivre mes achats et ventes", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const OrdersPage())), isDark, primaryColor),
                      _buildModernCard(CupertinoIcons.bell, "Notifications", "Mes alertes et messages", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const NotificationsPage())), isDark, primaryColor),
                      
                      if (isAdmin) _buildModernCard(CupertinoIcons.shield_fill, "Admin", "Panel d'administration", () {}, isDark, Colors.amber),

                      const SizedBox(height: 10),

                      _buildHeadline("Préférences", textColor),
                      _buildModernCard(CupertinoIcons.heart, "Favoris", "Articles sauvegardés", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const FavoritesPage())), isDark, primaryColor),
                      _buildModernCard(CupertinoIcons.map, "Adresse", "Lieu de livraison par défaut", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const AddressPage())), isDark, primaryColor),

                      _buildRecentlyViewedSection(authSnapshot.data!.email!, textColor, isDark),

                      const SizedBox(height: 10),

                      _buildHeadline("Assistance", textColor),
                      _buildModernCard(CupertinoIcons.question_circle, "Aide & Contact", "FAQ et support client", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const HelpPage())), isDark, primaryColor),
                      _buildModernCard(CupertinoIcons.doc_text, "À propos", "Conditions et confidentialité", 
                        () => Navigator.push(context, CupertinoPageRoute(builder: (c) => const AboutPage())), isDark, primaryColor),
                      
                      _buildModernCard(CupertinoIcons.power, "Déconnexion", "Quitter votre session", 
                        () => _handleLogout(context), isDark, Colors.redAccent, textColor: Colors.redAccent),

                      const SizedBox(height: 140), 
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- LOGIQUE DE DÉCONNEXION ---
  void _handleLogout(BuildContext context) {
    CustomDialogs.showFloating(
      context,
      title: "Déconnexion",
      icon: CupertinoIcons.power,
      color: Colors.redAccent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          const Text("Voulez-vous vraiment vous déconnecter ?", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: Colors.redAccent,
              borderRadius: BorderRadius.circular(15),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (mounted) {
                  Navigator.of(context, rootNavigator: true).pop();
                  Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
                }
              },
              child: const Text("Se déconnecter", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
              child: const Text("Annuler", style: TextStyle(color: Colors.grey, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  // --- MODALE ÉDITION ---
  void _showEditProfileDialog(BuildContext context, Map<String, dynamic> userData) {
    final nameCtrl = TextEditingController(text: userData['name']);
    final usernameCtrl = TextEditingController(text: userData['username'] ?? "");
    final bioCtrl = TextEditingController(text: userData['bio'] ?? "");
    final isDark = Theme.of(context).brightness == Brightness.dark;

    CustomDialogs.show(
      context, 
      title: "Modifier le profil", 
      child: Column(
        children: [
          const SizedBox(height: 10),
          _buildTextField("Nom complet", nameCtrl, CupertinoIcons.person, isDark),
          const SizedBox(height: 15),
          _buildTextField("Nom d'utilisateur", usernameCtrl, CupertinoIcons.at, isDark),
          const SizedBox(height: 15),
          _buildTextField("Bio", bioCtrl, CupertinoIcons.doc_text, isDark, maxLines: 3),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(15),
              onPressed: () async {
                await FirebaseFirestore.instance.collection('users').doc(userData['email']).update({
                  'name': nameCtrl.text.trim(),
                  'username': usernameCtrl.text.trim(),
                  'bio': bioCtrl.text.trim(),
                });
                if (mounted) Navigator.pop(context);
              },
              child: const Text("Enregistrer", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 10),
        ],
      )
    );
  }

  Widget _buildRecentlyViewedSection(String email, Color textColor, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(email).collection('recentlyViewed').orderBy('viewedAt', descending: true).limit(8).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            _buildHeadline("Consulté récemment", textColor),
            SizedBox(
              height: 210,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final productData = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                  return Padding(padding: const EdgeInsets.only(right: 10), child: ProductCard(productData: productData));
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTextField(String label, TextEditingController ctrl, IconData icon, bool isDark, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          maxLines: maxLines,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: Colors.grey),
            filled: true,
            fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildModernCard(IconData icon, String title, String subtitle, VoidCallback onTap, bool isDark, Color iconColor, {Color? textColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(15)),
          child: Row(
            children: [
              Container(
                height: 44, width: 44,
                decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor ?? (isDark ? Colors.white : Colors.black))),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
              Icon(CupertinoIcons.chevron_right, size: 12, color: Colors.grey.withValues(alpha: 0.4)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeadline(String title, Color color) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
    child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5)),
  );

  void _showPickImageDialog(BuildContext context, String uid, String? current) {
    CustomDialogs.show(context, title: "Ma photo", child: Column(children: [
      ListTile(leading: const Icon(CupertinoIcons.camera), title: const Text("Appareil photo"), onTap: () => _pickAndUploadImage(uid, ImageSource.camera)),
      ListTile(leading: const Icon(CupertinoIcons.photo), title: const Text("Galerie"), onTap: () => _pickAndUploadImage(uid, ImageSource.gallery)),
    ]));
  }

  Future<void> _pickAndUploadImage(String docId, ImageSource s) async {
    Navigator.of(context, rootNavigator: true).pop();
    final f = await ImagePicker().pickImage(source: s, imageQuality: 50);
    if (f == null) return;
    setState(() => _isUploading = true);
    try {
      final req = http.MultipartRequest('POST', Uri.parse('https://api.imgbb.com/1/upload?key=$_imgBBKey'));
      req.files.add(await http.MultipartFile.fromPath('image', f.path));
      final res = await req.send();
      if (res.statusCode == 200) {
        final d = jsonDecode(await res.stream.bytesToString());
        await FirebaseFirestore.instance.collection('users').doc(docId).update({'profileImageUrl': d['data']['url']});
      }
    } catch(e) { debugPrint(e.toString()); }
    finally { if (mounted) setState(() => _isUploading = false); }
  }
}
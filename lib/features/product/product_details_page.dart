// ignore_file: use_build_context_synchronously
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:geolocator/geolocator.dart';

import '../../core/config/app_colors.dart';
import '../../widgets/product_card.dart';
import '../../features/auth/auth_page.dart';
import '../../features/sell/sell_product_page.dart';
import '../../widgets/custom_dialogs.dart';
import '../../features/messages/chat_room_page.dart';

class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> productData;

  const ProductDetailPage({super.key, required this.productData});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool _isFavorite = false;
  bool _isFollowing = false;
  bool _isAdmin = false;
  bool _isInitializingChat = false;
  String? _existingConversationId; 
  Map<String, dynamic>? _sellerData;
  double? _calculatedDistance;
  final String? _currentUser = FirebaseAuth.instance.currentUser?.email;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const Color darkCardColor = Color(0xFF1E1E1E);
  static const Color darkBgColor = Color(0xFF121212);

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr_FR', null);
    timeago.setLocaleMessages('fr', timeago.FrMessages());
    _chargerDonneesInitiales();
    _enregistrerConsultationRecente();
    _verifierSiChatExiste(); 
    _calculerDistance();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // --- HELPER FORMAT PRIX (SANS CONVERSION) ---
  String _formatPrice(dynamic price, String currency) {
    if (price == null) return "0";
    
    double p = price is num ? price.toDouble() : double.tryParse(price.toString()) ?? 0.0;
    
    // On garde la valeur brute, on change juste le formatage visuel selon la devise
    if (currency == "CDF") {
      final formatter = NumberFormat("#,###", "fr_FR");
      return formatter.format(p);
    }

    // Pour USD, on retire le .0 si c'est un entier
    return p % 1 == 0 ? p.toInt().toString() : p.toStringAsFixed(2);
  }

  String _getCurrencySymbol(String? currency) {
    return (currency == "CDF") ? "FC" : "\$";
  }

  // --- LOGIQUE CORE ---

  Future<void> _calculerDistance() async {
    try {
      final productCoords = widget.productData['coordinates'] as Map<String, dynamic>?;
      if (productCoords == null) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
        Position userPos = await Geolocator.getCurrentPosition();
        double distanceInMeters = Geolocator.distanceBetween(
          userPos.latitude,
          userPos.longitude,
          productCoords['latitude'],
          productCoords['longitude'],
        );
        if (mounted) setState(() => _calculatedDistance = distanceInMeters / 1000);
      }
    } catch (e) {
      debugPrint("Erreur distance: $e");
    }
  }

  void _verifierSiChatExiste() async {
    if (_currentUser == null) return;
    final String productId = widget.productData['id'].toString();

    final snap = await FirebaseFirestore.instance
        .collection("conversations")
        .where("participants", arrayContains: _currentUser)
        .where("productId", isEqualTo: productId)
        .get();

    final String vendorId = widget.productData['userId'];
    final matches = snap.docs.where((doc) => 
        (doc.data()["participants"] as List).contains(vendorId));

    if (matches.isNotEmpty && mounted) {
      setState(() => _existingConversationId = matches.first.id);
    }
  }

  // --- ACTIONS CHAT ---

  void _showPredefinedMessagesSelection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_currentUser == null) { 
      Navigator.push(context, MaterialPageRoute(builder: (context) => const AuthPage())); 
      return; 
    }
    
    CustomDialogs.show(
      context, 
      title: "Contacter le vendeur", 
      icon: CupertinoIcons.chat_bubble_2_fill,
      backgroundColor: isDark ? darkBgColor : Colors.white,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('predefined_messages').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CupertinoActivityIndicator());
          final docs = snapshot.data?.docs ?? [];
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: docs.length,
              separatorBuilder: (context, index) => Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),
              itemBuilder: (context, index) {
                final String msg = (docs[index].data() as Map<String, dynamic>)['content'] ?? "";
                return ListTile(
                  title: Text(msg, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14)),
                  trailing: const Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.primary),
                  onTap: () { Navigator.pop(context); initConversation(msg); },
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> initConversation(String messageContent) async {
    setState(() => _isInitializingChat = true);
    try {
      final firestore = FirebaseFirestore.instance;
      final String buyerId = _currentUser!; 
      final String vendorId = widget.productData['userId']; 
      final String productId = widget.productData['id'].toString();
      final String productTitle = widget.productData['title'] ?? "Article";
      final List images = widget.productData['images'] ?? [];
      final String productImage = images.isNotEmpty ? images.first : "";

      String convId;
      if (_existingConversationId != null) {
        convId = _existingConversationId!;
        await firestore.collection("conversations").doc(convId).update({
          "lastMessage": messageContent,
          "lastMessageAt": FieldValue.serverTimestamp(),
          "unreadCount.$vendorId": FieldValue.increment(1),
        });
      } else {
        final convRef = firestore.collection("conversations").doc();
        convId = convRef.id;
        await convRef.set({
          "id": convId,
          "participants": [buyerId, vendorId],
          "productId": productId,
          "productTitle": productTitle,
          "productImage": productImage,
          "lastMessage": messageContent,
          "lastMessageAt": FieldValue.serverTimestamp(),
          "unreadCount": { vendorId: 1, buyerId: 0 }
        });
        if (mounted) setState(() => _existingConversationId = convId);
      }

      await firestore.collection("messages").add({
        "conversationId": convId,
        "senderId": buyerId,
        "text": messageContent,
        "status": "sent",
        "createdAt": FieldValue.serverTimestamp()
      });
      _navigateToChat(convId);
    } catch (e) {
      debugPrint("Chat Error: $e");
    } finally {
      if (mounted) setState(() => _isInitializingChat = false);
    }
  }

  void _navigateToChat(String id) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => ChatRoomPage(conversationId: id, otherUserEmail: widget.productData['userId'])));
  }

  // --- LOGIQUE DATA ---

  void _chargerDonneesInitiales() {
    _verifierStatuts();
    _recupererInfosVendeur();
    _verifierSiAdmin();
  }

  void _verifierSiAdmin() async {
    if (_currentUser == null) return;
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(_currentUser).get();
    if (mounted && userDoc.exists) setState(() => _isAdmin = userDoc.data()?['role'] == 'admin');
  }

  void _recupererInfosVendeur() async {
    final String vendeurEmail = widget.productData['userId'] ?? '';
    if (vendeurEmail.isEmpty) return;
    FirebaseFirestore.instance.collection('users').doc(vendeurEmail).snapshots().listen((doc) {
      if (doc.exists && mounted) setState(() => _sellerData = doc.data());
    });
  }

  void _verifierStatuts() async {
    if (_currentUser == null) return;
    final String prodId = widget.productData['id']?.toString() ?? '';
    final String vendEmail = widget.productData['userId'] ?? '';
    final favDoc = await FirebaseFirestore.instance.collection('users').doc(_currentUser).collection('saved_products').doc(prodId).get();
    final followDoc = await FirebaseFirestore.instance.collection('follows').doc("${_currentUser}_$vendEmail").get();
    if (mounted) setState(() { _isFavorite = favDoc.exists; _isFollowing = followDoc.exists; });
  }

  Future<void> _toggleFavori() async {
    if (_currentUser == null) { Navigator.push(context, MaterialPageRoute(builder: (context) => const AuthPage())); return; }
    final bool initialFav = _isFavorite; setState(() => _isFavorite = !initialFav);
    final String prodId = widget.productData['id']?.toString() ?? '';
    final docRef = FirebaseFirestore.instance.collection('users').doc(_currentUser).collection('saved_products').doc(prodId);
    if (initialFav) await docRef.delete();
    else await docRef.set({ 'productId': prodId, 'addedAt': FieldValue.serverTimestamp(), 'title': widget.productData['title'], 'price': widget.productData['price'], 'image': (widget.productData['images'] as List).first });
  }

  Future<void> _toggleSuivreVendeur() async {
    if (_currentUser == null || _isOwner) return;
    final bool initial = _isFollowing; setState(() => _isFollowing = !initial);
    final String vId = widget.productData['userId'];
    final batch = FirebaseFirestore.instance.batch();
    if (initial) {
      batch.delete(FirebaseFirestore.instance.collection('follows').doc("${_currentUser}_$vId"));
      batch.update(FirebaseFirestore.instance.collection('users').doc(vId), {'abonnes_count': FieldValue.increment(-1)});
    } else {
      batch.set(FirebaseFirestore.instance.collection('follows').doc("${_currentUser}_$vId"), {'follower_id': _currentUser, 'vendeur_id': vId, 'date_suivi': FieldValue.serverTimestamp()});
      batch.update(FirebaseFirestore.instance.collection('users').doc(vId), {'abonnes_count': FieldValue.increment(1)});
    }
    await batch.commit();
  }

  Future<void> _enregistrerConsultationRecente() async {
    if (_currentUser == null || _isOwner) return;
    final String prodId = widget.productData['id']?.toString() ?? '';
    final List imgs = widget.productData['images'] ?? [];
    if (imgs.isEmpty) return;
    await FirebaseFirestore.instance.collection('users').doc(_currentUser).collection('recentlyViewed').doc(prodId).set({
      'productId': prodId, 'viewedAt': FieldValue.serverTimestamp(), 'title': widget.productData['title'], 'price': widget.productData['price'], 'image': imgs.first,
    });
  }

  // --- UI CONSTRUCTION ---

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('products').doc(widget.productData['id']).snapshots(),
      builder: (context, snapshot) {
        final product = snapshot.hasData && snapshot.data!.exists ? snapshot.data!.data() as Map<String, dynamic> : widget.productData;
        final Color textColor = isDark ? Colors.white.withValues(alpha: 0.9) : Colors.black;
        final List images = product['images'] ?? [];
        final Map specs = product['specifications'] ?? {};

        return Scaffold(
          backgroundColor: isDark ? darkBgColor : theme.colorScheme.surface,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  _buildAppBar(images, isDark),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _buildTitreEtPrix(product, textColor),
                        const SizedBox(height: 20),
                        _buildCarteVendeur(isDark, textColor),
                        const SizedBox(height: 20),
                        _buildLigneLocalisationEtDate(product, textColor),
                        const SizedBox(height: 25),
                        if (specs.isNotEmpty) ...[
                          _buildTitreSection("Caractéristiques", textColor),
                          const SizedBox(height: 10),
                          _buildGrilleSpecs(specs.cast<String, dynamic>(), isDark, textColor),
                          const SizedBox(height: 25)
                        ],
                        _buildTitreSection("Description", textColor),
                        const SizedBox(height: 8),
                        Text(product['description'] ?? "", style: TextStyle(fontSize: 15, height: 1.5, color: textColor.withValues(alpha: 0.6))),
                        const SizedBox(height: 30),
                        _buildCarouselDynamique(field: 'category', value: product['category'], title: "Articles similaires", currentId: product['id'], textColor: textColor),
                        const SizedBox(height: 20),
                        _buildCarouselDynamique(field: null, value: null, title: "Pour vous", currentId: product['id'], textColor: textColor),
                      ]),
                    ),
                  ),
                ],
              ),
              _buildBarreBasse(theme, isDark, product),
            ],
          ),
        );
      }
    );
  }

  Widget _buildTitreEtPrix(Map<String, dynamic> product, Color txt) {
    final String currency = product['currency'] ?? "USD";
    final String symbol = _getCurrencySymbol(currency);

    final dynamic rawBasePrice = product['price'];
    final dynamic rawNewPrice = product['newPrice'];
    
    final double basePrice = (rawBasePrice ?? 0.0).toDouble();
    final double? potentialNewPrice = rawNewPrice != null ? (rawNewPrice as num).toDouble() : null;

    final double displayPrice = (potentialNewPrice != null && potentialNewPrice > 0) ? potentialNewPrice : basePrice;
    final bool showOldPrice = potentialNewPrice != null && potentialNewPrice > 0 && potentialNewPrice != basePrice;

    final bool isNegotiable = product['isNegotiable'] ?? true;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(product['category']?.toUpperCase() ?? "ARTICLE", style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: 1.0)),
      const SizedBox(height: 4), 
      Text(product['title'] ?? "", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: txt)),
      const SizedBox(height: 10), 
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text("${_formatPrice(displayPrice, currency)} $symbol", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: txt)),
          if (showOldPrice) ...[
            const SizedBox(width: 8),
            Text("${_formatPrice(basePrice, currency)} $symbol", style: TextStyle(fontSize: 15, color: txt.withValues(alpha: 0.4), decoration: TextDecoration.lineThrough)),
          ]
        ]),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), 
          decoration: BoxDecoration(
            color: isNegotiable ? Colors.green.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1), 
            borderRadius: BorderRadius.circular(20)
          ), 
          child: Text(
            isNegotiable ? "Négociable" : "Prix ferme", 
            style: TextStyle(color: isNegotiable ? Colors.green : Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)
          )
        )
      ]),
    ]);
  }

  Widget _buildLigneLocalisationEtDate(Map<String, dynamic> product, Color textColor) {
    final String distText = _calculatedDistance != null 
        ? "à ${_calculatedDistance!.toStringAsFixed(1)} km de vous" 
        : product['location'] ?? "Lubumbashi";

    return Container(
      padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: textColor.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Row(children: [
          const Icon(CupertinoIcons.location_solid, size: 16, color: AppColors.primary), 
          const SizedBox(width: 8), 
          Text(distText, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textColor)), 
          const Spacer(), 
          if (_calculatedDistance != null) 
            Text(product['location'] ?? "", style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.5))),
        ]),
        const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, thickness: 0.5)),
        Row(children: [const Icon(CupertinoIcons.calendar, size: 16, color: Colors.grey), const SizedBox(width: 8), Text("Publié ${_formatDateIntelligente(product['createdAt'])}", style: const TextStyle(fontSize: 12, color: Colors.grey))]),
      ]),
    );
  }

  Widget _buildAppBar(List images, bool isDark) => SliverAppBar(
    expandedHeight: MediaQuery.of(context).size.height * 0.45, pinned: true, stretch: true, elevation: 0, automaticallyImplyLeading: false, backgroundColor: isDark ? darkBgColor : Colors.white,
    leadingWidth: 72, leading: Center(child: _buildCircularBlurredButton(icon: CupertinoIcons.back, onTap: () => Navigator.pop(context))),
    actions: [_buildCircularBlurredButton(icon: _isFavorite ? CupertinoIcons.heart_fill : CupertinoIcons.heart, onTap: _toggleFavori, iconColor: _isFavorite ? Colors.red : Colors.white), const SizedBox(width: 16)],
    flexibleSpace: FlexibleSpaceBar(background: Stack(fit: StackFit.expand, children: [
        if (images.isNotEmpty) 
          PageView.builder(controller: _pageController, itemCount: images.length, onPageChanged: (index) => setState(() => _currentPage = index), itemBuilder: (context, index) => GestureDetector(onTap: () => _openFullScreenImage(images, index), child: Image.network(images[index], fit: BoxFit.cover)))
        else 
          Container(color: Colors.grey[900], child: const Icon(CupertinoIcons.photo, size: 50, color: Colors.white24)),
        
        if (images.length > 1) 
          Positioned(bottom: 20, right: 16, child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)), child: Text("${_currentPage + 1} / ${images.length}", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)))),
    ])),
  );

  Widget _buildCircularBlurredButton({required IconData icon, required VoidCallback onTap, Color iconColor = Colors.white}) => ClipRRect(borderRadius: BorderRadius.circular(25), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(width: 42, height: 42, decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle), child: IconButton(icon: Icon(icon, color: iconColor, size: 20), onPressed: onTap))));

  Widget _buildCarteVendeur(bool isDark, Color txt) {
  // Sécurité : on récupère les données ou une map vide pour éviter les erreurs null
  final seller = _sellerData ?? {};
  
  final String photoUrl = seller['profileImageUrl'] ?? "";
  final String nomVendeur = seller['name'] ?? "Vendeur";
  
  // Récupération des stats avec valeurs par défaut
  final int abonnes = seller['abonnes_count'] ?? 0;
  final int articles = seller['products_count'] ?? 0;
  final dynamic dateCreation = seller['createdAt'];
  
  // Formatage de la date d'adhésion
  String membreDepuis = "Nouveau membre";
  if (dateCreation != null) {
    try {
      DateTime dt = dateCreation is Timestamp ? dateCreation.toDate() : DateTime.now();
      // On met la première lettre en majuscule pour le style
      String dateFormatee = DateFormat('MMM yyyy', 'fr_FR').format(dt);
      membreDepuis = "Membre depuis ${dateFormatee[0].toUpperCase()}${dateFormatee.substring(1)}";
    } catch (e) {
      membreDepuis = "Membre actif";
    }
  }

  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: isDark ? darkCardColor : Colors.black.withOpacity(0.02),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isDark ? Colors.white10 : Colors.black12, 
        width: 0.5
      ),
    ),
    child: Row(
      children: [
        // Avatar du vendeur
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primary.withOpacity(0.1),
          backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
          child: photoUrl.isEmpty 
              ? Text(
                  nomVendeur.isNotEmpty ? nomVendeur[0].toUpperCase() : "?", 
                  style: const TextStyle(
                    color: AppColors.primary, 
                    fontWeight: FontWeight.bold,
                    fontSize: 18
                  )
                ) 
              : null,
        ),
        const SizedBox(width: 12),
        
        // Informations textuelles
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isOwner ? "$nomVendeur (Vous)" : nomVendeur,
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  color: _isOwner ? AppColors.primary : txt, 
                  fontSize: 15
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                membreDepuis,
                style: TextStyle(
                  fontSize: 11, 
                  color: txt.withOpacity(0.5)
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _buildSmallStat(articles, articles > 1 ? "articles" : "article", txt),
                  _buildStatDivider(txt),
                  _buildSmallStat(abonnes, abonnes > 1 ? "abonnés" : "abonné", txt),
                ],
              ),
            ],
          ),
        ),
        
        // Bouton Suivre (masqué si c'est notre propre profil)
        if (!_isOwner)
          SizedBox(
            height: 32, // Hauteur fixe pour un look plus "Premium"
            child: ElevatedButton(
              onPressed: _toggleSuivreVendeur,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isFollowing ? Colors.transparent : AppColors.primary,
                foregroundColor: _isFollowing ? AppColors.primary : Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: _isFollowing 
                      ? const BorderSide(color: AppColors.primary, width: 1) 
                      : BorderSide.none,
                ),
              ),
              child: Text(
                _isFollowing ? "Suivie(e)" : "Suivre", 
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)
              ),
            ),
          ),
      ],
    ),
  );
}

// Helpers optimisés
Widget _buildSmallStat(int count, String label, Color txt) {
  return RichText(
    text: TextSpan(
      style: TextStyle(fontSize: 11, color: txt.withOpacity(0.7)),
      children: [
        TextSpan(
          text: "$count ", 
          style: const TextStyle(fontWeight: FontWeight.bold)
        ),
        TextSpan(text: label),
      ],
    ),
  );
}

Widget _buildStatDivider(Color txt) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 8),
    width: 3,
    height: 3,
    decoration: BoxDecoration(
      color: txt.withOpacity(0.2), 
      shape: BoxShape.circle
    ),
  );
}

  Widget _buildGrilleSpecs(Map<String, dynamic> specs, bool isDark, Color txt) {
    return GridView.builder(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, mainAxisExtent: 58),
      itemCount: specs.length,
      itemBuilder: (context, i) {
        String key = specs.keys.elementAt(i);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: isDark ? darkCardColor : Colors.black.withValues(alpha: 0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.white10 : Colors.black12, width: 0.5)),
          child: Row(children: [
            Icon(_getSpecIcon(key), size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(key.toUpperCase(), style: const TextStyle(fontSize: 8, color: Colors.grey, fontWeight: FontWeight.w900)),
              Text(specs[key].toString(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: txt), maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
          ]),
        );
      },
    );
  }

  Widget _buildBarreBasse(ThemeData theme, bool isDark, Map<String, dynamic> product) => Positioned(
    bottom: 0, left: 0, right: 0, 
    child: Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20), 
      decoration: BoxDecoration(color: isDark ? darkBgColor : theme.colorScheme.surface, border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: 0.5))), 
      child: _isAdmin ? _buildAdminActions(product) : _isOwner ? _buildOwnerActions(product) : _buildUserActions(isDark)
    )
  );

  Widget _buildAdminActions(Map<String, dynamic> product) => Row(children: [
    Expanded(child: SizedBox(height: 48, child: ElevatedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SellProductPage(productToEdit: product))), icon: const Icon(CupertinoIcons.pencil, size: 18), label: const Text("Modifier", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[800], foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))))),
    const SizedBox(width: 10),
    Expanded(child: SizedBox(height: 48, child: ElevatedButton.icon(onPressed: _ouvrirGestionMessagesAdmin, icon: const Icon(CupertinoIcons.settings, size: 18), label: const Text("Gérer Réponses", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700], foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))))),
  ]);

  Widget _buildOwnerActions(Map<String, dynamic> product) => SizedBox(width: double.infinity, height: 48, child: ElevatedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SellProductPage(productToEdit: product))), icon: const Icon(CupertinoIcons.pencil, size: 20), label: const Text("Modifier mon annonce", style: TextStyle(fontWeight: FontWeight.bold)), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))));

  Widget _buildUserActions(bool isDark) {
    if (_existingConversationId != null) {
      return Row(children: [
        Expanded(child: ElevatedButton.icon(onPressed: () => _navigateToChat(_existingConversationId!), icon: const Icon(CupertinoIcons.chat_bubble_text, size: 18, color: Colors.black87), label: const Text("Voir le chat", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)), style: ElevatedButton.styleFrom(backgroundColor: Colors.white, fixedSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Colors.black12))))),
      ]);
    }
    return Row(children: [
      Expanded(child: Container(height: 48, decoration: BoxDecoration(color: isDark ? darkCardColor : Colors.black12, borderRadius: BorderRadius.circular(10)), child: const Center(child: Text("Acheter", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))))),
      const SizedBox(width: 10),
      Expanded(child: ElevatedButton(onPressed: _isInitializingChat ? null : _showPredefinedMessagesSelection, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, fixedSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: _isInitializingChat ? const CupertinoActivityIndicator(color: Colors.white) : const Text("Contacter", style: TextStyle(fontWeight: FontWeight.bold)))),
    ]);
  }

  Widget _buildCarouselDynamique({required String? field, required String? value, required String title, required String currentId, required Color textColor}) {
    Query q = FirebaseFirestore.instance.collection('products');
    if (field != null) q = q.where(field, isEqualTo: value);
    return StreamBuilder<QuerySnapshot>(stream: q.limit(10).snapshots(), builder: (context, snap) {
      if (!snap.hasData) return const SizedBox.shrink();
      final docs = snap.data!.docs.where((d) => d.id != currentId).toList();
      if (docs.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildTitreSection(title, textColor), const SizedBox(height: 12),
        SizedBox(height: 230, child: ListView.builder(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), itemCount: docs.length, itemBuilder: (context, i) => Padding(padding: const EdgeInsets.only(right: 12), child: ProductCard(productData: docs[i].data() as Map<String, dynamic>)))),
        const SizedBox(height: 10),
      ]);
    });
  }

  void _ouvrirGestionMessagesAdmin() {
    final TextEditingController msgController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: isDark ? darkBgColor : Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text("Messages Prédéfinis", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : Colors.black)),
      const SizedBox(height: 15),
      TextField(controller: msgController, decoration: InputDecoration(hintText: "Saisir le message...", suffixIcon: IconButton(icon: const Icon(Icons.add_circle, color: AppColors.primary), onPressed: () async { 
        if (msgController.text.trim().isNotEmpty) { 
          await FirebaseFirestore.instance.collection('predefined_messages').add({'content': msgController.text.trim(), 'createdAt': FieldValue.serverTimestamp()}); 
          msgController.clear(); 
        } 
      }))),
      const Divider(height: 30),
      SizedBox(height: 300, child: StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('predefined_messages').orderBy('createdAt', descending: true).snapshots(), builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CupertinoActivityIndicator());
        return ListView(children: snapshot.data!.docs.map((doc) => ListTile(title: Text(doc['content'], style: const TextStyle(fontSize: 14)), trailing: IconButton(icon: const Icon(CupertinoIcons.trash, color: Colors.red, size: 18), onPressed: () => doc.reference.delete()))).toList());
      })),
    ])));
  }

  String _formatDateIntelligente(dynamic dateData) {
    if (dateData == null) return "récemment";
    DateTime dateTime = dateData is Timestamp ? dateData.toDate() : (dateData is String ? DateTime.parse(dateData) : DateTime.now());
    if (DateTime.now().difference(dateTime).inDays < 3) return timeago.format(dateTime, locale: 'fr');
    return DateFormat("d MMMM yyyy", "fr_FR").format(dateTime);
  }

  IconData _getSpecIcon(String specName) {
    String name = specName.toLowerCase();
    if (name.contains("marque")) return CupertinoIcons.tag;
    if (name.contains("état")) return CupertinoIcons.info_circle;
    if (name.contains("km")) return CupertinoIcons.gauge;
    if (name.contains("couleur")) return CupertinoIcons.paintbrush;
    return CupertinoIcons.square_list;
  }

  void _openFullScreenImage(List images, int initialIndex) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0), body: PageView.builder(itemCount: images.length, controller: PageController(initialPage: initialIndex), itemBuilder: (context, index) => InteractiveViewer(child: Center(child: Image.network(images[index])))))));
  }

  Widget _buildTitreSection(String t, Color txt) => Text(t, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: txt));
  bool get _isOwner => _currentUser == widget.productData['userId'];
}
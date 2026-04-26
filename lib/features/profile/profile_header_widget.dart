import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ProfileHeaderWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isUploading;
  final bool isVendorView; 
  final Function(Map<String, dynamic>) onEditProfile;
  final Function(String, String?) onPickImage;

  const ProfileHeaderWidget({
    super.key,
    required this.data,
    required this.isUploading,
    required this.onEditProfile,
    required this.onPickImage,
    this.isVendorView = false, 
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // --- Extraction des données Firestore ---
    final String name = data['name'] ?? "Utilisateur";
    final String email = data['email'] ?? "";
    final String? profileImageUrl = data['profileImageUrl'];
    final String uid = data['uid'] ?? email;
    
    // Récupération des compteurs directement depuis la Map
    final int favorisCount = data['saved_count'] ?? 0;
    final int productsCount = data['products_count'] ?? 0;
    final int abonnesCount = data['abonnes_count'] ?? 0;
    
    final String role = data['role'] ?? "user";
    final bool isAdmin = role == 'admin';

    // Nettoyage Bio
    final String rawBio = data['bio'] ?? "";
    final String cleanBio = rawBio.replaceAll(RegExp(r'^"|"$'), '').trim();
    final String formattedBio = cleanBio.isNotEmpty ? '"$cleanBio"' : "";

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 25),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          if (!isDark) BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildAvatar(context, theme, isDark, profileImageUrl, uid),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  name,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (isAdmin) ...[
                const SizedBox(width: 6),
                Icon(CupertinoIcons.checkmark_seal_fill, color: theme.primaryColor, size: 18),
              ],
            ],
          ),

          Text(
            isVendorView ? "Membre Vendeur" : email,
            style: TextStyle(
              color: isVendorView ? Colors.orange : theme.primaryColor.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

          if (formattedBio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              formattedBio,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black54,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],

          const SizedBox(height: 25),
          
          // STATISTIQUES
          Row(
            children: [
              Expanded(child: _buildStatCard(isDark, favorisCount, "Favoris")),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(isDark, productsCount, "Articles")),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(isDark, abonnesCount, "Abonnés")),
            ],
          ),

          const SizedBox(height: 15),
          if (!isVendorView)
            CupertinoButton(
              onPressed: () => onEditProfile(data),
              child: Text("Modifier le profil", 
                style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard(bool isDark, dynamic val, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.03)),
      ),
      child: Column(
        children: [
          Text(val.toString(), style: TextStyle(
            color: isDark ? Colors.white : Colors.black, 
            fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, ThemeData theme, bool isDark, String? url, String uid) {
    bool hasValidUrl = url != null && url.isNotEmpty && url.startsWith('http');
    return Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: () => _showFullScreenAvatar(context, url),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.primaryColor.withValues(alpha: 0.3), width: 2),
            ),
            child: CircleAvatar(
              radius: 45,
              backgroundColor: isDark ? Colors.black26 : Colors.white,
              child: ClipOval(
                child: isUploading 
                  ? const CupertinoActivityIndicator()
                  : hasValidUrl
                    ? Image.network(url, fit: BoxFit.cover, width: 90, height: 90)
                    : Image.asset('assets/profile/default.png', fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        if (!isVendorView)
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => onPickImage(uid, url),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: theme.primaryColor, shape: BoxShape.circle),
                child: const Icon(CupertinoIcons.camera_fill, size: 12, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }

  void _showFullScreenAvatar(BuildContext context, String? url) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: url != null && url.startsWith('http') 
              ? Image.network(url) 
              : Image.asset('assets/profile/default.png'),
          ),
        ),
      ),
    );
  }
}
// ignore_file: use_build_context_synchronously
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_room_page.dart'; 
import '../../../widgets/headers/secondary_header.dart';
import '../../../widgets/empty_state.dart';
import '../../../core/config/app_colors.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final String? currentUserEmail = FirebaseAuth.instance.currentUser?.email;

  String _safeKey(String? email) => email?.replaceAll('.', '_') ?? "";

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Messages",
        titleColor: textColor,
        backgroundColor: bgColor,
        showBackButton: false, 
        actionIcon: CupertinoIcons.bell_fill, 
        onActionPressed: () {}, 
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('conversations')
            .where('participants', arrayContains: currentUserEmail)
            .orderBy('lastMessageAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const EmptyState(title: "Aucun message", message: "Vos échanges apparaîtront ici.", icon: CupertinoIcons.chat_bubble_2);

          return ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.zero, // Moins d'espace en haut
            itemCount: docs.length,
            separatorBuilder: (c, i) => Divider(height: 1, color: textColor.withValues(alpha: 0.05)),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final conv = doc.data() as Map<String, dynamic>;
              final String lastSenderId = conv['lastSenderId'] ?? "";
              final bool isMe = lastSenderId == currentUserEmail;
              final int unreadCount = (conv['unreadCount'] ?? {})[_safeKey(currentUserEmail)] ?? 0;
              final bool isUnread = !isMe && unreadCount > 0;
              final String otherUserEmail = (conv['participants'] as List).firstWhere((e) => e != currentUserEmail, orElse: () => "");

              return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('users').doc(otherUserEmail).snapshots(),
                builder: (context, userSnap) {
                  final userData = userSnap.data?.data() as Map<String, dynamic>?;
                  final String displayName = userData?['name'] ?? otherUserEmail.split('@')[0];
                  final String userPhoto = userData?['profileImageUrl'] ?? "";

                  return ListTile(
                    dense: true, // RÉDUCTION NATIVE DE LA TAILLE
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), // Padding vertical réduit (de 8 à 4)
                    tileColor: isUnread 
                        ? (isDark ? Colors.blue.withValues(alpha: 0.06) : Colors.blue.withValues(alpha: 0.03)) 
                        : Colors.transparent,
                    
                    onTap: () {
                      if (unreadCount > 0) {
                        FirebaseFirestore.instance.collection('conversations').doc(doc.id).update({'unreadCount.${_safeKey(currentUserEmail)}': 0});
                      }
                      Navigator.push(context, CupertinoPageRoute(builder: (c) => ChatRoomPage(conversationId: doc.id, otherUserEmail: otherUserEmail)));
                    },
                    // AVATAR RÉDUIT (Taille 42 au lieu de 52)
                    leading: _buildCompactAvatar(conv['productImage'] ?? "", isUnread ? unreadCount : 0, bgColor),
                    title: _buildCompactTitle(displayName, conv['productTitle'] ?? "Article", isUnread, textColor),
                    subtitle: Row(
                      children: [
                        _buildMiniUserAvatar(userPhoto, displayName, isDark),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isMe ? "Vous : ${conv['lastMessage']}" : conv['lastMessage'] ?? "", 
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isUnread ? textColor : textColor.withValues(alpha: 0.5),
                              fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                              fontSize: 13, // Police réduite
                            ),
                          ),
                        ),
                      ],
                    ),
                    trailing: _buildCompactTrailing(conv, isMe, isUnread, textColor),
                  );
                }
              );
            },
          );
        },
      ),
    );
  }

  // --- COMPOSANTS COMPACTS ---

  Widget _buildCompactAvatar(String imageUrl, int unread, Color bgColor) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 44, height: 44, // Taille réduite
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8), // Coins moins arrondis pour le style compact
            color: Colors.grey[200],
            image: imageUrl.isNotEmpty ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover) : null,
          ),
          child: imageUrl.isEmpty ? const Icon(CupertinoIcons.photo, size: 18) : null,
        ),
        if (unread > 0)
          Positioned(
            right: -3, top: -3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8), border: Border.all(color: bgColor, width: 1)),
              child: Text(unread.toString(), style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }

  Widget _buildCompactTitle(String name, String product, bool isUnread, Color textColor) {
    return RichText(
      maxLines: 1,
      text: TextSpan(
        style: TextStyle(color: textColor, fontSize: 14), // Taille réduite
        children: [
          TextSpan(text: name, style: TextStyle(fontWeight: isUnread ? FontWeight.w800 : FontWeight.bold)),
          TextSpan(text: "  •  ", style: TextStyle(color: textColor.withValues(alpha: 0.2), fontSize: 11)),
          TextSpan(text: product, style: TextStyle(color: AppColors.primary.withValues(alpha: 0.6), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildCompactTrailing(Map<String, dynamic> conv, bool isMe, bool isUnread, Color textColor) {
    final status = conv['status'] ?? "";
    final bool isSeen = status == 'seen' || status == 'vu';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _formatDate(conv['lastMessageAt'] as Timestamp?),
          style: TextStyle(color: isUnread ? AppColors.primary : textColor.withValues(alpha: 0.3), fontSize: 10),
        ),
        const SizedBox(height: 4),
        if (isMe) Icon(isSeen ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.checkmark_alt, size: 12, color: isSeen ? Colors.blue : textColor.withValues(alpha: 0.2)),
        if (isUnread) Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
      ],
    );
  }

  Widget _buildMiniUserAvatar(String url, String name, bool isDark) {
    return Container(
      width: 16, height: 16, // Mini avatar plus petit
      decoration: BoxDecoration(shape: BoxShape.circle, color: isDark ? Colors.white10 : Colors.black12,
        image: url.isNotEmpty ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover) : null),
      child: url.isEmpty ? Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : "?", style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold))) : null,
    );
  }

  String _formatDate(Timestamp? ts) {
    if (ts == null) return "";
    DateTime dt = ts.toDate();
    return "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
  }
}
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../widgets/headers/secondary_header.dart';
import '../../../widgets/empty_state.dart';
import '../../../features/sell/sell_product_page.dart';


class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);
    final Color cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final Color primaryColor = theme.primaryColor;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: SecondaryHeader(
        title: "Notifications",
        titleColor: textColor,
        backgroundColor: bgColor,
        actionIcon: CupertinoIcons.plus_circle,
        onActionPressed: () => Navigator.push(
          context, 
          CupertinoPageRoute(builder: (c) => const SellProductPage())
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.email)
            .collection('notifications')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CupertinoActivityIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const EmptyState(
              title: "Tout est calme",
              message: "Vous n'avez aucune notification pour le moment.",
              icon: CupertinoIcons.bell_slash,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            itemCount: snapshot.data!.docs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final bool isRead = data['isRead'] ?? false;
              final DateTime date = (data['timestamp'] as Timestamp).toDate();

              return _buildNotificationCard(
                context, 
                doc.id, 
                data, 
                isRead, 
                date, 
                cardColor, 
                textColor, 
                primaryColor,
                user!.email!
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context, 
    String docId, 
    Map<String, dynamic> data, 
    bool isRead, 
    DateTime date, 
    Color cardColor, 
    Color textColor,
    Color primaryColor,
    String userEmail
  ) {
    return InkWell(
      onTap: () async {
        // Marquer comme lu dans Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userEmail)
            .collection('notifications')
            .doc(docId)
            .update({'isRead': true});
        
        // Logique de redirection selon le type si nécessaire
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          // Remplacement de withOpacity par withValues
          border: isRead ? null : Border.all(
            color: primaryColor.withValues(alpha: 0.3), 
            width: 1.5
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icône avec indicateur "Non lu"
            Stack(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getIconForType(data['type']), 
                    size: 22, 
                    color: primaryColor
                  ),
                ),
                if (!isRead)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      height: 10,
                      width: 10,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: cardColor, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          data['title'] ?? 'Notification',
                          style: TextStyle(
                            fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                            fontSize: 14,
                            color: textColor,
                          ),
                        ),
                      ),
                      Text(
                        _formatTime(date),
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data['body'] ?? '',
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.6), 
                      fontSize: 13,
                      height: 1.3
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 60) {
      return "Il y a ${difference.inMinutes} min";
    } else if (difference.inHours < 24) {
      return "Il y a ${difference.inHours} h";
    } else {
      return DateFormat('dd/MM').format(date);
    }
  }

  IconData _getIconForType(String? type) {
    switch (type) {
      case 'order': return CupertinoIcons.bag;
      case 'message': return CupertinoIcons.chat_bubble_2;
      case 'promo': return CupertinoIcons.tag;
      case 'account': return CupertinoIcons.person_crop_circle;
      default: return CupertinoIcons.bell;
    }
  }
}
// ignore_file: use_build_context_synchronously
import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../../../widgets/headers/secondary_header.dart';
import '../../../core/config/app_colors.dart';
// Import de ton composant custom
import '../../../widgets/custom_dialogs.dart'; 

import '../../features/product/product_details_page.dart'; 
import '../../features/profile/profile_public_page.dart';

class ChatRoomPage extends StatefulWidget {
  final String conversationId;
  final String otherUserEmail;

  const ChatRoomPage({
    super.key, 
    required this.conversationId, 
    required this.otherUserEmail
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final String? currentUserEmail = FirebaseAuth.instance.currentUser?.email;
  bool _isSending = false;

  String _safeKey(String email) => email.replaceAll('.', '_');

  // --- LOGIQUE D'ENVOI DE FICHIERS (VIA CUSTOM DIALOGS) ---
  
  void _showAttachmentMenu() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    CustomDialogs.show(
      context,
      title: "Partager un fichier",
      message: "Choisissez le type de contenu à envoyer",
      child: Column(
        children: [
          _buildAttachmentOption(
            icon: CupertinoIcons.photo,
            label: "Image ou Galerie",
            onTap: () {
              Navigator.pop(context);
              _pickAndSendMedia(isImage: true);
            },
            textColor: textColor,
          ),
          const SizedBox(height: 12),
          _buildAttachmentOption(
            icon: CupertinoIcons.doc_text,
            label: "Document (PDF, Word...)",
            onTap: () {
              Navigator.pop(context);
              _pickAndSendMedia(isImage: false);
            },
            textColor: textColor,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color textColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const Spacer(),
            Icon(CupertinoIcons.chevron_right, color: textColor.withValues(alpha: 0.3), size: 18),
          ],
        ),
      ),
    );
  }

  // ... [Reste des méthodes de logique inchangé : _pickAndSendMedia, _uploadMediaTask, etc.] ...

  Future<void> _pickAndSendMedia({required bool isImage}) async {
    try {
      File? file;
      String? fileName;

      if (isImage) {
        final picker = ImagePicker();
        final XFile? picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
        if (picked != null) {
          file = File(picked.path);
          fileName = picked.name;
        }
      } else {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
        );
        if (result != null && result.files.single.path != null) {
          file = File(result.files.single.path!);
          fileName = result.files.single.name;
        }
      }

      if (file != null && fileName != null) {
        await _uploadMediaTask(file, fileName, isImage);
      }
    } catch (e) {
      developer.log("Erreur sélection média", error: e, name: "ChatRoom");
    }
  }

  Future<void> _uploadMediaTask(File file, String fileName, bool isImage) async {
    if (currentUserEmail == null) return;
    setState(() => _isSending = true);

    try {
      final String path = "conversations/${widget.conversationId}/${isImage ? 'images' : 'docs'}/$fileName";
      final ref = FirebaseStorage.instance.ref().child(path);
      await ref.putFile(file);
      final String downloadUrl = await ref.getDownloadURL();

      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      final msgRef = firestore.collection('messages').doc();

      batch.set(msgRef, {
        "conversationId": widget.conversationId,
        "senderId": currentUserEmail,
        "text": isImage ? "📷 Image" : "📄 $fileName",
        "fileUrl": downloadUrl,
        "messageType": isImage ? "image" : "document",
        "status": "sent",
        "createdAt": FieldValue.serverTimestamp(),
        "seenBy": [currentUserEmail],
      });

      batch.update(
        firestore.collection('conversations').doc(widget.conversationId),
        {
          "lastMessage": isImage ? "Image" : "Document",
          "lastMessageAt": FieldValue.serverTimestamp(),
          "lastSenderId": currentUserEmail,
          "unreadCount.${_safeKey(widget.otherUserEmail)}": FieldValue.increment(1),
        },
      );

      await batch.commit();
      _scrollToBottom();
    } catch (e) {
      developer.log("Erreur upload média", error: e, name: "ChatRoom");
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _navigateToProductDetails(String productId) async {
    if (productId.isEmpty) return;
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('products').doc(productId).get();
      if (doc.exists && mounted) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(productData: data)));
      }
    } catch (e) {
      developer.log("Erreur nav produit", error: e, name: "ChatRoom");
    }
  }

  void _navigateToProfile(String userEmail) {
    if (userEmail.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(builder: (context) => ProfilePublicPage(userEmail: userEmail)));
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || currentUserEmail == null || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      final msgRef = firestore.collection('messages').doc();

      batch.set(msgRef, {
        "conversationId": widget.conversationId,
        "senderId": currentUserEmail,
        "text": text,
        "messageType": "text",
        "status": "sent", 
        "createdAt": FieldValue.serverTimestamp(),
        "seenBy": [currentUserEmail],
      });

      batch.update(
        firestore.collection('conversations').doc(widget.conversationId),
        {
          "lastMessage": text,
          "lastMessageAt": FieldValue.serverTimestamp(),
          "lastSenderId": currentUserEmail,
          "unreadCount.${_safeKey(widget.otherUserEmail)}": FieldValue.increment(1),
        },
      );

      await batch.commit();
      _scrollToBottom();
    } catch (e) {
      developer.log("Erreur envoi", error: e, name: "ChatRoom");
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _markAsRead(List<QueryDocumentSnapshot> docs) {
    if (currentUserEmail == null) return;
    final batch = FirebaseFirestore.instance.batch();
    bool hasUpdates = false;

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final List seenBy = data['seenBy'] ?? [];
      if (data['senderId'] != currentUserEmail && !seenBy.contains(currentUserEmail)) {
        batch.update(doc.reference, {'seenBy': FieldValue.arrayUnion([currentUserEmail]), 'status': 'vu'});
        hasUpdates = true;
      }
    }

    if (hasUpdates) {
      batch.update(FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId), {'unreadCount.${_safeKey(currentUserEmail!)}': 0});
      batch.commit();
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId).snapshots(),
      builder: (context, convSnap) {
        if (!convSnap.hasData) return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
        final convData = convSnap.data?.data() as Map<String, dynamic>?;
        final String productId = convData?['productId'] ?? "";

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('products').doc(productId).snapshots(),
          builder: (context, prodSnap) {
            final prodData = prodSnap.data?.data() as Map<String, dynamic>?;
            final String title = prodData?['title'] ?? convData?['productTitle'] ?? "Article";
            final String price = (prodData?['price'] ?? "0").toString();
            final String currency = prodData?['currency'] ?? "\$";
            final List images = prodData?['images'] ?? [];
            final String image = images.isNotEmpty ? images.first : (convData?['productImage'] ?? "");

            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(widget.otherUserEmail).snapshots(),
              builder: (context, userSnap) {
                final userData = userSnap.data?.data() as Map<String, dynamic>?;
                final String otherUserName = userData?['name'] ?? widget.otherUserEmail.split('@')[0];

                return Scaffold(
                  backgroundColor: bgColor,
                  appBar: SecondaryHeader(
                    title: otherUserName,
                    titleColor: textColor,
                    backgroundColor: bgColor,
                    actionIcon: CupertinoIcons.phone_fill,
                    onActionPressed: () {}, 
                  ),
                  body: Column(
                    children: [
                      _buildProductBanner(productId, title, image, price, currency, isDark, textColor),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('messages').where('conversationId', isEqualTo: widget.conversationId).orderBy('createdAt', descending: false).snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) return const SizedBox.shrink();
                            final docs = snapshot.data!.docs;
                            WidgetsBinding.instance.addPostFrameCallback((_) { _markAsRead(docs); _scrollToBottom(); });

                            return ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                              itemCount: docs.length + 1, 
                              itemBuilder: (context, index) {
                                if (index == 0) return _buildChatStartingHeader(otherUserName, title, image, productId, widget.otherUserEmail, isDark, textColor);
                                final msg = docs[index - 1].data() as Map<String, dynamic>;
                                final bool isMe = msg['senderId'] == currentUserEmail;
                                return _buildBubble(msg, isMe, isDark, textColor, isMe && index == docs.length);
                              },
                            );
                          },
                        ),
                      ),
                      _buildInputArea(bgColor, textColor, isDark),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // --- WIDGETS UI ---

  Widget _buildProductBanner(String id, String title, String image, String price, String currency, bool isDark, Color textColor) {
    return GestureDetector(
      onTap: () => _navigateToProductDetails(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: 0.5))
        ),
        child: Row(
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(8), child: image.isNotEmpty ? Image.network(image, width: 45, height: 45, fit: BoxFit.cover) : Container(width: 45, height: 45, color: Colors.grey[300])),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis), Text("Voir l'annonce", style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600))])),
            Text("$price $currency", style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(width: 5),
            Icon(CupertinoIcons.chevron_right, size: 14, color: textColor.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }

  Widget _buildChatStartingHeader(String userName, String productTitle, String image, String productId, String otherEmail, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.only(top: 50, bottom: 40),
      child: Column(
        children: [
          Container(
            width: 110, height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle, 
              border: Border.all(color: Colors.grey.withValues(alpha: 0.1), width: 2),
              image: DecorationImage(image: NetworkImage(image), fit: BoxFit.cover)
            ),
          ),
          const SizedBox(height: 18),
          Text(userName, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 22)),
          const SizedBox(height: 10),
          Text("Discussion pour l'article :\n$productTitle", textAlign: TextAlign.center, style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 14, height: 1.4)),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                color: isDark ? Colors.white10 : const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(20),
                onPressed: () => _navigateToProductDetails(productId),
                child: Text("Annonce", style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                color: isDark ? Colors.white10 : const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(20),
                onPressed: () => _navigateToProfile(otherEmail),
                child: Text("Profil", style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBubble(Map<String, dynamic> msg, bool isMe, bool isDark, Color textColor, bool showStatus) {
    final bool isVu = (msg['status'] ?? 'sent') == 'vu';
    final String type = msg['messageType'] ?? 'text';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: isMe ? AppColors.primary : (isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE4E6EB)), 
              borderRadius: BorderRadius.circular(18)
            ),
            child: type == "image" 
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(msg['fileUrl'], fit: BoxFit.cover),
                )
              : Text(msg['text'] ?? "", style: TextStyle(color: isMe ? Colors.white : textColor, fontSize: 15)),
          ),
          if (showStatus && isMe) 
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 4), 
              child: Row(
                mainAxisSize: MainAxisSize.min, 
                children: [
                  Text(isVu ? "Vu" : "Envoyé", style: const TextStyle(fontSize: 10, color: Colors.grey)), 
                  const SizedBox(width: 4), 
                  Icon(isVu ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.checkmark_circle, size: 11, color: isVu ? AppColors.primary : Colors.grey)
                ]
              )
            )
        ],
      ),
    );
  }

  Widget _buildInputArea(Color bgColor, Color textColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white, 
        border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: 0.5))
      ),
      child: SafeArea(
        child: Row(
          children: [
            GestureDetector(
              onTap: _isSending ? null : _showAttachmentMenu,
              child: Container(
                padding: const EdgeInsets.all(8),
                child: Icon(CupertinoIcons.plus, color: isDark ? Colors.white : Colors.black54, size: 24),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: CupertinoTextField(
                controller: _messageController, 
                placeholder: "Écrivez...", 
                enabled: !_isSending, 
                decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFF3F3F3), borderRadius: BorderRadius.circular(22)), 
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
              )
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _isSending ? null : _sendMessage, 
              child: Container(
                padding: const EdgeInsets.all(8), 
                decoration: BoxDecoration(color: _isSending ? Colors.grey : AppColors.primary, shape: BoxShape.circle), 
                child: _isSending ? const CupertinoActivityIndicator(color: Colors.white, radius: 8) : const Icon(CupertinoIcons.arrow_up, size: 20, color: Colors.white)
              )
            ),
          ],
        ),
      ),
    );
  }
}
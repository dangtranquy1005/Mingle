import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';

class ShareBottomSheet extends StatefulWidget {
  final PostModel post;
  final String? currentUserId;

  const ShareBottomSheet({
    Key? key,
    required this.post,
    required this.currentUserId,
  }) : super(key: key);

  @override
  State<ShareBottomSheet> createState() => _ShareBottomSheetState();
}

class _ShareBottomSheetState extends State<ShareBottomSheet> {
  late Future<List<UserModel>> _usersFuture;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _usersFuture = _getAllUsers();
  }

  Future<List<UserModel>> _getAllUsers() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();
      
      final users = snapshot.docs
          .map((doc) => UserModel.fromDoc(doc))
          .where((user) => user.uid != widget.currentUserId)
          .toList();
      
      return users;
    } catch (e) {
      return [];
    }
  }

  Future<void> _shareToUser(UserModel user) async {
    if (widget.currentUserId == null) return;

    setState(() => _isSharing = true);

    try {
      // Gửi shared post vào chat
      await ChatService().sendSharedPost(
        senderId: widget.currentUserId!,
        receiverId: user.uid,
        postId: widget.post.postId,
      );

      if (mounted) {
        setState(() => _isSharing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã chia sẻ bài viết cho ${user.username}')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSharing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Chia sẻ bài viết',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, color: Colors.black54),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5, color: Color(0xFFEFEFEF)),

          // Users List
          Expanded(
            child: FutureBuilder<List<UserModel>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF3B5998)));
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('Không có người dùng nào', style: TextStyle(fontWeight: FontWeight.bold)),
                  );
                }

                final users = snapshot.data!;

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return ListTile(
                      leading: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFEFEFEF), width: 1.0),
                        ),
                        child: CircleAvatar(
                          backgroundColor: const Color(0xFFF7F7F7),
                          backgroundImage: user.photoUrl.isNotEmpty
                              ? NetworkImage(user.photoUrl)
                              : null,
                          child: user.photoUrl.isEmpty
                              ? const Icon(Icons.person, color: Colors.black54)
                              : null,
                        ),
                      ),
                      title: Text(user.username, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(user.email, style: const TextStyle(fontSize: 12)),
                      trailing: _isSharing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF3B5998)),
                            )
                          : null,
                      onTap: _isSharing ? null : () => _shareToUser(user),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

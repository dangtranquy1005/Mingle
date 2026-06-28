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
  String? _sharingUserId;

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

    setState(() => _sharingUserId = user.uid);

    try {
      // Gửi shared post vào chat
      await ChatService().sendSharedPost(
        senderId: widget.currentUserId!,
        receiverId: user.uid,
        postId: widget.post.postId,
      );

      if (mounted) {
        setState(() => _sharingUserId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã chia sẻ bài viết cho ${user.username}')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sharingUserId = null);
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
        border: Border(
          top: BorderSide(color: Colors.black, width: 2.5),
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
                    fontWeight: FontWeight.w900,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, color: Colors.black),
                ),
              ],
            ),
          ),
          const Divider(height: 2, thickness: 2, color: Colors.black),

          // Users List
          Expanded(
            child: FutureBuilder<List<UserModel>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.black));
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
                          border: Border.all(color: Colors.black, width: 1.5),
                        ),
                        child: CircleAvatar(
                          backgroundColor: Colors.grey[200],
                          backgroundImage: user.photoUrl.isNotEmpty
                              ? NetworkImage(user.photoUrl)
                              : null,
                          child: user.photoUrl.isEmpty
                              ? const Icon(Icons.person, color: Colors.black)
                              : null,
                        ),
                      ),
                      title: Text(user.username, style: const TextStyle(fontWeight: FontWeight.w900)),
                      subtitle: Text(user.email, style: const TextStyle(fontSize: 12)),
                      trailing: _sharingUserId == user.uid
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                            )
                          : null,
                      onTap: _sharingUserId != null ? null : () => _shareToUser(user),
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/message_model.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../services/chat_service.dart';
import '../../services/auth_service.dart';
import 'chat_screen.dart';
import 'select_user_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  Future<UserModel?> _getOtherUser(String chatId, String currentUserId) async {
    final parts = chatId.split('_');
    String otherUserId;
    if(parts[0]== currentUserId){
      otherUserId = parts[1];
    }
    else{
      otherUserId = parts[0];
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(otherUserId)
        .get();
    if (doc.exists) return UserModel.fromDoc(doc);
    return null;
  }

  Future<List<UserModel>> _getSuggestedUsers(String currentUserId, Set<String> messagedUserIds) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .limit(20)
          .get();
      
      final users = snapshot.docs
          .map((doc) => UserModel.fromDoc(doc))
          .where((user) => user.uid != currentUserId && !messagedUserIds.contains(user.uid))
          .toList();
      
      return users;
    } catch (e) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<UserProvider>().user;

    return Scaffold(
      appBar: AppBar(
        shape: const Border(),
        title: Text(
          currentUser?.username ?? 'Tin nhắn',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SelectUserScreen()),
              );
            },
            icon: const Icon(Icons.add_circle_outline, size: 28),
          ),
        ],
      ),
      body: currentUser == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<ChatModel>>(
        stream: ChatService().getChats(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Đã có lỗi xảy ra:\n${snapshot.error}', textAlign: TextAlign.center,),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final chats = snapshot.data ?? [];

          if (chats.isEmpty) {
            return _buildEmptyState(currentUser);
          }

          // Extract UIDs of users we have already chatted with
          final messagedUserIds = chats
              .where((c) => !c.isGroup)
              .expand((c) => c.participants)
              .where((uid) => uid != currentUser.uid)
              .toSet();

          return ListView.builder(
            itemCount: chats.length + 2, // 1 for suggestions, 1 for "Tin nhắn" title, then chats
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildSuggestedUsersSection(currentUser, messagedUserIds);
              }
              if (index == 1) {
                return const Padding(
                  padding: EdgeInsets.only(left: 16, top: 12, bottom: 8),
                  child: Text(
                    'Tin nhắn',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                );
              }

              final chat = chats[index - 2];
              if (chat.isGroup) {
                return ListTile(
                  leading: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    child: CircleAvatar(
                      backgroundColor: Colors.grey[200],
                      backgroundImage: chat.groupImage.isNotEmpty
                          ? NetworkImage(chat.groupImage)
                          : null,
                      child: chat.groupImage.isEmpty
                          ? const Icon(Icons.group, color: Colors.black)
                          : null,
                    ),
                  ),
                  title: Text(
                    chat.groupName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    chat.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  trailing: Text(
                    timeago.format(
                      chat.lastMessageTime.toDate(),
                      locale: 'vi',
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          groupChat: chat,
                        ),
                      ),
                    );
                  },
                );
              }

              return FutureBuilder<UserModel?>(
                future: _getOtherUser(chat.chatId, currentUser.uid),
                builder: (context, userSnap) {
                  if (!userSnap.hasData) {
                    return const ListTile(
                      leading: CircleAvatar(child: Icon(Icons.person)),
                      title: Text('...'),
                    );
                  }

                  final otherUser = userSnap.data!;
                  return ListTile(
                    leading: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 1.5),
                      ),
                      child: CircleAvatar(
                        backgroundColor: Colors.grey[200],
                        backgroundImage: otherUser.photoUrl.isNotEmpty
                            ? NetworkImage(otherUser.photoUrl)
                            : null,
                        child: otherUser.photoUrl.isEmpty
                            ? const Icon(Icons.person, color: Colors.black)
                            : null,
                      ),
                    ),
                    title: Text(
                      otherUser.username,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      chat.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.grey),
                    ),
                    trailing: Text(
                      timeago.format(
                        chat.lastMessageTime.toDate(),
                        locale: 'vi',
                      ),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            otherUser: otherUser,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(UserModel currentUser) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildSuggestedUsersSection(currentUser, {}),
          const SizedBox(height: 60),
          Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'Chưa có tin nhắn nào',
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSuggestedUsersSection(UserModel currentUser, Set<String> messagedUserIds) {
    return FutureBuilder<List<UserModel>>(
      future: _getSuggestedUsers(currentUser.uid, messagedUserIds),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final suggestedUsers = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Gợi ý cho bạn',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ),
            SizedBox(
              height: 95,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: suggestedUsers.length,
                itemBuilder: (context, index) {
                  final user = suggestedUsers[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(otherUser: user),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.black,
                                    width: 1.5,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(28),
                                  child: user.photoUrl.isNotEmpty
                                      ? Image.network(
                                          user.photoUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey[200],
                                              child: const Icon(Icons.person, size: 28, color: Colors.black),
                                            );
                                          },
                                        )
                                      : Container(
                                          color: Colors.grey[200],
                                          child: const Icon(Icons.person, size: 28, color: Colors.black),
                                        ),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: 60,
                            child: Text(
                              user.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}
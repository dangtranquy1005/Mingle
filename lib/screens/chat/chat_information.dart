import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../services/chat_service.dart';
import '../../services/storage_service.dart';
import '../profile/profile_screen.dart';
import 'add_members_screen.dart';
import '../../services/user_service.dart';

class ChatInformation extends StatefulWidget {
  final String chatId;
  final String chatName;
  final String chatImage;
  final bool isGroup;
  final List<Map<String, dynamic>> members;
  final UserModel? otherUser;

  const ChatInformation({
    Key? key,
    required this.chatId,
    required this.chatName,
    required this.chatImage,
    required this.isGroup,
    required this.members,
    this.otherUser,
  }) : super(key: key);

  @override
  State<ChatInformation> createState() => _ChatInformationState();
}

class _ChatInformationState extends State<ChatInformation> {
  bool isBlocked = false;
  String? _groupImageUrl;
  String? _createdBy;
  Stream<DocumentSnapshot>? _chatStream;

  @override
  void initState() {
    super.initState();
    _groupImageUrl = widget.chatImage;
    if (widget.isGroup) {
      _chatStream = FirebaseFirestore.instance.collection('chats').doc(widget.chatId).snapshots();
    }
    _loadChatDetails();
  }

  Future<void> _loadChatDetails() async {
    if (!widget.isGroup) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          _createdBy = doc.data()?['createdBy'] ?? '';
        });
      }
    } catch (e) {
      print('Error loading group creator: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<UserProvider>().user;

    if (!widget.isGroup) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Thông tin',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(name: widget.chatName, image: widget.chatImage, memberCount: 0),
              const SizedBox(height: 20),
              Container(height: 8, color: Colors.grey[200]),
              if (widget.otherUser != null) ...[
                _buildOptionTile(
                  icon: Icons.person_outline,
                  title: 'Xem trang cá nhân',
                  subtitle: 'Xem hồ sơ chi tiết của người này',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(userId: widget.otherUser!.uid),
                      ),
                    );
                  },
                ),
                _buildOptionTile(
                  icon: Icons.block,
                  title: 'Chặn',
                  subtitle: 'Bạn sẽ không nhận được tin nhắn từ người này',
                  value: isBlocked,
                  onChanged: (value) {
                    setState(() => isBlocked = value);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          value ? 'Đã chặn người dùng' : 'Đã bỏ chặn người dùng',
                        ),
                      ),
                    );
                  },
                ),
              ],
              _buildOptionTile(
                icon: Icons.delete_outline,
                title: 'Xóa cuộc trò chuyện',
                subtitle: 'Xóa tất cả tin nhắn trong cuộc trò chuyện này',
                textColor: Colors.red,
                onTap: () {
                  _showDeleteDialog();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Thông tin nhóm',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _chatStream,
        builder: (context, chatSnap) {
          if (chatSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!chatSnap.hasData || !chatSnap.data!.exists) {
            return const Center(child: Text('Không tìm thấy nhóm chat'));
          }

          final chatData = chatSnap.data!.data() as Map<String, dynamic>;
          final participants = List<String>.from(chatData['participants'] ?? []);
          final createdBy = chatData['createdBy'] ?? '';
          final groupImage = chatData['groupImage'] ?? '';
          final groupName = chatData['groupName'] ?? '';

          if (_groupImageUrl != groupImage) {
            _groupImageUrl = groupImage;
          }

          return FutureBuilder<List<UserModel>>(
            future: UserService().getUsersByUids(participants),
            builder: (context, usersSnap) {
              final memberUsers = usersSnap.data ?? [];

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(name: groupName, image: groupImage, memberCount: participants.length),
                    const SizedBox(height: 20),
                    Container(height: 8, color: Colors.grey[200]),
                    
                    _buildOptionTile(
                      icon: Icons.person_add_alt_1,
                      title: 'Thêm thành viên',
                      subtitle: 'Mời thêm bạn bè vào nhóm chat này',
                      onTap: () async {
                        final success = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddMembersScreen(
                              chatId: widget.chatId,
                              existingParticipantIds: participants,
                            ),
                          ),
                        );
                        if (success == true && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Đã thêm thành viên mới')),
                          );
                        }
                      },
                    ),

                    _buildOptionTile(
                      icon: Icons.exit_to_app,
                      title: 'Rời nhóm',
                      subtitle: 'Rời khỏi cuộc trò chuyện nhóm này',
                      textColor: Colors.red,
                      onTap: () {
                        _showLeaveGroupDialog(currentUser);
                      },
                    ),

                    if (createdBy.isNotEmpty && currentUser != null && createdBy == currentUser.uid)
                      _buildOptionTile(
                        icon: Icons.delete_forever,
                        title: 'Giải tán nhóm',
                        subtitle: 'Xóa hoàn toàn nhóm và tin nhắn đối với tất cả thành viên',
                        textColor: Colors.red,
                        onTap: () {
                          _showDissolveGroupDialog(currentUser);
                        },
                      ),

                    _buildOptionTile(
                      icon: Icons.delete_outline,
                      title: 'Xóa cuộc trò chuyện',
                      subtitle: 'Xóa lịch sử tin nhắn trên thiết bị của bạn',
                      textColor: Colors.red,
                      onTap: () {
                        _showDeleteDialog();
                      },
                    ),
                    
                    Container(height: 8, color: Colors.grey[200]),
                    
                    const Padding(
                      padding: EdgeInsets.only(left: 16, top: 16, bottom: 8),
                      child: Text(
                        'Thành viên nhóm',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    
                    if (memberUsers.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: memberUsers.length,
                        itemBuilder: (context, index) {
                          final user = memberUsers[index];
                          final isCreator = user.uid == createdBy;
                          return ListTile(
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundImage: user.photoUrl.isNotEmpty
                                  ? NetworkImage(user.photoUrl)
                                  : null,
                              child: user.photoUrl.isEmpty
                                  ? const Icon(Icons.person, size: 18)
                                  : null,
                            ),
                            title: Row(
                              children: [
                                Text(
                                  user.username,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                if (isCreator) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.blue[50],
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: Colors.blue[200]!, width: 0.5),
                                    ),
                                    child: const Text(
                                      'Trưởng nhóm',
                                      style: TextStyle(
                                        color: Colors.blue,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              user.email,
                              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProfileScreen(userId: user.uid),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    const SizedBox(height: 40),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader({required String name, required String image, required int memberCount}) {
    final currentUser = context.read<UserProvider>().user;

    return Column(
      children: [
        const SizedBox(height: 20),
        GestureDetector(
          onTap: widget.isGroup ? () => _changeGroupImage(currentUser) : null,
          child: Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(50),
                  child: image.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: image,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.person, size: 50),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.person, size: 50),
                          ),
                        )
                      : Container(
                          color: Colors.grey[300],
                          child: Icon(widget.isGroup ? Icons.group : Icons.person, size: 50),
                        ),
                ),
              ),
              if (widget.isGroup)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        if (widget.otherUser != null)
          Text(
            widget.otherUser!.email,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          )
        else
          Text(
            widget.isGroup
                ? '$memberCount thành viên'
                : 'Đang hoạt động',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
      ],
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? textColor,
    bool value = false,
    ValueChanged<bool>? onChanged,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: textColor ?? Colors.black87, size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: textColor ?? Colors.black,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (onChanged != null)
                Switch(
                  value: value,
                  onChanged: onChanged,
                  activeColor: Colors.blue,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog() {
    final currentUser = context.read<UserProvider>().user;
    if (currentUser == null) return;
    final outerContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa cuộc trò chuyện?'),
        content: const Text(
          'Lịch sử cuộc trò chuyện sẽ bị xóa trên thiết bị của bạn, nhưng người khác vẫn có thể xem được.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await ChatService().deleteChat(widget.chatId, currentUser.uid);
                if (mounted) {
                  Navigator.of(outerContext).popUntil((route) => route.isFirst);
                  ScaffoldMessenger.of(outerContext).showSnackBar(
                    const SnackBar(content: Text('Đã xóa cuộc trò chuyện')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(outerContext).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e')),
                  );
                }
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _changeGroupImage(UserModel? currentUser) async {
    if (currentUser == null) return;
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đang tải ảnh lên...')),
        );

        final url = await StorageService.uploadImage(File(image.path));
        if (url != null) {
          await ChatService().updateGroupImage(
            chatId: widget.chatId,
            imageUrl: url,
            userId: currentUser.uid,
            username: currentUser.username,
          );

          if (mounted) {
            setState(() {
              _groupImageUrl = url;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã cập nhật ảnh nhóm')),
            );
          }
        } else {
          throw Exception('Không nhận được URL ảnh từ máy chủ');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật ảnh: $e')),
        );
      }
    }
  }

  void _showLeaveGroupDialog(UserModel? currentUser) {
    if (currentUser == null) return;
    final outerContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rời khỏi nhóm?'),
        content: const Text(
          'Bạn có chắc chắn muốn rời khỏi nhóm này? Bạn sẽ không thể gửi hay nhận tin nhắn trong nhóm này nữa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              
              try {
                await ChatService().leaveGroupChat(
                  chatId: widget.chatId,
                  userId: currentUser.uid,
                  username: currentUser.username,
                );
                
                if (mounted) {
                  Navigator.of(outerContext).popUntil((route) => route.isFirst);
                  ScaffoldMessenger.of(outerContext).showSnackBar(
                    const SnackBar(content: Text('Đã rời khỏi nhóm')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(outerContext).showSnackBar(
                    SnackBar(content: Text('Lỗi rời nhóm: $e')),
                  );
                }
              }
            },
            child: const Text('Rời nhóm', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showDissolveGroupDialog(UserModel? currentUser) {
    if (currentUser == null) return;
    final outerContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Giải tán nhóm?'),
        content: const Text(
          'Hành động này sẽ xóa hoàn toàn nhóm chat và lịch sử tin nhắn đối với tất cả thành viên. Bạn có chắc chắn muốn giải tán nhóm?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              
              try {
                ScaffoldMessenger.of(outerContext).showSnackBar(
                  const SnackBar(content: Text('Đang giải tán nhóm...')),
                );
                
                await ChatService().dissolveGroup(widget.chatId);
                
                if (mounted) {
                  Navigator.of(outerContext).popUntil((route) => route.isFirst);
                  ScaffoldMessenger.of(outerContext).showSnackBar(
                    const SnackBar(content: Text('Đã giải tán nhóm chat')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(outerContext).showSnackBar(
                    SnackBar(content: Text('Lỗi giải tán nhóm: $e')),
                  );
                }
              }
            },
            child: const Text('Giải tán', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

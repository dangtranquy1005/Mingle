import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/user_model.dart';
import '../profile/profile_screen.dart';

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

  @override
  Widget build(BuildContext context) {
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
            _buildHeader(),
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

  Widget _buildHeader() {
    return Column(
      children: [
        const SizedBox(height: 20),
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
            child: widget.chatImage.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: widget.chatImage,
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
                    child: const Icon(Icons.person, size: 50),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.chatName,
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
                ? '${widget.members.length} thành viên'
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa cuộc trò chuyện?'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa cuộc trò chuyện này? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã xóa cuộc trò chuyện')),
              );
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

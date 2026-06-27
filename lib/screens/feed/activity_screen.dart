import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/notification_model.dart';
import '../../providers/user_provider.dart';
import '../../services/notification_service.dart';
import '../profile/profile_screen.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    if (user == null) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: NotificationService().getNotifications(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data ?? [];
          if (notifications.isEmpty) {
            return const Center(
              child: Text(
                'Không có thông báo nào',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              return ListTile(
                leading: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfileScreen(userId: notif.fromUserId),
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    child: CircleAvatar(
                      backgroundColor: Colors.grey[200],
                      backgroundImage: notif.fromUserPhotoUrl.isNotEmpty
                          ? CachedNetworkImageProvider(notif.fromUserPhotoUrl)
                          : null,
                      child: notif.fromUserPhotoUrl.isEmpty
                          ? const Icon(Icons.person, color: Colors.black)
                          : null,
                    ),
                  ),
                ),
                title: RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Colors.black),
                    children: [
                      TextSpan(
                        text: '${notif.fromUsername} ',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      TextSpan(
                        text: _getNotificationText(notif.type),
                      ),
                      if (notif.type == 'comment' && notif.commentText != null)
                        TextSpan(
                          text: ': "${notif.commentText}"',
                        ),
                    ],
                  ),
                ),
                subtitle: Text(
                  timeago.format(notif.timestamp.toDate(), locale: 'vi'),
                  style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                trailing: _buildTrailing(notif),
                onTap: () {
                  // Đánh dấu đã đọc
                  if (!notif.isRead) {
                    NotificationService().markAsRead(user.uid, notif.id);
                  }
                  // TODO: Chuyển hướng tới bài viết hoặc profile tùy loại
                },
              );
            },
          );
        },
      ),
    );
  }

  String _getNotificationText(String type) {
    switch (type) {
      case 'like':
        return 'đã thích bài viết của bạn.';
      case 'comment':
        return 'đã bình luận về bài viết của bạn';
      case 'follow':
        return 'đã bắt đầu theo dõi bạn.';
      default:
        return 'đã tương tác với bạn.';
    }
  }

  Widget? _buildTrailing(NotificationModel notif) {
    if (notif.type == 'follow') {
      return GestureDetector(
        onTap: () {
          // TODO: Toggle follow back
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black,
                offset: Offset(2, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: const Text(
            'Theo dõi',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      );
    } else if (notif.postMediaUrl != null && notif.postMediaUrl!.isNotEmpty) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black, width: 1.5),
        ),
        child: CachedNetworkImage(
          imageUrl: notif.postMediaUrl!,
          fit: BoxFit.cover,
        ),
      );
    }
    return null;
  }
}

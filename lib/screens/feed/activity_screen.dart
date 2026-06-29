import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../services/notification_service.dart';
import '../../services/user_service.dart';
import '../../services/post_service.dart';
import '../../widgets/post_card.dart';
import '../profile/profile_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  Stream<List<NotificationModel>>? _notificationsStream;
  String? _cachedUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = Provider.of<UserProvider>(context, listen: false).user;
      if (user != null) {
        NotificationService().markAllAsRead(user.uid);
      }
    });
  }

  Stream<List<NotificationModel>> _getNotificationsStream(String userId) {
    if (_notificationsStream == null || _cachedUserId != userId) {
      _cachedUserId = userId;
      _notificationsStream = NotificationService().getNotifications(userId);
    }
    return _notificationsStream!;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    if (user == null) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _getNotificationsStream(user.uid),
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
                trailing: _buildTrailing(notif, user),
                onTap: () async {
                  // Đánh dấu đã đọc
                  if (!notif.isRead) {
                    NotificationService().markAsRead(user.uid, notif.id);
                  }

                  if (notif.postId != null && notif.postId!.isNotEmpty) {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => const Center(
                        child: CircularProgressIndicator(color: Colors.black),
                      ),
                    );

                    try {
                      final post = await PostService().getPostById(notif.postId!);
                      if (context.mounted) {
                        Navigator.pop(context); // Dismiss loading dialog
                        if (post != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                appBar: AppBar(title: const Text('Bài viết')),
                                body: SingleChildScrollView(child: PostCard(post: post)),
                              ),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Bài viết không tồn tại hoặc đã bị xóa'),
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) {
                        Navigator.pop(context); // Dismiss loading dialog
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Có lỗi xảy ra: $e')),
                        );
                      }
                    }
                  } else if (notif.type == 'follow') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(userId: notif.fromUserId),
                      ),
                    );
                  }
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

  Widget? _buildTrailing(NotificationModel notif, UserModel currentUser) {
    if (notif.type == 'follow') {
      final isFollowing = currentUser.following.contains(notif.fromUserId);
      return GestureDetector(
        onTap: () {
          if (isFollowing) {
            UserService().unfollowUser(
              currentUserId: currentUser.uid,
              targetUserId: notif.fromUserId,
            );
          } else {
            UserService().followUser(
              currentUserId: currentUser.uid,
              targetUserId: notif.fromUserId,
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isFollowing ? Colors.grey[200] : Colors.black,
            border: Border.all(
              color: isFollowing ? Colors.grey[400]! : Colors.black,
              width: 1.5,
            ),
            boxShadow: isFollowing
                ? null
                : const [
                    BoxShadow(
                      color: Colors.black,
                      offset: Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: Text(
            isFollowing ? 'Đang theo dõi' : 'Theo dõi lại',
            style: TextStyle(
              color: isFollowing ? Colors.grey[700] : Colors.white,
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
          imageUrl: _getThumbnailUrl(notif.postMediaUrl!),
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: Colors.grey[200],
            child: const Center(
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.black),
              ),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            color: Colors.grey[300],
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.black54,
              size: 20,
            ),
          ),
        ),
      );
    }
    return null;
  }

  String _getThumbnailUrl(String mediaUrl) {
    if (mediaUrl.toLowerCase().contains('/video/upload/')) {
      final lastDotIndex = mediaUrl.lastIndexOf('.');
      if (lastDotIndex != -1) {
        return '${mediaUrl.substring(0, lastDotIndex)}.jpg';
      }
    }
    return mediaUrl;
  }
}

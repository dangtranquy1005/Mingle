import 'package:clone_mxh/screens/chat/chat_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../services/post_service.dart';
import '../../services/story_service.dart';
import '../../services/notification_service.dart';
import '../../models/post_model.dart';
import '../../models/story_model.dart';
import '../../models/notification_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/post_card.dart';
import '../../widgets/story_bar.dart';
import 'activity_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  int _postLimit = 5;
  final ScrollController _scrollController = ScrollController();

  Stream<List<PostModel>>? _feedPostsStream;
  List<dynamic>? _cachedFollowingAndMe;
  int? _cachedPostLimit;
  Stream<List<StoryModel>>? _storiesStream;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      // Khi cuộn gần cuối trang, tăng số lượng bài viết lấy về
      setState(() {
        _postLimit += 5;
      });
    }
  }

  Stream<List<PostModel>> _getFeedPostsStream(List<dynamic> followingAndMe, int postLimit) {
    final hasChanged = _cachedFollowingAndMe == null ||
        _cachedPostLimit != postLimit ||
        _cachedFollowingAndMe!.length != followingAndMe.length ||
        !_cachedFollowingAndMe!.every((e) => followingAndMe.contains(e));

    if (hasChanged) {
      _cachedFollowingAndMe = List.from(followingAndMe);
      _cachedPostLimit = postLimit;
      _feedPostsStream = PostService().getFeedPosts(followingAndMe, postLimit);
    }
    return _feedPostsStream!;
  }

  Stream<List<StoryModel>> _getStoriesStream() {
    _storiesStream ??= StoryService().getActiveStories();
    return _storiesStream!;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    if (user == null) return const Center(child: CircularProgressIndicator());

    final followingAndMe = [user.uid, ...user.following];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mingle',
          style: TextStyle(
            fontFamily: 'serif',
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          StreamBuilder<List<NotificationModel>>(
            stream: NotificationService().getNotifications(user.uid),
            builder: (context, snapshot) {
              final notifications = snapshot.data ?? [];
              final hasUnread = notifications.any((n) => !n.isRead);

              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.favorite_border),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ActivityScreen()),
                      );
                    },
                  ),
                  if (hasUnread)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _postLimit = 5;
            _cachedFollowingAndMe = null;
            _storiesStream = null;
          });
          await Future.delayed(const Duration(seconds: 1));
        },
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: StreamBuilder<List<StoryModel>>(
                stream: _getStoriesStream(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox.shrink();
                  return StoryBar(stories: snapshot.data!);
                },
              ),
            ),

            const SliverToBoxAdapter(child: Divider(height: 1)),

            StreamBuilder<List<PostModel>>(
              stream: _getFeedPostsStream(followingAndMe, _postLimit),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && _postLimit == 5) {
                  return const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  // Fallback: nếu following không có bài viết nào, hiển thị Khám phá
                  return _buildFallbackExplore();
                }

                final posts = snapshot.data!;
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      if (index == posts.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return PostCard(post: posts[index]);
                    },
                    childCount: posts.length + (posts.length >= _postLimit ? 1 : 0),
                  ),
                );
              },
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: 100),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackExplore() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Chào mừng đến với Mingle',
              style: TextStyle(color: Colors.grey[800], fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Hãy theo dõi một vài người để xem bài đăng của họ.',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }
}
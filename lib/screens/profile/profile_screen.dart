import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../models/post_model.dart';
import '../../providers/user_provider.dart';
import '../../services/user_service.dart';
import '../../services/post_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/post_card.dart';
import '../../main.dart';
import '../../constants/colors.dart';
import 'edit_profile_screen.dart';
import 'follow_list_screen.dart';
import '../upload/upload_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String userId;

  const ProfileScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final currentUser = context.watch<UserProvider>().user;
    final isMyProfile = currentUser?.uid == userId;
    final tabCount = isMyProfile ? 2 : 1;

    return DefaultTabController(
      length: tabCount,
      child: Scaffold(
        body: StreamBuilder<UserModel>(
          stream: UserService().streamUser(userId),
          builder: (context, userSnap) {
            if (!userSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final user = userSnap.data!;
            final isFollowing = currentUser?.following.contains(userId) ?? false;

            return StreamBuilder<List<PostModel>>(
              stream: PostService().getUserPosts(userId),
              builder: (context, postsSnap) {
                if (!postsSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final posts = postsSnap.data!;

                return NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverAppBar(
                      title: Text(user.username),
                      pinned: true,
                      actions: [
                        if (isMyProfile)
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: Colors.white),
                            color: Colors.white,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                              side: BorderSide(color: AppColors.darkSlate, width: 2),
                            ),
                            onSelected: (value) async {
                              if (value == 'change_password') {
                                _showChangePasswordDialog(context);
                              } else if (value == 'logout') {
                                await AuthService().logout();
                                if (context.mounted) {
                                  Navigator.of(context).pushAndRemoveUntil(
                                    MaterialPageRoute(builder: (_) => const MyApp()),
                                    (route) => false,
                                  );
                                }
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'change_password',
                                child: Row(
                                  children: [
                                    Icon(Icons.lock_outline, color: AppColors.darkSlate),
                                    SizedBox(width: 8),
                                    Text(
                                      'Đổi mật khẩu',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.darkSlate),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'logout',
                                child: Row(
                                  children: [
                                    Icon(Icons.logout, color: AppColors.darkSlate),
                                    SizedBox(width: 8),
                                    Text(
                                      'Đăng xuất',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.darkSlate),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: _buildProfileHeader(
                        context,
                        user: user,
                        currentUser: currentUser,
                        isMyProfile: isMyProfile,
                        isFollowing: isFollowing,
                        postCount: posts.length,
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _SliverAppBarDelegate(
                        TabBar(
                          indicatorColor: Colors.black,
                          labelColor: Colors.black,
                          unselectedLabelColor: Colors.grey,
                          tabs: [
                            const Tab(icon: Icon(Icons.grid_on)),
                            if (isMyProfile)
                              const Tab(icon: Icon(Icons.bookmark_border)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  body: TabBarView(
                    children: [
                      _buildPostsGrid(context, posts),
                      if (isMyProfile) _buildSavedPostsGrid(context, user.savedPosts),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildPostsGrid(BuildContext context, List<PostModel> posts) {
    if (posts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 8),
            Text('Chưa có bài đăng nào'),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(1),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 1,
        mainAxisSpacing: 1,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Bài viết')),
                  body: SingleChildScrollView(child: PostCard(post: post)),
                ),
              ),
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (post.isVideo)
                Container(
                  color: Colors.black87,
                  child: const Center(
                    child: Icon(Icons.videocam, color: Colors.white54, size: 40),
                  ),
                )
              else ...[
                CachedNetworkImage(
                  imageUrl: post.mediaUrl,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[300],
                    child: const Icon(Icons.error),
                  ),
                ),
                if (post.isMultiple)
                  const Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(Icons.collections, color: Colors.white, size: 20),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSavedPostsGrid(BuildContext context, List savedIds) {
    return FutureBuilder<List<PostModel>>(
      future: PostService().getSavedPosts(savedIds),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bookmark_border, size: 64, color: Colors.grey),
                SizedBox(height: 8),
                Text('Chưa lưu bài viết nào'),
              ],
            ),
          );
        }
        return _buildPostsGrid(context, posts);
      },
    );
  }

  Widget _buildProfileHeader(
      BuildContext context, {
        required UserModel user,
        required UserModel? currentUser,
        required bool isMyProfile,
        required bool isFollowing,
        required int postCount,
      }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar with black border and story add button for current user
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: user.photoUrl.isNotEmpty
                          ? CachedNetworkImageProvider(user.photoUrl)
                          : null,
                      child: user.photoUrl.isEmpty
                          ? const Icon(Icons.person, size: 40, color: Colors.black)
                          : null,
                    ),
                  ),
                  if (isMyProfile)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UploadScreen(initialTab: 1),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 24),

              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _statColumn('Bài đăng', '$postCount', AppColors.turquoise),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FollowListScreen(
                              title: 'Người theo dõi',
                              userIds: user.followers,
                            ),
                          ),
                        ),
                        child: _statColumn('Followers', '${user.followers.length}', AppColors.yellow),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FollowListScreen(
                              title: 'Đang theo dõi',
                              userIds: user.following,
                            ),
                          ),
                        ),
                        child: _statColumn('Following', '${user.following.length}', AppColors.coral.withOpacity(0.3)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            user.username,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.black),
          ),
          if (user.bio.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(user.bio, style: const TextStyle(fontSize: 14, color: Colors.black)),
          ],

          const SizedBox(height: 16),

          isMyProfile
              ? Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EditProfileScreen(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.yellow,
                            border: Border.all(color: AppColors.darkSlate, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.darkSlate,
                                offset: Offset(3, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'CHỈNH SỬA PROFILE',
                            style: TextStyle(
                              color: AppColors.darkSlate,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UploadScreen(initialTab: 0),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.turquoise,
                            border: Border.all(color: AppColors.darkSlate, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.darkSlate,
                                offset: Offset(3, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'THÊM BÀI VIẾT',
                            style: TextStyle(
                              color: AppColors.darkSlate,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : GestureDetector(
                  onTap: () {
                    if (currentUser == null) return;
                    if (isFollowing) {
                      UserService().unfollowUser(
                        currentUserId: currentUser.uid,
                        targetUserId: user.uid,
                      );
                    } else {
                      UserService().followUser(
                        currentUserId: currentUser.uid,
                        targetUserId: user.uid,
                      );
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isFollowing ? Colors.white : AppColors.coral,
                      border: Border.all(color: AppColors.darkSlate, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.darkSlate,
                          offset: Offset(3, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      isFollowing ? 'ĐANG THEO DÕI' : 'THEO DÕI',
                      style: TextStyle(
                        color: isFollowing ? AppColors.darkSlate : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _statColumn(String label, String count, Color bgColor) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(color: AppColors.darkSlate, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.darkSlate,
            offset: Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            count,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.darkSlate),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.darkSlate),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              backgroundColor: Colors.white,
              title: const Text(
                'ĐỔI MẬT KHẨU',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.darkSlate),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: oldPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Mật khẩu cũ',
                      filled: true,
                      fillColor: AppColors.lightGray,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Mật khẩu mới',
                      filled: true,
                      fillColor: AppColors.lightGray,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Xác nhận mật khẩu mới',
                      filled: true,
                      fillColor: AppColors.lightGray,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: AppColors.darkSlate, width: 2.5),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'HỦY',
                    style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                      side: BorderSide(color: AppColors.darkSlate, width: 1.5),
                    ),
                    elevation: 0,
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          final oldPass = oldPasswordController.text.trim();
                          final newPass = newPasswordController.text.trim();
                          final confirmPass = confirmPasswordController.text.trim();

                          if (oldPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Vui lòng điền đầy đủ thông tin')),
                            );
                            return;
                          }

                          if (newPass.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Mật khẩu tối thiểu phải từ 6 ký tự')),
                            );
                            return;
                          }

                          if (newPass != confirmPass) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Mật khẩu xác nhận không khớp')),
                            );
                            return;
                          }

                          setDialogState(() => isLoading = true);

                          final result = await AuthService().changePassword(
                            oldPassword: oldPass,
                            newPassword: newPass,
                          );

                          setDialogState(() => isLoading = false);

                          if (context.mounted) {
                            if (result == 'success') {
                              Navigator.pop(context); // Close dialog
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đổi mật khẩu thành công!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(result), backgroundColor: Colors.red),
                              );
                            }
                          }
                        },
                  child: isLoading
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'ĐỔI MẬT KHẨU',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';
import '../providers/user_provider.dart';
import '../services/post_service.dart';
import '../services/user_service.dart';
import '../constants/colors.dart';
import '../screens/feed/comment_screen.dart';
import '../screens/profile/profile_screen.dart';
import 'share_bottom_sheet.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  const PostCard({super.key, required this.post});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with AutomaticKeepAliveClientMixin {
  int _currentImageIndex = 0;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _showHeart = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (widget.post.isVideo && widget.post.mediaUrl.isNotEmpty) {
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    _videoController = VideoPlayerController.networkUrl(
      Uri.parse(widget.post.mediaUrl),
    );
    await _videoController!.initialize();
    _chewieController = ChewieController(
      videoPlayerController: _videoController!,
      autoPlay: false, // Sẽ tự động play nhờ VisibilityDetector
      looping: true,
      showControls: false, // Ẩn control để giống Instagram
      aspectRatio: _videoController!.value.aspectRatio,
      placeholder: Container(color: Colors.black),
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  void _handleDoubleTapLike(String? currentUserId, bool isLiked) {
    if (currentUserId == null) return;
    setState(() => _showHeart = true);
    
    // Nếu chưa like thì mới like, nếu đã like rồi thì double tap không unlike (theo chuẩn Instagram)
    if (!isLiked) {
      PostService().likePost(
        postId: widget.post.postId,
        userId: currentUserId,
        isLiked: false,
      );
    }

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  void _showShareBottomSheet(BuildContext context, String? currentUserId) {
    showModalBottomSheet(
      context: context,
      builder: (context) => ShareBottomSheet(
        post: widget.post,
        currentUserId: currentUserId,
      ),
    );
  }

  void _showEditPostDialog(BuildContext context) {
    final controller = TextEditingController(text: widget.post.description);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          backgroundColor: Colors.white,
          title: const Text(
            'SỬA BÀI VIẾT',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          content: TextField(
            controller: controller,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Nhập nội dung mô tả mới...',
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
                backgroundColor: AppColors.darkSlate,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                elevation: 0,
              ),
              onPressed: () async {
                final newDescription = controller.text.trim();
                await PostService().updatePostDescription(widget.post.postId, newDescription);
                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text(
                'LƯU',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final currentUser = context.watch<UserProvider>().user;
    final isLiked = currentUser != null && widget.post.isLikedBy(currentUser.uid);
    final isSaved = currentUser != null && currentUser.savedPosts.contains(widget.post.postId);

    return VisibilityDetector(
      key: Key(widget.post.postId),
      onVisibilityChanged: (info) {
        if (!mounted) return;
        if (!widget.post.isVideo || _videoController == null) return;
        if (info.visibleFraction > 0.6) {
          _videoController!.play();
        } else {
          _videoController!.pause();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.darkSlate, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: AppColors.darkSlate,
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ========== HEADER ==========
            Container(
              decoration: BoxDecoration(
                color: AppColors.turquoise.withOpacity(0.15),
                border: const Border(
                  bottom: BorderSide(color: AppColors.darkSlate, width: 2),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => ProfileScreen(userId: widget.post.ownerId),
                    )),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.darkSlate, width: 1.5),
                      ),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: widget.post.userPhotoUrl.isNotEmpty
                            ? CachedNetworkImageProvider(widget.post.userPhotoUrl)
                            : null,
                        child: widget.post.userPhotoUrl.isEmpty
                            ? const Icon(Icons.person, color: AppColors.darkSlate) : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => ProfileScreen(userId: widget.post.ownerId),
                      )),
                      child: Text(
                        widget.post.username,
                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.darkSlate),
                      ),
                    ),
                  ),
                  if (currentUser?.uid == widget.post.ownerId)
                    PopupMenuButton<String>(
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Sửa bài viết')),
                        const PopupMenuItem(value: 'delete', child: Text('Xóa bài')),
                      ],
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditPostDialog(context);
                        } else if (value == 'delete') {
                          PostService().deletePost(widget.post.postId);
                        }
                      },
                    ),
                ],
              ),
            ),

            // ========== MEDIA (ảnh hoặc video) ==========
            GestureDetector(
              onDoubleTap: () => _handleDoubleTapLike(currentUser?.uid, isLiked),
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.darkSlate, width: 2),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (widget.post.isVideo)
                      _buildVideoPlayer()
                    else
                      _buildImageCarousel(currentUser),

                    // Hiệu ứng thả tim
                    if (_showHeart)
                      TweenAnimationBuilder(
                        duration: const Duration(milliseconds: 300),
                        tween: Tween<double>(begin: 0.5, end: 1.2),
                        builder: (context, val, child) => Transform.scale(
                          scale: val,
                          child: const Icon(
                            Icons.favorite,
                            color: Colors.white,
                            size: 100,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ========== ACTION BUTTONS ==========
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (currentUser != null) {
                        PostService().likePost(
                          postId: widget.post.postId,
                          userId: currentUser.uid,
                          isLiked: isLiked,
                        );
                      }
                    },
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? AppColors.coral : AppColors.darkSlate,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => CommentScreen(post: widget.post),
                    )),
                    icon: const Icon(Icons.chat_bubble_outline, color: AppColors.darkSlate),
                  ),
                  IconButton(
                    onPressed: () => _showShareBottomSheet(context, currentUser?.uid),
                    icon: const Icon(Icons.ios_share, color: AppColors.darkSlate),
                  ),
                  const Spacer(),

                  // Chỉ số ảnh (nếu nhiều ảnh)
                  if (widget.post.isMultiple && !widget.post.isVideo)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        border: Border.all(color: AppColors.darkSlate, width: 1.5),
                      ),
                      child: Text(
                        '${_currentImageIndex + 1}/${widget.post.mediaUrls.length}',
                        style: const TextStyle(color: AppColors.darkSlate, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),

                  const Spacer(),

                  // Nút Save/Bookmark
                  IconButton(
                    onPressed: () {
                      if (currentUser != null) {
                        if (isSaved) {
                          UserService().unsavePost(currentUser.uid, widget.post.postId);
                        } else {
                          UserService().savePost(currentUser.uid, widget.post.postId);
                        }
                        // Cập nhật lại UI user provider locally
                        context.read<UserProvider>().loadUser();
                      }
                    },
                    icon: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: AppColors.darkSlate,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.darkSlate, thickness: 1.5, height: 1.5),

            // ========== CONTENT AREA (padded) ==========
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ========== LƯỢT LIKE ==========
                  Text(
                    '${widget.post.likeCount} lượt thích',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.darkSlate, fontSize: 14),
                  ),
                  const SizedBox(height: 6),

                  // ========== MÔ TẢ ==========
                  if (widget.post.description.isNotEmpty)
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(color: AppColors.darkSlate, fontSize: 13.5),
                        children: [
                          TextSpan(
                            text: '${widget.post.username} ',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          TextSpan(text: widget.post.description),
                        ],
                      ),
                    ),

                  const SizedBox(height: 6),

                  // ========== SỐ LƯỢNG BÌNH LUẬN ==========
                  StreamBuilder<List<CommentModel>>(
                    stream: PostService().getComments(widget.post.postId),
                    builder: (context, snapshot) {
                      final commentCount = snapshot.data?.length ?? 0;
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CommentScreen(post: widget.post),
                          ),
                        ),
                        child: Text(
                          commentCount > 0
                              ? 'Xem tất cả $commentCount bình luận'
                              : 'Chưa có bình luận nào',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 6),

                  // ========== THỜI GIAN ==========
                  Text(
                    timeago.format(widget.post.timestamp.toDate(), locale: 'vi'),
                    style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer() {
    if (_chewieController != null && _videoController!.value.isInitialized) {
      return AspectRatio(
        aspectRatio: _videoController!.value.aspectRatio,
        child: Chewie(controller: _chewieController!),
      );
    }
    return Container(
      height: 300,
      color: Colors.black,
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }

  Widget _buildImageCarousel(currentUser) {
    if (widget.post.mediaUrls.isEmpty) return const SizedBox.shrink();

    if (widget.post.mediaUrls.length == 1) {
      return CachedNetworkImage(
        imageUrl: widget.post.mediaUrls.first,
        width: double.infinity,
        fit: BoxFit.cover,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (_, __) => Container(
          height: 300,
          color: Colors.grey[200],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (_, __, ___) => Container(
          height: 300,
          color: Colors.grey[200],
          child: const Icon(Icons.error),
        ),
      );
    }

    // Nhiều ảnh → PageView (swipe)
    return Stack(
      children: [
        SizedBox(
          height: 300,
          child: PageView.builder(
            itemCount: widget.post.mediaUrls.length,
            onPageChanged: (index) => setState(() => _currentImageIndex = index),
            itemBuilder: (_, index) => CachedNetworkImage(
              imageUrl: widget.post.mediaUrls[index],
              fit: BoxFit.cover,
              fadeInDuration: Duration.zero,
              fadeOutDuration: Duration.zero,
              placeholder: (_, __) => Container(
                color: Colors.grey[200],
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
        ),
        // Dots indicator
        Positioned(
          bottom: 8,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.post.mediaUrls.length,
                  (index) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _currentImageIndex == index ? 8 : 6,
                height: _currentImageIndex == index ? 8 : 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentImageIndex == index
                      ? Colors.white
                      : Colors.white.withOpacity(0.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
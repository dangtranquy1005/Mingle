import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';
import 'storage_service.dart';
import 'notification_service.dart';

class PostService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // ==================== ĐĂNG BÀI (ảnh hoặc video) ====================
  Future<String> uploadPost({
    required List<File> mediaFiles, // Hỗ trợ nhiều file
    required String mediaType,      // 'image' hoặc 'video'
    required String description,
    required String userId,
    required String username,
    required String userPhotoUrl,
  }) async {
    try {
      final postId = _uuid.v4();
      List<String> mediaUrls = [];

      if (mediaType == 'video') {
        // Upload video
        final url = await StorageService.uploadVideo(mediaFiles.first);
        if (url == null) return 'Lỗi upload video';
        mediaUrls = [url];
      } else {
        // Upload nhiều ảnh
        mediaUrls = await StorageService.uploadMultipleImages(mediaFiles);
        if (mediaUrls.isEmpty) return 'Lỗi upload ảnh';
      }

      final post = PostModel(
        postId: postId,
        ownerId: userId,
        username: username,
        userPhotoUrl: userPhotoUrl,
        mediaUrls: mediaUrls,
        mediaType: mediaType,
        description: description,
        likes: {},
        timestamp: Timestamp.now(),
      );

      await _db.collection('posts').doc(postId).set(post.toMap());
      return 'success';
    } catch (e) {
      return e.toString();
    }
  }

  // ==================== LẤY FEED ====================
  Stream<List<PostModel>> getAllPosts() {
    return _db
        .collection('posts')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(PostModel.fromDoc).toList());
  }

  Stream<List<PostModel>> getFeedPosts(List followingAndMe, int limit) {
    if (followingAndMe.isEmpty) {
      return Stream.value([]);
    }
    
    // Lấy 200 bài viết mới nhất toàn hệ thống và lọc theo danh sách theo dõi ở client-side để tránh giới hạn 10 người của Firebase 'whereIn'
    return _db
        .collection('posts')
        .orderBy('timestamp', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) {
          final allPosts = snap.docs.map(PostModel.fromDoc).toList();
          return allPosts
              .where((post) => followingAndMe.contains(post.ownerId))
              .take(limit)
              .toList();
        });
  }

  Stream<List<PostModel>> getUserPosts(String userId) {
    return _db
        .collection('posts')
        .where('ownerId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PostModel.fromDoc).toList());
  }

  Future<List<PostModel>> getSavedPosts(List savedIds) async {
    if (savedIds.isEmpty) return [];
    final List<PostModel> posts = [];
    for (var i = 0; i < savedIds.length; i += 10) {
      final chunk = savedIds.skip(i).take(10).toList();
      final snap = await _db.collection('posts').where('postId', whereIn: chunk).get();
      posts.addAll(snap.docs.map(PostModel.fromDoc));
    }
    posts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return posts;
  }

  // ==================== LIKE ====================
  Future<void> likePost({
    required String postId,
    required String userId,
    required bool isLiked,
  }) async {
    final ref = _db.collection('posts').doc(postId);
    if (isLiked) {
      await ref.update({'likes.$userId': FieldValue.delete()});
    } else {
      await ref.update({'likes.$userId': true});
      
      // Gửi thông báo Like
      final postSnap = await ref.get();
      if (postSnap.exists) {
        final post = PostModel.fromDoc(postSnap);
        final userSnap = await _db.collection('users').doc(userId).get();
        if (userSnap.exists) {
          final userData = userSnap.data() as Map<String, dynamic>;
          NotificationService().sendNotification(
            toUserId: post.ownerId,
            fromUserId: userId,
            fromUsername: userData['username'] ?? '',
            fromUserPhotoUrl: userData['photoUrl'] ?? '',
            type: 'like',
            postId: postId,
            postMediaUrl: post.mediaUrls.isNotEmpty ? post.mediaUrls.first : null,
          );
        }
      }
    }
  }

  // ==================== COMMENT ====================
  Future<void> addComment({
    required String postId,
    required String userId,
    required String username,
    required String userPhotoUrl,
    required String text,
  }) async {
    final commentId = _uuid.v4();
    final comment = CommentModel(
      commentId: commentId,
      postId: postId,
      userId: userId,
      username: username,
      userPhotoUrl: userPhotoUrl,
      text: text,
      timestamp: Timestamp.now(),
    );
    await _db
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .set(comment.toMap());

    // Gửi thông báo Comment
    final postSnap = await _db.collection('posts').doc(postId).get();
    if (postSnap.exists) {
      final post = PostModel.fromDoc(postSnap);
      NotificationService().sendNotification(
        toUserId: post.ownerId,
        fromUserId: userId,
        fromUsername: username,
        fromUserPhotoUrl: userPhotoUrl,
        type: 'comment',
        postId: postId,
        postMediaUrl: post.mediaUrls.isNotEmpty ? post.mediaUrls.first : null,
        commentText: text,
      );
    }
  }

  Stream<List<CommentModel>> getComments(String postId) {
    return _db
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(CommentModel.fromDoc).toList());
  }

  Future<void> deletePost(String postId) async {
    try {
      // 1. Lấy thông tin bài viết để lấy danh sách URL media
      final doc = await _db.collection('posts').doc(postId).get();
      if (!doc.exists) return;
      final post = PostModel.fromDoc(doc);

      // 2. Xóa các file media đã upload trên Firebase Storage
      for (String url in post.mediaUrls) {
        try {
          if (url.isNotEmpty) {
            await FirebaseStorage.instance.refFromURL(url).delete();
          }
        } catch (e) {
          // Bỏ qua nếu file không tồn tại hoặc lỗi đường dẫn
          print('Lỗi khi xóa file Storage: $e');
        }
      }

      // 3. Xóa đệ quy các tài liệu bình luận trong subcollection 'comments'
      final commentsRef = _db.collection('posts').doc(postId).collection('comments');
      final commentsSnap = await commentsRef.get();
      final batch = _db.batch();
      for (var commentDoc in commentsSnap.docs) {
        batch.delete(commentDoc.reference);
      }
      await batch.commit();

      // 4. Xóa bài viết chính trên Firestore
      await _db.collection('posts').doc(postId).delete();
    } catch (e) {
      print('Lỗi khi xóa bài viết: $e');
    }
  }

  Future<PostModel?> getPostById(String postId) async {
    try {
      final snap = await _db.collection('posts').doc(postId).get();
      if (snap.exists) {
        return PostModel.fromDoc(snap);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> updatePostDescription(String postId, String description) async {
    await _db.collection('posts').doc(postId).update({
      'description': description,
    });
  }
}
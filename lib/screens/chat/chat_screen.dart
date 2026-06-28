import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';
import '../../models/user_model.dart';
import '../../models/message_model.dart';
import '../../models/post_model.dart';
import '../../providers/user_provider.dart';
import '../../services/chat_service.dart';
import '../../services/post_service.dart';
import '../../services/user_service.dart';
import 'chat_information.dart';
import 'select_user_screen.dart';
import 'fullscreen_video_player.dart';
import '../profile/profile_screen.dart';
import '../../widgets/post_card.dart';

class ChatScreen extends StatefulWidget {
  final UserModel? otherUser;
  final ChatModel? groupChat;

  const ChatScreen({
    super.key,
    this.otherUser,
    this.groupChat,
  }) : assert(otherUser != null || groupChat != null, 'Must provide either otherUser or groupChat');

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;
  final ImagePicker _imagePicker = ImagePicker();
  final Map<String, UserModel> _userCache = {};

  Future<UserModel?> _getUserInfo(String uid) async {
    if (_userCache.containsKey(uid)) {
      return _userCache[uid];
    }
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (doc.exists) {
      final user = UserModel.fromDoc(doc);
      _userCache[uid] = user;
      return user;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> _getGroupMembers() async {
    if (widget.groupChat == null) return [];
    final users = await UserService().getUsersByUids(widget.groupChat!.participants);
    return users.map((u) => {
      'name': u.username,
      'avatar': u.photoUrl,
      'uid': u.uid,
    }).toList();
  }
  Stream<List<MessageModel>>? _messagesStream;
  String? _currentUserId;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final user = context.read<UserProvider>().user;
    if (user == null || _messageController.text.trim().isEmpty) return;

    setState(() => _isSending = true);
    final text = _messageController.text.trim();
    _messageController.clear();

    if (widget.groupChat != null) {
      await ChatService().sendGroupMessage(
        senderId: user.uid,
        chatId: widget.groupChat!.chatId,
        text: text,
      );
    } else {
      await ChatService().sendMessage(
        senderId: user.uid,
        receiverId: widget.otherUser!.uid,
        text: text,
      );
    }

    if (mounted) {
      setState(() => _isSending = false);
      _scrollToBottom();
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        await _sendMedia(image.path, 'image');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (video != null) {
        await _sendMedia(video.path, 'video');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  Future<void> _sendMedia(String filePath, String type) async {
    final user = context.read<UserProvider>().user;
    if (user == null) return;

    setState(() => _isSending = true);

    try {
      if (widget.groupChat != null) {
        await ChatService().sendGroupMedia(
          senderId: user.uid,
          chatId: widget.groupChat!.chatId,
          filePath: filePath,
          mediaType: type,
        );
      } else {
        await ChatService().sendMedia(
          senderId: user.uid,
          receiverId: widget.otherUser!.uid,
          filePath: filePath,
          mediaType: type,
        );
      }

      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi gửi media: $e')),
        );
      }
    }
  }

  void _showMediaOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Colors.black, width: 2.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined, color: Colors.black),
              title: const Text('Chọn ảnh', style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined, color: Colors.black),
              title: const Text('Chọn video', style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _pickVideo();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Colors.black),
              title: const Text('Chụp ảnh', style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () async {
                Navigator.pop(context);
                try {
                  final XFile? image = await _imagePicker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    await _sendMedia(image.path, 'image');
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<UserProvider>().user;
    if (currentUser != null && (_messagesStream == null || _currentUserId != currentUser.uid)) {
      _currentUserId = currentUser.uid;
      final chatId = widget.groupChat?.chatId ?? ChatService().getChatId(currentUser.uid, widget.otherUser!.uid);
      ChatService().markChatAsRead(chatId, currentUser.uid);

      if (widget.groupChat != null) {
        _messagesStream = ChatService().getGroupMessages(widget.groupChat!.chatId);
      } else {
        _messagesStream = ChatService().getMessages(
          currentUser.uid,
          widget.otherUser!.uid,
        );
      }
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: GestureDetector(
          onTap: () async {
            if (currentUser == null) return;
            final chatId = widget.groupChat?.chatId ?? ChatService().getChatId(currentUser.uid, widget.otherUser!.uid);
            final members = widget.groupChat != null
                ? await _getGroupMembers()
                : [
                    {
                      'name': widget.otherUser!.username,
                      'avatar': widget.otherUser!.photoUrl,
                      'uid': widget.otherUser!.uid,
                    }
                  ];
            if (context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatInformation(
                    chatId: chatId,
                    chatName: widget.groupChat?.groupName ?? widget.otherUser!.username,
                    chatImage: widget.groupChat?.groupImage ?? widget.otherUser!.photoUrl,
                    isGroup: widget.groupChat != null,
                    members: members,
                    otherUser: widget.groupChat != null ? null : widget.otherUser,
                  ),
                ),
              );
            }
          },
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: widget.groupChat != null
                    ? (widget.groupChat!.groupImage.isNotEmpty
                        ? NetworkImage(widget.groupChat!.groupImage)
                        : null)
                    : (widget.otherUser!.photoUrl.isNotEmpty
                        ? NetworkImage(widget.otherUser!.photoUrl)
                        : null),
                child: (widget.groupChat != null
                        ? widget.groupChat!.groupImage.isEmpty
                        : widget.otherUser!.photoUrl.isEmpty)
                    ? Icon(widget.groupChat != null ? Icons.group : Icons.person, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.groupChat?.groupName ?? widget.otherUser!.username,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              if (currentUser == null) return;
              final chatId = widget.groupChat?.chatId ?? ChatService().getChatId(currentUser.uid, widget.otherUser!.uid);
              final members = widget.groupChat != null
                  ? await _getGroupMembers()
                  : [
                      {
                        'name': widget.otherUser!.username,
                        'avatar': widget.otherUser!.photoUrl,
                        'uid': widget.otherUser!.uid,
                      }
                    ];
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatInformation(
                      chatId: chatId,
                      chatName: widget.groupChat?.groupName ?? widget.otherUser!.username,
                      chatImage: widget.groupChat?.groupImage ?? widget.otherUser!.photoUrl,
                      isGroup: widget.groupChat != null,
                      members: members,
                      otherUser: widget.groupChat != null ? null : widget.otherUser,
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          // ========== DANH SÁCH TIN NHẮN ==========
          Expanded(
            child: currentUser == null
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('chats')
                        .doc(widget.groupChat?.chatId ??
                            ChatService().getChatId(currentUser.uid, widget.otherUser!.uid))
                        .snapshots(),
                    builder: (context, chatSnap) {
                      Timestamp? deleteTime;
                      if (chatSnap.hasData && chatSnap.data!.exists) {
                        final data = chatSnap.data!.data() as Map<String, dynamic>?;
                        if (data != null && data['deletedAt'] != null) {
                          final deletedAtMap = data['deletedAt'] as Map<String, dynamic>;
                          if (deletedAtMap.containsKey(currentUser.uid)) {
                            deleteTime = deletedAtMap[currentUser.uid] as Timestamp?;
                          }
                        }
                      }

                      return _messagesStream == null
                          ? const Center(child: CircularProgressIndicator())
                          : StreamBuilder<List<MessageModel>>(
                              stream: _messagesStream,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const Center(child: CircularProgressIndicator());
                                }

                                final allMessages = snapshot.data ?? [];
                                final messages = allMessages.where((msg) {
                                  if (deleteTime != null) {
                                    return msg.timestamp.compareTo(deleteTime!) > 0;
                                  }
                                  return true;
                                }).toList();

                                // Đánh dấu các tin nhắn chưa đọc từ đối phương là đã đọc
                                final unreadMessages = messages.where((msg) =>
                                    msg.senderId != currentUser.uid && !msg.isRead).toList();
                                if (unreadMessages.isNotEmpty) {
                                  final chatId = widget.groupChat?.chatId ??
                                      ChatService().getChatId(currentUser.uid, widget.otherUser!.uid);
                                  
                                  ChatService().markChatAsRead(chatId, currentUser.uid);
                                  for (var msg in unreadMessages) {
                                    ChatService().markAsRead(chatId, msg.messageId);
                                  }
                                }

                                _scrollToBottom();

                                if (messages.isEmpty) {
                                  return Center(
                                    child: Text(
                                      'Bắt đầu trò chuyện với ${widget.groupChat?.groupName ?? widget.otherUser!.username}',
                                      style: const TextStyle(color: Colors.grey),
                                    ),
                                  );
                                }

                                return ListView.builder(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  itemCount: messages.length,
                                  itemBuilder: (context, index) {
                                    final message = messages[index];
                                    final isMe = message.senderId == currentUser.uid;

                                    if (message.isSystem) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                                        child: Center(
                                          child: Text(
                                            message.text,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      );
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        mainAxisAlignment: isMe
                                            ? MainAxisAlignment.end
                                            : MainAxisAlignment.start,
                                        children: [
                                          if (!isMe) ...[
                                            if (widget.groupChat != null)
                                              FutureBuilder<UserModel?>(
                                                future: _getUserInfo(message.senderId),
                                                builder: (context, snap) {
                                                  final photoUrl = snap.data?.photoUrl ?? '';
                                                  return CircleAvatar(
                                                    radius: 14,
                                                    backgroundImage: photoUrl.isNotEmpty
                                                        ? NetworkImage(photoUrl)
                                                        : null,
                                                    child: photoUrl.isEmpty
                                                        ? const Icon(Icons.person, size: 14)
                                                        : null,
                                                  );
                                                },
                                              )
                                            else
                                              CircleAvatar(
                                                radius: 14,
                                                backgroundImage: widget.otherUser!.photoUrl.isNotEmpty
                                                    ? NetworkImage(widget.otherUser!.photoUrl)
                                                    : null,
                                                child: widget.otherUser!.photoUrl.isEmpty
                                                    ? const Icon(Icons.person, size: 14)
                                                    : null,
                                              ),
                                            const SizedBox(width: 8),
                                          ],
                                          Column(
                                            crossAxisAlignment: isMe
                                                ? CrossAxisAlignment.end
                                                : CrossAxisAlignment.start,
                                            children: [
                                              if (!isMe && widget.groupChat != null)
                                                FutureBuilder<UserModel?>(
                                                  future: _getUserInfo(message.senderId),
                                                  builder: (context, snap) {
                                                    if (snap.hasData) {
                                                      return Padding(
                                                        padding: const EdgeInsets.only(left: 4, bottom: 2),
                                                        child: Text(
                                                          snap.data!.username,
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.bold,
                                                            color: Colors.grey[600],
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                    return const SizedBox.shrink();
                                                  },
                                                ),
                                              if (message.mediaUrl != null && message.mediaUrl!.isNotEmpty)
                                                _buildMediaMessage(message, isMe)
                                              else if (message.sharedPostId != null && message.sharedPostId!.isNotEmpty)
                                                SharedPostMessageItem(postId: message.sharedPostId!)
                                              else
                                                Container(
                                                  constraints: BoxConstraints(
                                                    maxWidth:
                                                    MediaQuery.of(context).size.width * 0.65,
                                                  ),
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 10,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isMe ? Colors.black : Colors.white,
                                                    border: Border.all(color: Colors.black, width: 1.5),
                                                    borderRadius: BorderRadius.zero,
                                                  ),
                                                  child: Text(
                                                    message.text,
                                                    style: TextStyle(
                                                      color: isMe ? Colors.white : Colors.black,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              const SizedBox(height: 2),
                                              Text(
                                                timeago.format(
                                                  message.timestamp.toDate(),
                                                  locale: 'vi',
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            );
                    },
                  ),
          ),

          // ========== INPUT NHẮN TIN ==========
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.black, width: 2),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(
                left: 8,
                right: 8,
                top: 10,
                bottom: 10,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _isSending ? null : _showMediaOptions,
                    icon: Icon(
                      Icons.add_circle_outline,
                      color: _isSending ? Colors.grey : Colors.black,
                      size: 28,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      maxLines: null,
                      decoration: const InputDecoration(
                        hintText: 'Nhắn tin...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: Colors.black, width: 2),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: Colors.black, width: 2),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: Colors.black, width: 2.5),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: Icon(
                      Icons.send,
                      color: _isSending ? Colors.grey : Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaMessage(MessageModel message, bool isMe) {
    final isImage = message.mediaType == 'image';

    if (isImage) {
      // Hiển thị ảnh
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FullscreenImageViewer(imageUrl: message.mediaUrl!),
            ),
          );
        },
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.65,
          ),
          decoration: BoxDecoration(
            color: isMe ? Colors.black : Colors.white,
            border: Border.all(color: Colors.black, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.zero,
            child: Image.network(
              message.mediaUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 250,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: double.infinity,
                  height: 250,
                  color: Colors.grey[300],
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.black),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: double.infinity,
                  height: 250,
                  color: Colors.grey[300],
                  child: const Icon(Icons.error),
                );
              },
            ),
          ),
        ),
      );
    } else {
      // Hiển thị video
      return Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.65,
        ),
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          child: ChatVideoPlayer(videoUrl: message.mediaUrl!),
        ),
      );
    }
  }

}

class ChatVideoPlayer extends StatefulWidget {
  final String videoUrl;

  const ChatVideoPlayer({super.key, required this.videoUrl});

  @override
  State<ChatVideoPlayer> createState() => _ChatVideoPlayerState();
}

class _ChatVideoPlayerState extends State<ChatVideoPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializeController();
  }

  Future<void> _initializeController() async {
    try {
      _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        width: double.infinity,
        height: 250,
        color: Colors.grey[300],
        child: const Icon(Icons.error),
      );
    }

    if (!_isInitialized || _controller == null) {
      return Container(
        width: double.infinity,
        height: 250,
        color: Colors.grey[300],
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FullscreenVideoPlayer(videoUrl: widget.videoUrl),
          ),
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _controller!.value.aspectRatio,
            child: VideoPlayer(_controller!),
          ),
          Container(
            color: Colors.black.withOpacity(0.3),
            child: const Center(
              child: Icon(
                Icons.play_circle_filled,
                color: Colors.white,
                size: 50,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SharedPostMessageItem extends StatefulWidget {
  final String postId;

  const SharedPostMessageItem({super.key, required this.postId});

  @override
  State<SharedPostMessageItem> createState() => _SharedPostMessageItemState();
}

class _SharedPostMessageItemState extends State<SharedPostMessageItem> {
  late Future<PostModel?> _postFuture;

  @override
  void initState() {
    super.initState();
    _postFuture = PostService().getPostById(widget.postId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PostModel?>(
      future: _postFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: MediaQuery.of(context).size.width * 0.65,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return Container(
            width: MediaQuery.of(context).size.width * 0.65,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('Bài viết không tồn tại'),
          );
        }

        final post = snapshot.data!;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(userId: post.ownerId),
              ),
            );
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
          child: Container(
            width: MediaQuery.of(context).size.width * 0.65,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: Colors.black, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black,
                  offset: Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header - Username
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundImage: post.userPhotoUrl.isNotEmpty
                            ? CachedNetworkImageProvider(post.userPhotoUrl)
                            : null,
                        child: post.userPhotoUrl.isEmpty
                            ? const Icon(Icons.person, size: 16)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          post.username,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                // Thumbnail
                if (post.mediaUrls.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: post.mediaUrls.first,
                    width: double.infinity,
                    height: 150,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 150,
                      color: Colors.grey[300],
                    ),
                  ),
                // Caption
                if (post.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      post.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class FullscreenImageViewer extends StatelessWidget {
  final String imageUrl;

  const FullscreenImageViewer({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          boundaryMargin: const EdgeInsets.all(20),
          minScale: 0.5,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            errorWidget: (context, url, error) => const Icon(Icons.error, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
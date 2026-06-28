import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String messageId;
  final String senderId;
  final String text;
  final String? imageUrl;
  final String? mediaUrl;
  final String? mediaType; // 'image' hoặc 'video'
  final String? sharedPostId; // ID của bài viết được share
  final Timestamp timestamp;
  final bool isRead;
  final bool? _isSystem;

  bool get isSystem => _isSystem ?? false;

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.text,
    this.imageUrl,
    this.mediaUrl,
    this.mediaType,
    this.sharedPostId,
    required this.timestamp,
    required this.isRead,
    bool? isSystem,
  }) : _isSystem = isSystem;

  factory MessageModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      messageId: data['messageId'] ?? '',
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      imageUrl: data['imageUrl'],
      mediaUrl: data['mediaUrl'],
      mediaType: data['mediaType'],
      sharedPostId: data['sharedPostId'],
      timestamp: data['timestamp'] ?? Timestamp.now(),
      isRead: data['isRead'] ?? false,
      isSystem: data['isSystem'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'messageId': messageId,
      'senderId': senderId,
      'text': text,
      'imageUrl': imageUrl,
      'mediaUrl': mediaUrl,
      'mediaType': mediaType,
      'sharedPostId': sharedPostId,
      'timestamp': timestamp,
      'isRead': isRead,
      'isSystem': isSystem,
    };
  }
}

class ChatModel {
  final String chatId;
  final List<String> participants; // [userId1, userId2]
  final String lastMessage;
  final Timestamp lastMessageTime;
  final String lastSenderId;
  final bool isGroup;
  final String groupName;
  final String groupImage;
  final Map<String, Timestamp> deletedAt; // Map of userId -> timestamp when they deleted/cleared the chat
  final String createdBy; // UID of the user who created this group/chat
  final Map<String, bool> readBy; // Map of userId -> whether they read the last message

  ChatModel({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastSenderId,
    this.isGroup = false,
    this.groupName = '',
    this.groupImage = '',
    this.deletedAt = const {},
    this.createdBy = '',
    this.readBy = const {},
  });

  factory ChatModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    final deletedAtMap = data['deletedAt'] as Map<String, dynamic>? ?? {};
    final Map<String, Timestamp> deletedAt = {};
    deletedAtMap.forEach((key, value) {
      if (value is Timestamp) {
        deletedAt[key] = value;
      }
    });

    final readByMap = data['readBy'] as Map<String, dynamic>? ?? {};
    final Map<String, bool> readBy = {};
    readByMap.forEach((key, value) {
      if (value is bool) {
        readBy[key] = value;
      }
    });

    return ChatModel(
      chatId: data['chatId'] ?? '',
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: data['lastMessageTime'] ?? Timestamp.now(),
      lastSenderId: data['lastSenderId'] ?? '',
      isGroup: data['isGroup'] ?? false,
      groupName: data['groupName'] ?? '',
      groupImage: data['groupImage'] ?? '',
      deletedAt: deletedAt,
      createdBy: data['createdBy'] ?? '',
      readBy: readBy,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime,
      'lastSenderId': lastSenderId,
      'isGroup': isGroup,
      'groupName': groupName,
      'groupImage': groupImage,
      'deletedAt': deletedAt,
      'createdBy': createdBy,
      'readBy': readBy,
    };
  }
}
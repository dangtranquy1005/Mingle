import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';
import '../models/message_model.dart';
import 'storage_service.dart';
import 'notification_service.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();


  String getChatId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }


  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final chatId = getChatId(senderId, receiverId);
    final messageId = _uuid.v4();

    final message = MessageModel(
      messageId: messageId,
      senderId: senderId,
      text: text,
      timestamp: Timestamp.now(),
      isRead: false,
    );


    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .set(message.toMap());


    await _db.collection('chats').doc(chatId).set({
      'chatId': chatId,
      'participants': [senderId, receiverId],
      'lastMessage': text,
      'lastMessageTime': Timestamp.now(),
      'lastSenderId': senderId,
      'readBy': { senderId: true },
    }, SetOptions(merge: true));

    // Trigger push notification
    try {
      final senderSnap = await _db.collection('users').doc(senderId).get();
      final senderName = senderSnap.exists
          ? (senderSnap.data()?['username'] ?? 'Người dùng')
          : 'Người dùng';
      await NotificationService().sendFcmPushNotification(
        toUserId: receiverId,
        title: senderName,
        body: text,
      );
    } catch (e) {
      print('Error sending FCM notification for text message: $e');
    }
  }

  Future<void> sendMedia({
    required String senderId,
    required String receiverId,
    required String filePath,
    required String mediaType,
  }) async {
    final chatId = getChatId(senderId, receiverId);
    final messageId = _uuid.v4();
    
    try {
      // Upload file to Cloudinary
      final file = File(filePath);
      String? mediaUrl;
      
      if (mediaType == 'image') {
        mediaUrl = await StorageService.uploadImage(file);
      } else {
        mediaUrl = await StorageService.uploadVideo(file);
      }
      
      if (mediaUrl == null) {
        throw Exception('Lỗi upload media lên Cloudinary');
      }
      
      // Create message with media
      final message = MessageModel(
        messageId: messageId,
        senderId: senderId,
        text: '',
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        timestamp: Timestamp.now(),
        isRead: false,
      );
      
      // Save message to Firestore
      await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());
      
      // Update chat last message
      final displayText = mediaType == 'image' ? '📷 Ảnh' : '🎥 Video';
      await _db.collection('chats').doc(chatId).set({
        'chatId': chatId,
        'participants': [senderId, receiverId],
        'lastMessage': displayText,
        'lastMessageTime': Timestamp.now(),
        'lastSenderId': senderId,
        'readBy': { senderId: true },
      }, SetOptions(merge: true));

      // Trigger push notification
      try {
        final senderSnap = await _db.collection('users').doc(senderId).get();
        final senderName = senderSnap.exists
            ? (senderSnap.data()?['username'] ?? 'Người dùng')
            : 'Người dùng';
        await NotificationService().sendFcmPushNotification(
          toUserId: receiverId,
          title: senderName,
          body: 'Đã gửi một $displayText',
        );
      } catch (e) {
        print('Error sending FCM notification for media: $e');
      }
    } catch (e) {
      throw Exception('Lỗi gửi media: $e');
    }
  }

  Future<void> sendSharedPost({
    required String senderId,
    required String receiverId,
    required String postId,
  }) async {
    final chatId = getChatId(senderId, receiverId);
    final messageId = _uuid.v4();

    try {
      final message = MessageModel(
        messageId: messageId,
        senderId: senderId,
        text: '',
        sharedPostId: postId,
        timestamp: Timestamp.now(),
        isRead: false,
      );

      await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());

      await _db.collection('chats').doc(chatId).set({
        'chatId': chatId,
        'participants': [senderId, receiverId],
        'lastMessage': '📸 Bài viết được chia sẻ',
        'lastMessageTime': Timestamp.now(),
        'lastSenderId': senderId,
        'readBy': { senderId: true },
      }, SetOptions(merge: true));

      // Trigger push notification
      try {
        final senderSnap = await _db.collection('users').doc(senderId).get();
        final senderName = senderSnap.exists
            ? (senderSnap.data()?['username'] ?? 'Người dùng')
            : 'Người dùng';
        await NotificationService().sendFcmPushNotification(
          toUserId: receiverId,
          title: senderName,
          body: 'Đã chia sẻ một bài viết',
        );
      } catch (e) {
        print('Error sending FCM notification for shared post: $e');
      }
    } catch (e) {
      throw Exception('Lỗi chia sẻ bài viết: $e');
    }
  }


  Stream<List<MessageModel>> getMessages(String userId1, String userId2) {
    final chatId = getChatId(userId1, userId2);
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(MessageModel.fromDoc).toList());
  }


  Stream<List<ChatModel>> getChats(String userId) {
    return _db
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snap) {
          final chats = snap.docs.map(ChatModel.fromDoc).toList();
          final activeChats = chats.where((chat) {
            if (chat.deletedAt.containsKey(userId)) {
              final deleteTime = chat.deletedAt[userId]!;
              if (chat.lastMessageTime.compareTo(deleteTime) <= 0) {
                return false;
              }
            }
            return true;
          }).toList();
          activeChats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return activeChats;
        });
  }


  Future<void> markAsRead(String chatId, String messageId) async {
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .update({'isRead': true});
  }

  Future<void> markChatAsRead(String chatId, String userId) async {
    await _db.collection('chats').doc(chatId).update({
      'readBy.$userId': true,
    });
  }

  Future<ChatModel> createGroupChat({
    required String groupName,
    required List<String> participantIds,
  }) async {
    final chatId = _uuid.v4();
    final chat = ChatModel(
      chatId: chatId,
      participants: participantIds,
      lastMessage: 'Đã tạo nhóm "$groupName"',
      lastMessageTime: Timestamp.now(),
      lastSenderId: participantIds.first,
      isGroup: true,
      groupName: groupName,
      groupImage: '',
      createdBy: participantIds.first,
      readBy: { participantIds.first: true },
    );

    await _db.collection('chats').doc(chatId).set(chat.toMap());

    await sendGroupSystemMessage(
      chatId: chatId,
      text: 'Đã tạo nhóm "$groupName"',
    );

    return chat;
  }

  Stream<List<MessageModel>> getGroupMessages(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(MessageModel.fromDoc).toList());
  }

  Future<void> sendGroupMessage({
    required String senderId,
    required String chatId,
    required String text,
  }) async {
    final messageId = _uuid.v4();
    final message = MessageModel(
      messageId: messageId,
      senderId: senderId,
      text: text,
      timestamp: Timestamp.now(),
      isRead: false,
    );

    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .set(message.toMap());

    await _db.collection('chats').doc(chatId).update({
      'lastMessage': text,
      'lastMessageTime': Timestamp.now(),
      'lastSenderId': senderId,
      'readBy': { senderId: true },
    });
  }

  Future<void> sendGroupMedia({
    required String senderId,
    required String chatId,
    required String filePath,
    required String mediaType,
  }) async {
    final messageId = _uuid.v4();
    try {
      final file = File(filePath);
      String? mediaUrl;
      if (mediaType == 'image') {
        mediaUrl = await StorageService.uploadImage(file);
      } else {
        mediaUrl = await StorageService.uploadVideo(file);
      }

      if (mediaUrl == null) {
        throw Exception('Lỗi upload media');
      }

      final message = MessageModel(
        messageId: messageId,
        senderId: senderId,
        text: '',
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        timestamp: Timestamp.now(),
        isRead: false,
      );

      await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());

      final displayText = mediaType == 'image' ? '📷 Ảnh' : '🎥 Video';
      await _db.collection('chats').doc(chatId).update({
        'lastMessage': displayText,
        'lastMessageTime': Timestamp.now(),
        'lastSenderId': senderId,
        'readBy': { senderId: true },
      });
    } catch (e) {
      throw Exception('Lỗi gửi media: $e');
    }
  }

  Future<void> sendGroupSharedPost({
    required String senderId,
    required String chatId,
    required String postId,
  }) async {
    final messageId = _uuid.v4();
    try {
      final message = MessageModel(
        messageId: messageId,
        senderId: senderId,
        text: '',
        sharedPostId: postId,
        timestamp: Timestamp.now(),
        isRead: false,
      );

      await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());

      await _db.collection('chats').doc(chatId).update({
        'lastMessage': '📸 Bài viết được chia sẻ',
        'lastMessageTime': Timestamp.now(),
        'lastSenderId': senderId,
        'readBy': { senderId: true },
      });
    } catch (e) {
      throw Exception('Lỗi chia sẻ bài viết: $e');
    }
  }

  Future<void> sendGroupSystemMessage({
    required String chatId,
    required String text,
  }) async {
    final messageId = _uuid.v4();
    final message = MessageModel(
      messageId: messageId,
      senderId: 'system',
      text: text,
      timestamp: Timestamp.now(),
      isRead: true,
      isSystem: true,
    );

    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .set(message.toMap());

    await _db.collection('chats').doc(chatId).update({
      'lastMessage': text,
      'lastMessageTime': Timestamp.now(),
      'lastSenderId': 'system',
    });
  }

  Future<void> leaveGroupChat({
    required String chatId,
    required String userId,
    required String username,
  }) async {
    await _db.collection('chats').doc(chatId).update({
      'participants': FieldValue.arrayRemove([userId]),
    });

    await sendGroupSystemMessage(
      chatId: chatId,
      text: '$username đã rời nhóm',
    );
  }

  Future<void> updateGroupImage({
    required String chatId,
    required String imageUrl,
    required String userId,
    required String username,
  }) async {
    await _db.collection('chats').doc(chatId).update({
      'groupImage': imageUrl,
    });

    await sendGroupSystemMessage(
      chatId: chatId,
      text: '$username đã thay đổi ảnh nhóm',
    );
  }

  Future<void> deleteChat(String chatId, String userId) async {
    await _db.collection('chats').doc(chatId).set({
      'deletedAt': {
        userId: Timestamp.now(),
      }
    }, SetOptions(merge: true));
  }

  Future<void> dissolveGroup(String chatId) async {
    final messagesSnapshot = await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .get();

    final batch = _db.batch();
    for (var doc in messagesSnapshot.docs) {
      batch.delete(doc.reference);
    }

    batch.delete(_db.collection('chats').doc(chatId));
    await batch.commit();
  }

  Future<void> addParticipantsToGroupChat({
    required String chatId,
    required List<String> newParticipantIds,
    required String senderName,
    required List<String> newParticipantNames,
  }) async {
    await _db.collection('chats').doc(chatId).update({
      'participants': FieldValue.arrayUnion(newParticipantIds),
    });

    final namesJoined = newParticipantNames.join(', ');
    await sendGroupSystemMessage(
      chatId: chatId,
      text: '$senderName đã thêm $namesJoined vào nhóm',
    );
  }
}
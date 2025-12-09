import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Send admin reply to a specific user
  Future<void> sendAdminReply({
    required String userId,
    required String userName,
    required String message,
    String? imageUrl,
  }) async {
    try {
      final messageId = DateTime.now().millisecondsSinceEpoch.toString();

      final newMessage = Message(
        id: messageId,
        userId: userId, // Target user's ID
        userName: 'Admin',
        message: message,
        timestamp: DateTime.now(),
        isAdmin: true,
        isRead: false,
        imageUrl: imageUrl,
      );

      await _firestore
          .collection('messages')
          .doc(messageId)
          .set(newMessage.toMap());

      print('✅ Admin reply sent to $userName');
    } catch (e) {
      print('❌ Error sending admin reply: $e');
      rethrow;
    }
  }

  // Get messages for current user
  Stream<List<Message>> getUserMessages() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('⚠️ No user ID found');
        return Stream.value([]);
      }

      print('🔍 Loading messages for user: $userId');

      return _firestore
          .collection('messages')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Firestore error: $error');
        return Stream.value([]);
      }).map((snapshot) {
        print('📨 Received ${snapshot.docs.length} messages');
        return snapshot.docs.map((doc) {
          final data = doc.data();
          print('📄 Document data: $data');

          // Parse timestamp correctly
          dynamic timestamp = data['timestamp'];
          DateTime parsedTimestamp;

          if (timestamp is Timestamp) {
            parsedTimestamp = timestamp.toDate();
          } else if (timestamp is int) {
            parsedTimestamp = DateTime.fromMillisecondsSinceEpoch(timestamp);
          } else if (timestamp is String) {
            parsedTimestamp = DateTime.parse(timestamp);
          } else {
            parsedTimestamp = DateTime.now();
          }

          return Message(
            id: doc.id,
            userId: data['userId'] ?? '',
            userName: data['userName'] ?? 'User',
            message: data['message'] ?? '',
            timestamp: parsedTimestamp,
            isAdmin: data['isAdmin'] ?? false,
            isRead: data['isRead'] ?? false,
            imageUrl: data['imageUrl'],
          );
        }).toList();
      });
    } catch (e) {
      print('❌ Error in getUserMessages: $e');
      return Stream.value([]);
    }
  }

  // Get all user messages for admin dashboard
  Stream<List<Message>> getAllUserMessages() {
    return _firestore
        .collection('messages')
        .where('isAdmin', isEqualTo: false)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList());
  }

  // Send message (for both user and admin)
  Future<void> sendMessage({
    required String message,
    required bool isAdmin,
    String? userId, // Required for admin sending to specific user
    String? userName, // Required for admin sending to specific user
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception('Not authenticated');

    final messageData = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'userId': isAdmin ? userId! : currentUser.uid,
      'userName': isAdmin
          ? 'Admin'
          : (currentUser.displayName ??
              currentUser.email?.split('@')[0] ??
              'User'),
      'message': message,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'isAdmin': isAdmin,
      'isRead': isAdmin ? true : false, // Admin messages are always read
      'imageUrl': null,
    };

    await _firestore
        .collection('messages')
        .doc(messageData['id'] as String?)
        .set(messageData);
  }

  // Get chat users for admin dashboard
  Stream<List<Map<String, dynamic>>> getChatUsers() {
    return _firestore
        .collection('messages')
        .where('isAdmin', isEqualTo: false)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final usersMap = <String, Map<String, dynamic>>{};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final message = Message.fromMap(data);
        final userId = message.userId;

        if (!usersMap.containsKey(userId)) {
          // Get unread count for this user
          final unreadQuery = await _firestore
              .collection('messages')
              .where('userId', isEqualTo: userId)
              .where('isAdmin', isEqualTo: false)
              .where('isRead', isEqualTo: false)
              .get();

          // Check if admin has replied
          final adminReplyQuery = await _firestore
              .collection('messages')
              .where('userId', isEqualTo: userId)
              .where('isAdmin', isEqualTo: true)
              .limit(1)
              .get();

          usersMap[userId] = {
            'userId': userId,
            'userName': message.userName,
            'lastMessage': message.message,
            'lastMessageTime': message.timestamp.millisecondsSinceEpoch,
            'unreadCount': unreadQuery.docs.length,
            'hasAdminReply': adminReplyQuery.docs.isNotEmpty,
          };
        }
      }

      return usersMap.values.toList();
    });
  }

  // Get conversation with a specific user (for admin)
  Stream<List<Message>> getConversation(String userId) {
    return _firestore
        .collection('messages')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList());
  }

  // Send message from user
  Future<void> sendUserMessage({
    required String message,
    String? imageUrl,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('Not authenticated');

      final messageId = DateTime.now().millisecondsSinceEpoch.toString();

      final newMessage = Message(
        id: messageId,
        userId: currentUser.uid,
        userName: currentUser.displayName ??
            currentUser.email?.split('@')[0] ??
            'User',
        message: message,
        timestamp: DateTime.now(),
        isAdmin: false,
        isRead: false,
        imageUrl: imageUrl,
      );

      await _firestore
          .collection('messages')
          .doc(messageId)
          .set(newMessage.toMap());

      print('✅ User message sent');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // Mark user messages as read (admin dashboard)
  Future<void> markUserMessagesAsRead(String userId) async {
    final querySnapshot = await _firestore
        .collection('messages')
        .where('userId', isEqualTo: userId)
        .where('isAdmin', isEqualTo: false)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (var doc in querySnapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    if (querySnapshot.docs.isNotEmpty) {
      await batch.commit();
    }
  }

  // Get total unread messages count for admin
  Future<int> getAdminUnreadCount() async {
    final querySnapshot = await _firestore
        .collection('messages')
        .where('isAdmin', isEqualTo: false)
        .where('isRead', isEqualTo: false)
        .get();
    return querySnapshot.docs.length;
  }

  // Get user's unread message count
  Future<int> getUserUnreadCount() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return 0;

    final querySnapshot = await _firestore
        .collection('messages')
        .where('userId', isEqualTo: userId)
        .where('isAdmin', isEqualTo: true)
        .where('isRead', isEqualTo: false)
        .get();

    return querySnapshot.docs.length;
  }
}

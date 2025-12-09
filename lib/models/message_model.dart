import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final String id;
  final String userId;
  final String userName;
  final String message;
  final DateTime timestamp;
  final bool isAdmin;
  final bool isRead;
  final String? imageUrl;

  Message({
    required this.id,
    required this.userId,
    required this.userName,
    required this.message,
    required this.timestamp,
    required this.isAdmin,
    required this.isRead,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'message': message,
      'timestamp': timestamp.millisecondsSinceEpoch, // Store as int
      'isAdmin': isAdmin,
      'isRead': isRead,
      'imageUrl': imageUrl,
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    // Handle different timestamp formats
    DateTime timestamp;

    if (map['timestamp'] is Timestamp) {
      timestamp = (map['timestamp'] as Timestamp).toDate();
    } else if (map['timestamp'] is int) {
      timestamp = DateTime.fromMillisecondsSinceEpoch(map['timestamp']);
    } else if (map['timestamp'] is String) {
      timestamp = DateTime.parse(map['timestamp']);
    } else {
      timestamp = DateTime.now();
    }

    return Message(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      message: map['message'] ?? '',
      timestamp: timestamp,
      isAdmin: map['isAdmin'] ?? false,
      isRead: map['isRead'] ?? false,
      imageUrl: map['imageUrl'],
    );
  }
}

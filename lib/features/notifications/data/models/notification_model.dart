import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String title;
  final String body;
  final String targetType; // 'my_students' or 'all_users'
  final DateTime sentAt;
  final int recipientCount;
  final String? imageUrl;
  final bool? isRead; // For student notifications
  final DateTime? receivedAt; // For student notifications

  NotificationModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.title,
    required this.body,
    required this.targetType,
    required this.sentAt,
    this.recipientCount = 0,
    this.imageUrl,
    this.isRead,
    this.receivedAt,
  });

  // From Firestore
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? 'غير معروف',
      senderRole: data['senderRole'] ?? 'teacher',
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      targetType: data['targetType'] ?? 'my_students',
      sentAt: (data['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      recipientCount: data['recipientCount'] ?? 0,
      imageUrl: data['imageUrl'],
      isRead: data['isRead'],
      receivedAt: (data['receivedAt'] as Timestamp?)?.toDate(),
    );
  }

  // To Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'title': title,
      'body': body,
      'targetType': targetType,
      'sentAt': FieldValue.serverTimestamp(),
      'recipientCount': recipientCount,
      if (imageUrl != null) 'imageUrl': imageUrl,
    };
  }

  // Copy with
  NotificationModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? senderRole,
    String? title,
    String? body,
    String? targetType,
    DateTime? sentAt,
    int? recipientCount,
    String? imageUrl,
    bool? isRead,
    DateTime? receivedAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      title: title ?? this.title,
      body: body ?? this.body,
      targetType: targetType ?? this.targetType,
      sentAt: sentAt ?? this.sentAt,
      recipientCount: recipientCount ?? this.recipientCount,
      imageUrl: imageUrl ?? this.imageUrl,
      isRead: isRead ?? this.isRead,
      receivedAt: receivedAt ?? this.receivedAt,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/chat_encryption_service.dart';

class MessageModel {
  final String id;
  final String kostId;
  final String kostTitle;
  final String seekerName;
  final String seekerEmail;
  final String message;
  final String? reply;
  final bool isEncrypted;
  final DateTime createdAt;
  bool isRead;

  MessageModel({
    required this.id,
    required this.kostId,
    required this.kostTitle,
    required this.seekerName,
    required this.seekerEmail,
    required this.message,
    this.reply,
    this.isEncrypted = false,
    required this.createdAt,
    this.isRead = false,
  });

  String get decryptedMessage {
    if (message.isEmpty) return '';
    return ChatEncryptionService.decryptMessage(message);
  }

  String? get decryptedReply {
    if (reply == null || reply!.isEmpty) return reply;
    return ChatEncryptionService.decryptMessage(reply!);
  }

  factory MessageModel.fromMap(String id, Map<String, dynamic> data) {
    final ts = data['createdAt'];
    final date = ts is Timestamp
        ? ts.toDate()
        : DateTime.tryParse(ts?.toString() ?? '') ?? DateTime.now();

    return MessageModel(
      id: id,
      kostId: (data['kostId'] ?? '').toString(),
      kostTitle: (data['kostTitle'] ?? '-').toString(),
      seekerName: (data['seekerName'] ?? '-').toString(),
      seekerEmail: (data['seekerEmail'] ?? '-').toString(),
      message: (data['message'] ?? '').toString(),
      reply: data['reply']?.toString(),
      isEncrypted: data['isEncrypted'] == true,
      createdAt: date,
      isRead: data['isRead'] == true,
    );
  }
}
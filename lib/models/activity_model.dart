import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityModel {
  final String id;
  final String transactionId;
  final String action; // e.g., "Added", "Edited", "Deleted"
  final DateTime timestamp;
  final String userId;
  final String userName; // To display without performing a join lookup
  final String? note;

  ActivityModel({
    required this.id,
    required this.transactionId,
    required this.action,
    required this.timestamp,
    required this.userId,
    required this.userName,
    this.note,
  });

  factory ActivityModel.fromMap(Map<String, dynamic> data, String documentId) {
    return ActivityModel(
      id: documentId,
      transactionId: data['transactionId'] ?? '',
      action: data['action'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Unknown',
      note: data['note'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'transactionId': transactionId,
      'action': action,
      'timestamp': Timestamp.fromDate(timestamp),
      'userId': userId,
      'userName': userName,
      'note': note,
    };
  }
}

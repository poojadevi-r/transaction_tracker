import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  final String id;
  final double amount;
  final DateTime datetime;
  final String labelId;
  final String? remarks;
  final String createdBy;

  TransactionModel({
    required this.id,
    required this.amount,
    required this.datetime,
    required this.labelId,
    this.remarks,
    required this.createdBy,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> data, String documentId) {
    return TransactionModel(
      id: documentId,
      amount: (data['amount'] ?? 0.0).toDouble(),
      datetime: (data['datetime'] as Timestamp).toDate(),
      labelId: data['labelId'] ?? '',
      remarks: data['remarks'],
      createdBy: data['createdBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'datetime': Timestamp.fromDate(datetime),
      'labelId': labelId,
      'remarks': remarks,
      'createdBy': createdBy,
    };
  }
}

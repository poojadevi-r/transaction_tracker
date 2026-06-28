import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../models/label_model.dart';
import '../models/activity_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collection References
  CollectionReference get _labelsRef => _db.collection('labels');
  CollectionReference get _transactionsRef => _db.collection('transactions');
  CollectionReference get _activityRef => _db.collection('activity_log');

  // --- Transactions ---
  
  Stream<List<TransactionModel>> getTransactions() {
    return _transactionsRef.orderBy('datetime', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    });
  }

  Stream<TransactionModel?> getTransactionStream(String id) {
    return _transactionsRef.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  Stream<LabelModel?> getLabelStream(String id) {
    if (id.isEmpty) return Stream.value(null);
    return _labelsRef.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return LabelModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  Future<String> addTransaction(TransactionModel transaction, ActivityModel activity) async {
    WriteBatch batch = _db.batch();
    
    // Add Transaction
    DocumentReference txDoc = _transactionsRef.doc();
    batch.set(txDoc, transaction.toMap());

    // Add Activity Logic
    DocumentReference actDoc = _activityRef.doc();
    Map<String, dynamic> actData = activity.toMap();
    actData['transactionId'] = txDoc.id; // Link activity to new transaction id
    batch.set(actDoc, actData);

    await batch.commit();
    return txDoc.id;
  }

  Future<void> updateTransaction(String id, TransactionModel transaction, ActivityModel activity) async {
    WriteBatch batch = _db.batch();
    
    batch.update(_transactionsRef.doc(id), transaction.toMap());

    DocumentReference actDoc = _activityRef.doc();
    batch.set(actDoc, activity.toMap());

    await batch.commit();
  }

  Future<void> deleteTransaction(String id, ActivityModel activity) async {
    WriteBatch batch = _db.batch();
    
    batch.delete(_transactionsRef.doc(id));
    
    DocumentReference actDoc = _activityRef.doc();
    batch.set(actDoc, activity.toMap());

    await batch.commit();
  }

  // --- Labels ---
  
  Stream<List<LabelModel>> getLabels() {
    return _labelsRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => LabelModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    });
  }

  Future<String> addLabel(LabelModel label) async {
    // Check for duplicate name
    final existing = await _labelsRef.where('name', isEqualTo: label.name).get();
    if (existing.docs.isNotEmpty) {
      throw Exception('A label with this name already exists.');
    }
    final docRef = await _labelsRef.add(label.toMap());
    return docRef.id;
  }

  Future<void> updateLabel(String id, LabelModel label) async {
    await _labelsRef.doc(id).update(label.toMap());
  }

  // --- Activity Log ---
  
  Stream<List<ActivityModel>> getActivityLog(String transactionId) {
    return _activityRef
        .where('transactionId', isEqualTo: transactionId)
        .snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ActivityModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    });
  }
}

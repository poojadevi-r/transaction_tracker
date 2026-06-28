import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:transaction_tracker/models/transaction_model.dart';

void main() {
  group('TransactionModel', () {
    final testDate = DateTime(2025, 6, 15, 10, 30);
    final testTimestamp = Timestamp.fromDate(testDate);

    final validMap = {
      'amount': 1500.50,
      'datetime': testTimestamp,
      'labelId': 'label-001',
      'remarks': 'Test payment',
      'createdBy': 'user-abc',
    };

    test('fromMap creates model with all fields', () {
      final model = TransactionModel.fromMap(validMap, 'doc-123');

      expect(model.id, 'doc-123');
      expect(model.amount, 1500.50);
      expect(model.datetime, testDate);
      expect(model.labelId, 'label-001');
      expect(model.remarks, 'Test payment');
      expect(model.createdBy, 'user-abc');
    });

    test('fromMap handles missing amount (defaults to 0.0)', () {
      final map = Map<String, dynamic>.from(validMap)..remove('amount');
      final model = TransactionModel.fromMap(map, 'doc-456');
      expect(model.amount, 0.0);
    });

    test('fromMap handles integer amount (coerced to double)', () {
      final map = Map<String, dynamic>.from(validMap);
      map['amount'] = 2000; // int in Firestore
      final model = TransactionModel.fromMap(map, 'doc-789');
      expect(model.amount, 2000.0);
      expect(model.amount, isA<double>());
    });

    test('fromMap handles null remarks', () {
      final map = Map<String, dynamic>.from(validMap)..remove('remarks');
      final model = TransactionModel.fromMap(map, 'doc-101');
      expect(model.remarks, isNull);
    });

    test('fromMap handles missing labelId (defaults to empty string)', () {
      final map = Map<String, dynamic>.from(validMap)..remove('labelId');
      final model = TransactionModel.fromMap(map, 'doc-102');
      expect(model.labelId, '');
    });

    test('fromMap handles missing createdBy (defaults to empty string)', () {
      final map = Map<String, dynamic>.from(validMap)..remove('createdBy');
      final model = TransactionModel.fromMap(map, 'doc-103');
      expect(model.createdBy, '');
    });

    test('toMap contains all expected keys', () {
      final model = TransactionModel.fromMap(validMap, 'doc-123');
      final map = model.toMap();

      expect(map.containsKey('amount'), isTrue);
      expect(map.containsKey('datetime'), isTrue);
      expect(map.containsKey('labelId'), isTrue);
      expect(map.containsKey('remarks'), isTrue);
      expect(map.containsKey('createdBy'), isTrue);
      // id is NOT stored in the map (it is the document ID)
      expect(map.containsKey('id'), isFalse);
    });

    test('toMap stores datetime as Timestamp', () {
      final model = TransactionModel.fromMap(validMap, 'doc-123');
      final map = model.toMap();
      expect(map['datetime'], isA<Timestamp>());
    });

    test('toMap round-trip preserves data', () {
      final model = TransactionModel.fromMap(validMap, 'doc-123');
      final map = model.toMap();
      final restored = TransactionModel.fromMap(map, 'doc-123');

      expect(restored.amount, model.amount);
      expect(restored.datetime, model.datetime);
      expect(restored.labelId, model.labelId);
      expect(restored.remarks, model.remarks);
      expect(restored.createdBy, model.createdBy);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:transaction_tracker/models/activity_model.dart';

void main() {
  group('ActivityModel', () {
    final testDate = DateTime(2025, 6, 15, 14, 0);
    final testTimestamp = Timestamp.fromDate(testDate);

    final validMap = {
      'transactionId': 'tx-001',
      'action': 'Added',
      'timestamp': testTimestamp,
      'userId': 'user-xyz',
      'userName': 'Alice',
      'note': 'Initial entry',
    };

    test('fromMap creates model with all fields', () {
      final model = ActivityModel.fromMap(validMap, 'act-001');

      expect(model.id, 'act-001');
      expect(model.transactionId, 'tx-001');
      expect(model.action, 'Added');
      expect(model.timestamp, testDate);
      expect(model.userId, 'user-xyz');
      expect(model.userName, 'Alice');
      expect(model.note, 'Initial entry');
    });

    test('fromMap handles missing note (null)', () {
      final map = Map<String, dynamic>.from(validMap)..remove('note');
      final model = ActivityModel.fromMap(map, 'act-002');
      expect(model.note, isNull);
    });

    test('fromMap uses default userName when missing', () {
      final map = Map<String, dynamic>.from(validMap)..remove('userName');
      final model = ActivityModel.fromMap(map, 'act-003');
      expect(model.userName, 'Unknown');
    });

    test('fromMap handles missing transactionId', () {
      final map = Map<String, dynamic>.from(validMap)..remove('transactionId');
      final model = ActivityModel.fromMap(map, 'act-004');
      expect(model.transactionId, '');
    });

    test('fromMap handles missing action', () {
      final map = Map<String, dynamic>.from(validMap)..remove('action');
      final model = ActivityModel.fromMap(map, 'act-005');
      expect(model.action, '');
    });

    test('toMap contains all expected keys (no id)', () {
      final model = ActivityModel.fromMap(validMap, 'act-001');
      final map = model.toMap();

      expect(map.containsKey('transactionId'), isTrue);
      expect(map.containsKey('action'), isTrue);
      expect(map.containsKey('timestamp'), isTrue);
      expect(map.containsKey('userId'), isTrue);
      expect(map.containsKey('userName'), isTrue);
      expect(map.containsKey('note'), isTrue);
      expect(map.containsKey('id'), isFalse);
    });

    test('toMap stores timestamp as Timestamp', () {
      final model = ActivityModel.fromMap(validMap, 'act-001');
      final map = model.toMap();
      expect(map['timestamp'], isA<Timestamp>());
    });

    test('toMap round-trip preserves data', () {
      final model = ActivityModel.fromMap(validMap, 'act-001');
      final restored = ActivityModel.fromMap(model.toMap(), 'act-001');

      expect(restored.transactionId, model.transactionId);
      expect(restored.action, model.action);
      expect(restored.timestamp, model.timestamp);
      expect(restored.userId, model.userId);
      expect(restored.userName, model.userName);
      expect(restored.note, model.note);
    });

    test('all action types are distinct strings', () {
      final actions = ['Added', 'Edited', 'Deleted'];
      for (final action in actions) {
        final map = Map<String, dynamic>.from(validMap);
        map['action'] = action;
        final model = ActivityModel.fromMap(map, 'act-x');
        expect(model.action, action);
      }
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:transaction_tracker/models/label_model.dart';

void main() {
  group('LabelModel', () {
    const validMap = {
      'name': 'Groceries',
      'colorCode': '#FF5722',
      'iconName': 'shopping_cart',
    };

    test('fromMap creates model with all fields', () {
      final model = LabelModel.fromMap(validMap, 'label-001');

      expect(model.id, 'label-001');
      expect(model.name, 'Groceries');
      expect(model.colorCode, '#FF5722');
      expect(model.iconName, 'shopping_cart');
    });

    test('fromMap uses default colorCode when missing', () {
      final map = Map<String, dynamic>.from(validMap)..remove('colorCode');
      final model = LabelModel.fromMap(map, 'label-002');
      expect(model.colorCode, '#000000');
    });

    test('fromMap uses default iconName when missing', () {
      final map = Map<String, dynamic>.from(validMap)..remove('iconName');
      final model = LabelModel.fromMap(map, 'label-003');
      expect(model.iconName, 'label');
    });

    test('fromMap uses empty name when missing', () {
      final map = Map<String, dynamic>.from(validMap)..remove('name');
      final model = LabelModel.fromMap(map, 'label-004');
      expect(model.name, '');
    });

    test('toMap contains all expected keys (no id)', () {
      final model = LabelModel.fromMap(validMap, 'label-001');
      final map = model.toMap();

      expect(map.containsKey('name'), isTrue);
      expect(map.containsKey('colorCode'), isTrue);
      expect(map.containsKey('iconName'), isTrue);
      expect(map.containsKey('id'), isFalse);
    });

    test('toMap round-trip preserves data', () {
      final model = LabelModel.fromMap(validMap, 'label-001');
      final restored = LabelModel.fromMap(model.toMap(), 'label-001');

      expect(restored.name, model.name);
      expect(restored.colorCode, model.colorCode);
      expect(restored.iconName, model.iconName);
    });

    test('copyWith updates only specified fields', () {
      final model = LabelModel.fromMap(validMap, 'label-001');
      final updated = model.copyWith(name: 'Utilities');

      expect(updated.name, 'Utilities');
      expect(updated.colorCode, model.colorCode); // unchanged
      expect(updated.iconName, model.iconName);   // unchanged
      expect(updated.id, model.id);               // unchanged
    });

    test('copyWith with no args produces identical model', () {
      final model = LabelModel.fromMap(validMap, 'label-001');
      final copy = model.copyWith();

      expect(copy.id, model.id);
      expect(copy.name, model.name);
      expect(copy.colorCode, model.colorCode);
      expect(copy.iconName, model.iconName);
    });

    test('equality is based on id', () {
      final model1 = LabelModel.fromMap(validMap, 'label-001');
      final model2 = LabelModel.fromMap({'name': 'Other', 'colorCode': '#000', 'iconName': 'x'}, 'label-001');
      final model3 = LabelModel.fromMap(validMap, 'label-999');

      expect(model1, equals(model2)); // same id = equal
      expect(model1, isNot(equals(model3))); // different id = not equal
    });

    test('hashCode is based on id', () {
      final model1 = LabelModel.fromMap(validMap, 'label-001');
      final model2 = LabelModel.fromMap(validMap, 'label-001');
      expect(model1.hashCode, equals(model2.hashCode));
    });

    group('LabelModelX extension', () {
      test('color property resolves correctly', () {
        final model = LabelModel(id: '1', name: 'Test', colorCode: '#FF5722', iconName: 'e59c');
        expect(model.color, equals(const Color(0xFFFF5722)));
      });

      test('iconData resolves correctly for valid hex string', () {
        final model = LabelModel(id: '1', name: 'Test', colorCode: '#000', iconName: 'e8cc'); // shopping_cart
        expect(model.iconData.codePoint, 0xe8cc);
        expect(model.iconData.fontFamily, 'MaterialIcons');
      });

      test('iconData defaults to Icons.label on invalid hex string', () {
        final model = LabelModel(id: '1', name: 'Test', colorCode: '#000', iconName: 'invalid');
        expect(model.iconData, equals(Icons.label));
      });
    });
  });
}

import 'package:flutter/material.dart';

class LabelModel {
  final String id;
  final String name;
  final String colorCode; // Hex string e.g., "#FF0000"
  final String iconName;  // E.g., MaterialIcons string name like "shopping_cart"

  LabelModel({
    required this.id,
    required this.name,
    required this.colorCode,
    required this.iconName,
  });

  factory LabelModel.fromMap(Map<String, dynamic> data, String documentId) {
    return LabelModel(
      id: documentId,
      name: data['name'] ?? '',
      colorCode: data['colorCode'] ?? '#000000',
      iconName: data['iconName'] ?? 'label',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'colorCode': colorCode,
      'iconName': iconName,
    };
  }

  LabelModel copyWith({
    String? id,
    String? name,
    String? colorCode,
    String? iconName,
  }) {
    return LabelModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorCode: colorCode ?? this.colorCode,
      iconName: iconName ?? this.iconName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LabelModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Extension to provide Flutter-specific objects from the [LabelModel] data.
extension LabelModelX on LabelModel {
  /// Resolves the [colorCode] into a Flutter [Color].
  Color get color => Color(int.parse(colorCode.replaceFirst('#', '0xFF')));

  /// Resolves the [iconName] hex string into [IconData].
  /// 
  /// Assumes [iconName] is a hex string (e.g., "e59c" for 'shopping_cart').
  /// Defaults to [Icons.label] if parsing fails.
  IconData get iconData {
    try {
      return IconData(
        int.parse('0x$iconName'),
        fontFamily: 'MaterialIcons',
      );
    } catch (_) {
      return Icons.label;
    }
  }
}

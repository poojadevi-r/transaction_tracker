import '../models/label_model.dart';

/// Utility class for label-related operations.
class LabelUtils {
  LabelUtils._(); // Prevent instantiation

  /// Finds a label by its ID in a list of labels.
  /// 
  /// Returns null if the label is not found or if the [id] is empty.
  static LabelModel? getLabel(List<LabelModel> labels, String id) {
    if (id.isEmpty) return null;
    try {
      return labels.firstWhere((label) => label.id == id);
    } catch (_) {
      return null;
    }
  }
}

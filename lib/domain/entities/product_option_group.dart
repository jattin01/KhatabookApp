import 'package:equatable/equatable.dart';

/// Catalog products the user may have meant by [itemName] (a loosely matched
/// sale item). Shown as buttons; tapping one sends its name as the next message.
class ProductOptionGroup extends Equatable {
  /// Creates a product option group.
  const ProductOptionGroup({required this.itemName, this.options = const []});

  /// Parses `{item_name, options}` from the chat response.
  factory ProductOptionGroup.fromJson(Map<String, dynamic> json) =>
      ProductOptionGroup(
        itemName: json['item_name'] as String? ?? '',
        options: (json['options'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .where((o) => o.trim().isNotEmpty)
            .toList(),
      );

  /// The name as the user said it, e.g. "masmati rice".
  final String itemName;

  /// Catalog product names to choose from.
  final List<String> options;

  @override
  List<Object?> get props => <Object?>[itemName, options];
}

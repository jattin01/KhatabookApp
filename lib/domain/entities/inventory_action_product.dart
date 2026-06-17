/// A button shown on an inventory-action card (e.g. "Add to Inventory", "Skip").
class InventoryActionButton {
  const InventoryActionButton({
    required this.id,
    required this.label,
    required this.style,
    this.prefill,
  });

  final String id;
  final String label;

  /// "primary" | "secondary"
  final String style;

  /// Pre-fill values the form should populate (e.g. product_name, unit).
  final Map<String, dynamic>? prefill;
}

/// A product not found in inventory that requires user action (Bug 3).
class InventoryActionProduct {
  const InventoryActionProduct({
    required this.productName,
    this.productNameRaw = '',
    this.action = 'PRODUCT_NOT_FOUND',
    this.message = '',
    this.buttons = const [],
  });

  /// Normalised product name (lowercase, no filler words).
  final String productName;

  /// Raw product name as spoken/typed by the user.
  final String productNameRaw;

  /// Action type identifier, e.g. "PRODUCT_NOT_FOUND".
  final String action;

  /// Human-readable message shown in the card header.
  final String message;

  /// Buttons available for this product (Add to Inventory, Skip & Continue, …).
  final List<InventoryActionButton> buttons;

  /// Convenience getter — returns the "add_to_inventory" button, if present.
  InventoryActionButton? get addButton =>
      buttons.where((b) => b.id == 'add_to_inventory').firstOrNull;

  /// Convenience getter — returns the "skip_product" button, if present.
  InventoryActionButton? get skipButton =>
      buttons.where((b) => b.id == 'skip_product').firstOrNull;
}

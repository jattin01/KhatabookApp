import 'package:hisabwalla/app/themes/app_colors.dart';
import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:hisabwalla/core/utils/extensions/string_extension.dart';
import 'package:hisabwalla/domain/entities/chat_transaction_entity.dart';
import 'package:hisabwalla/domain/entities/inventory_entity.dart';
import 'package:hisabwalla/presentation/blocs/home/business_assistant_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Summary card shown before a sale transaction is confirmed.
/// Supports inline editing of quantities, rates, amounts, and customer name.
class TransactionDraftCard extends StatefulWidget {
  const TransactionDraftCard({
    super.key,
    required this.draft,
    required this.pendingTransaction,
    this.inventoryItems = const <InventoryItemEntity>[],
    this.onEditingChanged,
  });

  final TransactionDraftEntity draft;
  final Map<String, dynamic> pendingTransaction;
  final List<InventoryItemEntity> inventoryItems;
  final ValueChanged<bool>? onEditingChanged;

  @override
  State<TransactionDraftCard> createState() => _TransactionDraftCardState();
}

class _TransactionDraftCardState extends State<TransactionDraftCard> {
  late Map<String, dynamic> _tx;
  late TransactionDraftEntity _draft;
  bool _isEditing = false;

  /// Set on the first Confirm tap: the button is disabled so one sale is
  /// never sent (and recorded) more than once.
  bool _submitted = false;

  void _setEditing(bool value) {
    setState(() => _isEditing = value);
    widget.onEditingChanged?.call(value);
  }

  late TextEditingController _customerNameCtrl;
  late List<TextEditingController> _nameControllers;
  late List<TextEditingController> _qtyControllers;
  late List<TextEditingController> _rateControllers;
  late List<String?> _itemUnits;
  late TextEditingController _amountPaidCtrl;

  @override
  void initState() {
    super.initState();
    _tx = Map<String, dynamic>.from(widget.pendingTransaction);
    _draft = widget.draft;
    _initControllers();
    _amountPaidCtrl.addListener(() => setState(() {}));
  }

  void _initControllers() {
    _customerNameCtrl = TextEditingController(text: _draft.customerName ?? '');
    _nameControllers =
        _draft.items.map((i) => TextEditingController(text: i.name)).toList();
    _qtyControllers = _draft.items
        .map((i) => TextEditingController(text: i.quantity?.toQty ?? ''))
        .toList();
    _rateControllers = _draft.items
        .map((i) =>
            TextEditingController(text: i.ratePerUnit?.toStringAsFixed(0) ?? ''))
        .toList();
    _itemUnits = _draft.items.map((i) => i.unit).toList();
    _amountPaidCtrl =
        TextEditingController(text: _draft.amountPaid.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _customerNameCtrl.dispose();
    for (final c in _nameControllers) c.dispose();
    for (final c in _qtyControllers) c.dispose();
    for (final c in _rateControllers) c.dispose();
    _amountPaidCtrl.dispose();
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _nameControllers.add(TextEditingController());
      _qtyControllers.add(TextEditingController());
      _rateControllers.add(TextEditingController());
      _itemUnits.add(null);
      _draft = TransactionDraftEntity(
        type: _draft.type,
        customerName: _draft.customerName,
        items: [
          ..._draft.items,
          const TransactionDraftItemEntity(name: '', subtotal: 0.0),
        ],
        totalAmount: _draft.totalAmount,
        amountPaid: _draft.amountPaid,
        pendingAmount: _draft.pendingAmount,
        isCredit: _draft.isCredit,
        note: _draft.note,
      );
    });
    widget.onEditingChanged?.call(true);
  }

  void _deleteItem(int index) {
    setState(() {
      _nameControllers[index].dispose();
      _qtyControllers[index].dispose();
      _rateControllers[index].dispose();
      _nameControllers.removeAt(index);
      _qtyControllers.removeAt(index);
      _rateControllers.removeAt(index);
      _itemUnits.removeAt(index);
      final newItems = [..._draft.items]..removeAt(index);
      _draft = TransactionDraftEntity(
        type: _draft.type,
        customerName: _draft.customerName,
        items: newItems,
        totalAmount: _draft.totalAmount,
        amountPaid: _draft.amountPaid,
        pendingAmount: _draft.pendingAmount,
        isCredit: _draft.isCredit,
        note: _draft.note,
      );
    });
  }

  void _applyEdits() {
    final String customerName = _customerNameCtrl.text.trim().isNotEmpty
        ? _customerNameCtrl.text.trim()
        : _draft.customerName ?? '';

    final List<Map<String, dynamic>> updatedItems = [];
    for (int i = 0; i < _draft.items.length; i++) {
      final item = _draft.items[i];
      final String name = _nameControllers[i].text.trim().isNotEmpty
          ? _nameControllers[i].text.trim()
          : item.name;
      final double qty =
          double.tryParse(_qtyControllers[i].text) ?? (item.quantity ?? 0);
      final double rate =
          double.tryParse(_rateControllers[i].text) ?? (item.ratePerUnit ?? 0);
      final double subtotal = _draftLineTotal(
          item, _qtyControllers[i].text, _rateControllers[i].text);
      final String priceSource =
          name.toLowerCase() != item.name.toLowerCase()
              ? 'user'
              : item.priceSource ?? 'user';
      updatedItems.add({
        'name': name,
        'quantity': qty,
        'unit': _itemUnits[i] ?? item.unit,
        'rate_per_unit': rate,
        'price_source': priceSource,
        'subtotal': subtotal,
      });
    }

    final double total =
        updatedItems.fold(0.0, (s, i) => s + (i['subtotal'] as double));
    final double paid =
        double.tryParse(_amountPaidCtrl.text) ?? _draft.amountPaid;
    final double pending = (total - paid).clamp(0.0, double.infinity);

    final updatedDraft = TransactionDraftEntity(
      type: _draft.type,
      customerName: customerName,
      items: updatedItems
          .map((i) => TransactionDraftItemEntity(
                name: i['name'] as String,
                quantity: (i['quantity'] as num).toDouble(),
                unit: i['unit'] as String?,
                ratePerUnit: (i['rate_per_unit'] as num).toDouble(),
                subtotal: (i['subtotal'] as num).toDouble(),
                priceSource: (i['price_source'] as String?) ?? 'user',
              ))
          .toList(),
      totalAmount: total,
      amountPaid: paid,
      pendingAmount: pending,
      isCredit: pending > 0,
      note: _draft.note,
    );

    _tx = {
      ..._tx,
      'customer_name': customerName,
      'items': updatedItems,
      'total_amount': total,
      'amount_paid': paid,
      'pending_amount': pending,
      'is_credit': pending > 0,
      'calculated_total': total,
    };

    setState(() => _draft = updatedDraft);
    _setEditing(false);
  }

  void _confirm() {
    if (_submitted) return;
    setState(() => _submitted = true);
    context.read<BusinessAssistantBloc>().add(
          BusinessAssistantDraftConfirmed(pendingTransaction: _tx),
        );
  }

  void _cancel() {
    context
        .read<BusinessAssistantBloc>()
        .add(const BusinessAssistantDraftCancelled());
  }

  double _liveTotal() {
    double total = 0;
    for (int i = 0; i < _nameControllers.length; i++) {
      total += i < _draft.items.length
          ? _draftLineTotal(_draft.items[i], _qtyControllers[i].text,
              _rateControllers[i].text)
          : (double.tryParse(_qtyControllers[i].text) ?? 0) *
              (double.tryParse(_rateControllers[i].text) ?? 0);
    }
    return total;
  }

  List<Widget> _buildLiveSummaryRows() {
    final double total = _liveTotal();
    final double paid = double.tryParse(_amountPaidCtrl.text) ?? 0;
    final double pending = (total - paid).clamp(0.0, double.infinity);
    return <Widget>[
      _SummaryRow(label: 'Total Amount', value: total),
      const SizedBox(height: AppDimensions.spaceXS),
      _SummaryRow(
        label: 'Amount Paid',
        value: paid,
        valueColor: AppColors.success,
      ),
      if (pending > 0) ...<Widget>[
        const SizedBox(height: AppDimensions.spaceXS),
        _SummaryRow(
          label: 'Pending (Baaki)',
          value: pending,
          valueColor: AppColors.warning,
          bold: true,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
          decoration: BoxDecoration(
            color: context.palette.surface,
            border: Border.all(color: AppColors.primary, width: 1.5),
            borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
            boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          _isEditing ? _buildEditBody() : _buildViewBody(),
          _buildActions(),
        ],
      ),
    );
  }

  // ── Header (same for both modes) ─────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceLG,
        vertical: AppDimensions.spaceMD,
      ),
      decoration: BoxDecoration(
        color: context.palette.primarySoft,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusLG - 1),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_outlined,
              color: context.palette.onPrimarySoft, size: 18),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              'Transaction Summary',
              style: context.textStyles.title
                  .copyWith(color: context.palette.onPrimarySoft),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
            ),
            child: Text(
              _draft.type.toUpperCase(),
              style: context.textStyles.label.copyWith(
                color: AppColors.textOnPrimary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── VIEW mode body ────────────────────────────────────────────────────────────

  Widget _buildViewBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceLG,
        AppDimensions.spaceLG,
        AppDimensions.spaceLG,
        AppDimensions.spaceSM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer row
          if (_draft.customerName != null) ...[
            _ViewSection(
              label: 'Customer',
              child: Text(
                _draft.customerName!,
                style: context.textStyles.title.copyWith(fontSize: 16),
              ),
            ),
            const Divider(height: AppDimensions.spaceLG, thickness: 0.8),
          ],

          // Item rows with dividers between them
          for (int i = 0; i < _draft.items.length; i++) ...[
            _ViewItemRow(item: _draft.items[i]),
            if (i < _draft.items.length - 1)
              const Divider(height: AppDimensions.spaceLG, thickness: 0.8),
          ],

          const Divider(height: AppDimensions.spaceLG, thickness: 0.8),

          // Totals
          _SummaryRow(label: 'Total', value: _draft.totalAmount),
          const SizedBox(height: AppDimensions.spaceXS),
          _SummaryRow(
            label: 'Amount Paid',
            value: _draft.amountPaid,
            valueColor: AppColors.success,
          ),
          if (_draft.pendingAmount > 0) ...[
            const SizedBox(height: AppDimensions.spaceXS),
            _SummaryRow(
              label: 'Pending (Baaki)',
              value: _draft.pendingAmount,
              valueColor: AppColors.warning,
              bold: true,
            ),
          ],
          const SizedBox(height: AppDimensions.spaceSM),
        ],
      ),
    );
  }

  // ── EDIT mode body ────────────────────────────────────────────────────────────

  Widget _buildEditBody() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer field
          _BulletLabel(label: 'Customer'),
          const SizedBox(height: AppDimensions.spaceSM),
          TextField(
            controller: _customerNameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Customer name',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
                vertical: AppDimensions.spaceMD,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spaceLG),

          // Products section
          _BulletLabel(label: 'Products'),
          const SizedBox(height: AppDimensions.spaceSM),

          // Product cards
          for (int i = 0; i < _draft.items.length; i++)
            _ProductEditCard(
              index: i,
              item: _draft.items[i],
              nameController: _nameControllers[i],
              qtyController: _qtyControllers[i],
              rateController: _rateControllers[i],
              unit: _itemUnits[i],
              inventoryItems: widget.inventoryItems,
              onProductSelected: (invItem) {
                setState(() {
                  final price = invItem.lastSalePrice ?? invItem.lastPurchasePrice;
                  if (price != null) {
                    _rateControllers[i].text = price.toStringAsFixed(0);
                  }
                  _itemUnits[i] = invItem.unit;
                });
              },
              onQtyRateChanged: () => setState(() {}),
              onDelete: _draft.items.length > 1 ? () => _deleteItem(i) : null,
            ),

          // Add product button
          _DashedBorderButton(onTap: _addItem),

          const SizedBox(height: AppDimensions.spaceLG),

          // Amount paid
          _BulletLabel(label: 'Amount Paid (₹)'),
          const SizedBox(height: AppDimensions.spaceSM),
          TextField(
            controller: _amountPaidCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: 'Amount paid',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
                vertical: AppDimensions.spaceMD,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
              ),
            ),
          ),

          const Divider(height: AppDimensions.spaceXL, thickness: 0.8),

          // Live summary
          ..._buildLiveSummaryRows(),
        ],
      ),
    );
  }

  // ── Action buttons ────────────────────────────────────────────────────────────

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceLG,
        0,
        AppDimensions.spaceLG,
        AppDimensions.spaceLG,
      ),
      child: _isEditing
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _setEditing(false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceMD),
                Expanded(
                  child: FilledButton(
                    onPressed: _applyEdits,
                    child: const Text('Apply Changes'),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _setEditing(true),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                    OutlinedButton(
                      onPressed: _addItem,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spaceMD),
                      ),
                      child: const Icon(Icons.add, size: 20),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                    OutlinedButton(
                      onPressed: _cancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.spaceMD,
                        ),
                      ),
                      child: const Icon(Icons.delete_outline, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spaceSM),
                FilledButton.icon(
                  onPressed: _submitted ? null : _confirm,
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(_submitted ? 'Confirm ho raha hai…' : 'Confirm Transaction'),
                  style: FilledButton.styleFrom(
                    minimumSize:
                        const Size.fromHeight(AppDimensions.buttonHeight),
                  ),
                ),
              ],
            ),
    );
  }
}

// ── View mode item row ────────────────────────────────────────────────────────

class _ViewItemRow extends StatelessWidget {
  const _ViewItemRow({required this.item});
  final TransactionDraftItemEntity item;

  @override
  Widget build(BuildContext context) {
    // 1.25 kg must not show as "1.3" (it was cut to one decimal).
    final String qty = item.quantity?.toQty ?? '?';
    final String unit = item.unit != null ? ' ${item.unit}' : '';
    final String rate = item.ratePerUnit != null
        ? '₹${item.ratePerUnit!.toStringAsFixed(0)}'
        : '?';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name + badge
              Row(
                children: [
                  Flexible(
                    child: Text(
                      item.name,
                      style: context.textStyles.title.copyWith(fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceXS),
                  _ItemBadge(fromInventory: item.priceFromInventory),
                ],
              ),
              const SizedBox(height: 2),
              // Qty × Rate
              Text(
                item.ratePerUnit != null
                    ? '$qty$unit × $rate'
                    : '$qty$unit',
                style: context.textStyles.label.copyWith(
                  color: context.palette.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppDimensions.spaceMD),
        Text(
          '₹${item.subtotal.toStringAsFixed(0)}',
          style: context.textStyles.title.copyWith(fontSize: 15),
        ),
      ],
    );
  }
}

class _ItemBadge extends StatelessWidget {
  const _ItemBadge({required this.fromInventory});
  final bool fromInventory;

  @override
  Widget build(BuildContext context) {
    final Color bg = fromInventory
        ? context.palette.primarySoft
        : context.palette.warningSoft;
    final Color fg = fromInventory
        ? context.palette.onPrimarySoft
        : context.palette.onWarningSoft;
    final String label = fromInventory ? 'Repeat' : 'New';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: context.textStyles.label.copyWith(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Edit mode product card ────────────────────────────────────────────────────

class _ProductEditCard extends StatelessWidget {
  const _ProductEditCard({
    required this.index,
    required this.item,
    required this.nameController,
    required this.qtyController,
    required this.rateController,
    required this.unit,
    required this.inventoryItems,
    required this.onProductSelected,
    required this.onQtyRateChanged,
    this.onDelete,
  });

  final int index;
  final TransactionDraftItemEntity item;
  final TextEditingController nameController;
  final TextEditingController qtyController;
  final TextEditingController rateController;
  final String? unit;
  final List<InventoryItemEntity> inventoryItems;
  final void Function(InventoryItemEntity item) onProductSelected;
  final VoidCallback onQtyRateChanged;
  final VoidCallback? onDelete;

  double get _itemTotal =>
      _draftLineTotal(item, qtyController.text, rateController.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spaceMD),
      decoration: BoxDecoration(
        color: context.palette.surface,
        border: Border.all(color: context.palette.border),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header: "Product N" + delete
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceSM,
            ),
            child: Row(
              children: [
                Text(
                  'Product ${index + 1}',
                  style: context.textStyles.label.copyWith(
                    color: context.palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (onDelete != null)
                  GestureDetector(
                    onTap: onDelete,
                    child: const Icon(Icons.delete_outline,
                        color: AppColors.error, size: 20),
                  ),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 0.5),

          Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product name autocomplete
                _ProductNameField(
                  controller: nameController,
                  inventoryItems: inventoryItems,
                  onProductSelected: onProductSelected,
                ),
                const SizedBox(height: AppDimensions.spaceMD),

                // Qty + Rate side by side
                Row(
                  children: [
                    Expanded(
                      child: _EditField(
                        label: 'Qty${unit != null ? " ($unit)" : ""}',
                        controller: qtyController,
                        onChanged: (_) => onQtyRateChanged(),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceMD),
                    Expanded(
                      child: _EditField(
                        label: 'Rate (₹)',
                        controller: rateController,
                        onChanged: (_) => onQtyRateChanged(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spaceMD),

                // Item total
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Item Total',
                      style: context.textStyles.label
                          .copyWith(color: context.palette.textSecondary),
                    ),
                    Text(
                      '₹${_itemTotal.toStringAsFixed(0)}',
                      style: context.textStyles.title,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared small widgets ──────────────────────────────────────────────────────

class _BulletLabel extends StatelessWidget {
  const _BulletLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.circle, size: 8, color: AppColors.primary),
        const SizedBox(width: AppDimensions.spaceXS),
        Text(
          label,
          style: context.textStyles.label.copyWith(
            color: context.palette.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ViewSection extends StatelessWidget {
  const _ViewSection({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textStyles.label.copyWith(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 2),
        child,
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });
  final String label;
  final double value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = bold ? context.textStyles.title : context.textStyles.body;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: base.copyWith(color: context.palette.textSecondary, fontSize: 14)),
        Text(
          '₹${value.toStringAsFixed(0)}',
          style: base.copyWith(
            color: valueColor ?? context.palette.textPrimary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.label,
    required this.controller,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceMD,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        ),
      ),
    );
  }
}

// ── Product name autocomplete ─────────────────────────────────────────────────

class _ProductNameField extends StatelessWidget {
  const _ProductNameField({
    required this.controller,
    required this.inventoryItems,
    this.onProductSelected,
  });

  final TextEditingController controller;
  final List<InventoryItemEntity> inventoryItems;
  final void Function(InventoryItemEntity item)? onProductSelected;

  bool _matches(InventoryItemEntity item, String q) {
    if (item.productName.toLowerCase().contains(q)) return true;
    if (item.category != null && item.category!.toLowerCase().contains(q)) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<InventoryItemEntity>(
      initialValue: TextEditingValue(text: controller.text),
      optionsBuilder: (TextEditingValue value) {
        if (value.text.isEmpty) return const Iterable<InventoryItemEntity>.empty();
        final String q = value.text.toLowerCase();
        return inventoryItems.where((item) => _matches(item, q));
      },
      displayStringForOption: (item) => item.productName,
      onSelected: (InventoryItemEntity item) {
        controller.text = item.productName;
        onProductSelected?.call(item);
      },
      fieldViewBuilder: (context, fieldController, focusNode, onSubmitted) {
        fieldController.text = controller.text;
        fieldController.addListener(() => controller.text = fieldController.text);
        return TextField(
          controller: fieldController,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: 'Product Name',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceMD,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
            ),
            suffixIcon: inventoryItems.isEmpty
                ? null
                : const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSM),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, maxWidth: 300),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final InventoryItemEntity item = options.elementAt(index);
                  return InkWell(
                    onTap: () => onSelected(item),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spaceMD,
                        vertical: AppDimensions.spaceSM,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(item.productName, style: context.textStyles.body),
                          if (item.category != null)
                            Text(
                              item.category!,
                              style: context.textStyles.label
                                  .copyWith(color: context.palette.textMuted),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Dashed border "Add Product" button ────────────────────────────────────────

class _DashedBorderButton extends StatelessWidget {
  const _DashedBorderButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: AppColors.primary,
          borderRadius: AppDimensions.radiusMD,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.spaceMD),
          decoration: BoxDecoration(
            color: context.palette.primarySoft,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, color: context.palette.onPrimarySoft, size: 18),
              const SizedBox(width: AppDimensions.spaceXS),
              Text(
                'Add Product',
                style: context.textStyles.label.copyWith(
                  color: context.palette.onPrimarySoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.borderRadius});
  final Color color;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double dashWidth = 6.0;
    const double dashSpace = 4.0;
    final RRect rRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );
    final Path path = Path()..addRRect(rRect);
    final pathMetric = path.computeMetrics().first;
    double distance = 0;
    while (distance < pathMetric.length) {
      final double end =
          (distance + dashWidth).clamp(0.0, pathMetric.length);
      canvas.drawPath(pathMetric.extractPath(distance, end), paint);
      distance += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.borderRadius != borderRadius;
}

/// Line total in the draft card. A line the shopkeeper said in rupees
/// ("750 ke bullet rice" = 9.74 kg × ₹77) keeps its exact amount while the
/// quantity and rate fields are left as shown; once either is edited the
/// total is quantity × rate.
double _draftLineTotal(
  TransactionDraftItemEntity item,
  String qtyText,
  String rateText,
) {
  final double qty = double.tryParse(qtyText) ?? 0;
  final double rate = double.tryParse(rateText) ?? 0;
  final double shownQty = double.tryParse(item.quantity?.toQty ?? '') ?? -1;
  final double shownRate =
      double.tryParse(item.ratePerUnit?.toStringAsFixed(0) ?? '') ?? -1;
  final bool unchanged = (qty - shownQty).abs() < 0.0005 &&
      (rate - shownRate).abs() < 0.005;
  if (unchanged && item.subtotal > 0) return item.subtotal;
  return qty * rate;
}

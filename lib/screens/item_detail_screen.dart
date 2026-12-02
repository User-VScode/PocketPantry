import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/open_food_facts_service.dart';
import '../utils/pantry_rules.dart';
import 'item_form_screen.dart';

enum ItemDetailAction { updated, deleted }

class ItemDetailResult {
  const ItemDetailResult.updated(this.item) : action = ItemDetailAction.updated;
  const ItemDetailResult.deleted()
      : action = ItemDetailAction.deleted,
        item = null;

  final ItemDetailAction action;
  final PantryItem? item;
}

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({
    super.key,
    required this.item,
    required this.barcodeService,
    this.onOpenSettings,
  });

  final PantryItem item;
  final BarcodeLookupService barcodeService;
  final VoidCallback? onOpenSettings;

  Color _statusColor(PantryStatus status) {
    switch (status) {
      case PantryStatus.expired:
        return Colors.red.shade700;
      case PantryStatus.soon:
        return Colors.orange.shade800;
      case PantryStatus.ok:
        return Colors.green.shade700;
    }
  }

  String _statusLabel(PantryStatus status) {
    switch (status) {
      case PantryStatus.expired:
        return 'Expired';
      case PantryStatus.soon:
        return 'Soon';
      case PantryStatus.ok:
        return 'OK';
    }
  }

  Future<void> _edit(BuildContext context) async {
    final updated = await Navigator.of(context).push<PantryItem>(
      MaterialPageRoute<PantryItem>(
        builder: (_) => ItemFormScreen(
          item: item,
          barcodeService: barcodeService,
          onOpenSettings: onOpenSettings,
        ),
      ),
    );
    if (updated != null && context.mounted) {
      Navigator.of(context).pop(ItemDetailResult.updated(updated));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${item.name}?'),
        content: const Text('This item will be removed from your pantry.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(const ItemDetailResult.deleted());
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = daysLeft(item.expiryDate, DateTime.now());
    final status = statusForDaysLeft(remaining);
    final color = _statusColor(status);
    final expiryText = MaterialLocalizations.of(context).formatMediumDate(item.expiryDate);

    return Scaffold(
      appBar: AppBar(title: const Text('Item details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.shopping_basket_outlined, size: 36),
                const SizedBox(height: 12),
                Text(item.name, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    '${_statusLabel(status)} · ${daysDescription(remaining)}',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _DetailRow(label: 'Expiry date', value: expiryText),
          _DetailRow(label: 'Price', value: formatPrice(item.price)),
          if (item.barcode != null && item.barcode!.isNotEmpty)
            _DetailRow(label: 'Barcode', value: item.barcode!),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
            style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
          const SizedBox(width: 16),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

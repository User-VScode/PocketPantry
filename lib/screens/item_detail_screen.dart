import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/open_food_facts_service.dart';
import '../theme/pocketpantry_colors.dart';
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
        return PocketPantryColors.red;
      case PantryStatus.soon:
        return PocketPantryColors.orange;
      case PantryStatus.ok:
        return PocketPantryColors.green;
    }
  }

  String _statusLabel(PantryStatus status) {
    switch (status) {
      case PantryStatus.expired:
        return 'EXPIRED';
      case PantryStatus.soon:
        return 'SOON';
      case PantryStatus.ok:
        return 'OK';
    }
  }

  String _formattedExpiryDate(DateTime date) {
    const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}, ${date.year}';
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
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: PocketPantryColors.red,
                  borderRadius: BorderRadius.circular(19),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white,
                  size: 35,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Delete ${item.name}?',
                key: const Key('delete_dialog_title'),
                style: const TextStyle(
                  color: PocketPantryColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "This removes the item from your pantry and cancels its reminders. This can't be undone.",
                style: TextStyle(
                  color: Color(0xFF686864),
                  fontSize: 16,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 62,
                      child: OutlinedButton(
                        key: const Key('cancel_delete_button'),
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: PocketPantryColors.ink,
                          backgroundColor: PocketPantryColors.input,
                          side: const BorderSide(color: PocketPantryColors.ink, width: 1.8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: SizedBox(
                      height: 62,
                      child: FilledButton(
                        key: const Key('confirm_delete_button'),
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: PocketPantryColors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Delete',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(const ItemDetailResult.deleted());
    }
  }

  Widget _headerButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 54,
            height: 54,
            child: Icon(icon, color: PocketPantryColors.ink, size: 27),
          ),
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    Key? key,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        key: key,
        children: <Widget>[
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: PocketPantryColors.input,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, color: PocketPantryColors.ink, size: 25),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(
                    color: PocketPantryColors.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: PocketPantryColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remaining = daysLeft(item.expiryDate, DateTime.now());
    final status = statusForDaysLeft(remaining);
    final color = _statusColor(status);
    final bigNumber = remaining < 0 ? remaining.abs() : remaining;
    final bigLabel = remaining < 0 ? 'days ago' : 'days left';
    final secondaryDays = daysDescription(remaining);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final heroHeight = constraints.maxHeight * 0.37;
            return Stack(
              children: <Widget>[
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroHeight + 38,
                  child: ColoredBox(color: color),
                ),
                Positioned(
                  top: 0,
                  left: 20,
                  right: 20,
                  height: heroHeight + 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          _headerButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Back to pantry',
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white, width: 2),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Text(
                              _statusLabel(status),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Tooltip(
                            message: 'Settings',
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.10),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: onOpenSettings,
                                child: const SizedBox(
                                  width: 54,
                                  height: 54,
                                  child: Icon(
                                    Icons.settings_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '$bigNumber',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 112,
                          height: 0.95,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -4,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        bigLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Text(
                        secondaryDays,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: heroHeight - 24,
                  left: 20,
                  right: 20,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 27, 24, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(27),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 14,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            item.name,
                            key: const Key('detail_item_name'),
                            style: const TextStyle(
                              color: PocketPantryColors.ink,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _infoRow(
                            icon: Icons.calendar_month_rounded,
                            label: 'Expiry date',
                            value: _formattedExpiryDate(item.expiryDate),
                          ),
                          _infoRow(
                            icon: Icons.sell_rounded,
                            label: 'Price',
                            value: '\$${item.price.toStringAsFixed(2)} USD',
                          ),
                          if (item.barcode != null && item.barcode!.isNotEmpty)
                            _infoRow(
                              icon: Icons.view_week_rounded,
                              label: 'Barcode',
                              value: item.barcode!,
                            ),
                          const SizedBox(height: 6),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: SizedBox(
                                  height: 64,
                                  child: OutlinedButton.icon(
                                    key: const Key('edit_item_button'),
                                    onPressed: () => _edit(context),
                                    icon: const Icon(Icons.edit_rounded, size: 21),
                                    label: const Text(
                                      'Edit',
                                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: PocketPantryColors.ink,
                                      side: const BorderSide(color: PocketPantryColors.ink, width: 2),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: SizedBox(
                                  height: 64,
                                  child: FilledButton.icon(
                                    key: const Key('delete_item_button'),
                                    onPressed: () => _delete(context),
                                    icon: const Icon(Icons.delete_outline_rounded, size: 22),
                                    label: const Text(
                                      'Delete',
                                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: PocketPantryColors.red,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

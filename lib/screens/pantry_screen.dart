import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/open_food_facts_service.dart';
import '../services/pantry_repository.dart';
import '../utils/pantry_rules.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({
    super.key,
    required this.repository,
    required this.barcodeService,
  });

  final PantryRepository repository;
  final BarcodeLookupService barcodeService;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  List<PantryItem> _items = <PantryItem>[];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final loaded = await widget.repository.loadItems();
      if (!mounted) return;
      setState(() {
        _items = sortPantryItems(loaded);
        _loading = false;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Could not load your pantry. Please try again.';
      });
    }
  }

  Future<void> _persist(List<PantryItem> updated) async {
    final sorted = sortPantryItems(updated);
    setState(() => _items = sorted);
    try {
      await widget.repository.saveItems(sorted);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save changes. Please try again.')),
      );
      await _loadItems();
    }
  }

  Future<void> _addItem() async {
    final created = await Navigator.of(context).push<PantryItem>(
      MaterialPageRoute<PantryItem>(
        builder: (_) => ItemFormScreen(barcodeService: widget.barcodeService),
      ),
    );
    if (created != null && mounted) {
      await _persist(<PantryItem>[..._items, created]);
    }
  }

  Future<void> _openDetails(PantryItem item) async {
    final result = await Navigator.of(context).push<ItemDetailResult>(
      MaterialPageRoute<ItemDetailResult>(
        builder: (_) => ItemDetailScreen(
          item: item,
          barcodeService: widget.barcodeService,
        ),
      ),
    );
    if (result == null || !mounted) return;

    switch (result.action) {
      case ItemDetailAction.updated:
        final updatedItem = result.item;
        if (updatedItem != null) {
          await _persist(_items
              .map((existing) => existing.id == updatedItem.id ? updatedItem : existing)
              .toList());
        }
        break;
      case ItemDetailAction.deleted:
        await _persist(_items.where((existing) => existing.id != item.id).toList());
        break;
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text('PocketPantry (${_items.length})'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh pantry',
            onPressed: _loading ? null : _loadItems,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _ErrorState(message: _loadError!, onRetry: _loadItems)
              : _items.isEmpty
                  ? const _EmptyPantryState()
                  : RefreshIndicator(
                      onRefresh: _loadItems,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final remaining = daysLeft(item.expiryDate, today);
                          final status = statusForDaysLeft(remaining);
                          final color = _statusColor(status);

                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              title: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: <Widget>[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _statusLabel(status),
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    Text(daysDescription(remaining)),
                                  ],
                                ),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  Text(
                                    formatPrice(item.price),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  const Icon(Icons.chevron_right, size: 18),
                                ],
                              ),
                              onTap: () => _openDetails(item),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _EmptyPantryState extends StatelessWidget {
  const _EmptyPantryState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.kitchen_outlined, size: 68, color: Colors.green.shade700),
            const SizedBox(height: 16),
            Text(
              'Your pantry is empty.',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Add the food you have at home to keep an eye on expiry dates.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

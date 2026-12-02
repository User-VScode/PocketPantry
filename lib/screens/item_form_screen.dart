import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/open_food_facts_service.dart';
import '../utils/pantry_rules.dart';

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({
    super.key,
    required this.barcodeService,
    this.item,
  });

  final BarcodeLookupService barcodeService;
  final PantryItem? item;

  bool get isEditing => item != null;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _barcodeController;
  late DateTime _expiryDate;
  bool _lookingUp = false;
  String? _barcodeMessage;
  bool _barcodeNotFound = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.item;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _priceController = TextEditingController(
      text: existing == null ? '' : existing.price.toStringAsFixed(2),
    );
    _barcodeController = TextEditingController(text: existing?.barcode ?? '');
    _expiryDate = calendarDate(existing?.expiryDate ?? DateTime.now());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _chooseExpiryDate() async {
    final today = calendarDate(DateTime.now());
    final firstAllowedDate = widget.isEditing ? DateTime(2000, 1, 1) : today;
    final selected = await showDatePicker(
      context: context,
      initialDate: _expiryDate.isBefore(firstAllowedDate) ? today : _expiryDate,
      firstDate: firstAllowedDate,
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Choose expiry date',
    );
    if (selected != null && mounted) {
      setState(() => _expiryDate = calendarDate(selected));
    }
  }

  Future<void> _lookupBarcode() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty || _lookingUp) return;

    setState(() {
      _lookingUp = true;
      _barcodeMessage = null;
      _barcodeNotFound = false;
    });

    try {
      final productName = await widget.barcodeService.lookupProductName(barcode);
      if (!mounted) return;
      setState(() {
        _nameController.text = productName;
        _barcodeMessage = 'Product found. Name filled in.';
      });
    } on ProductNotFoundException {
      if (!mounted) return;
      setState(() {
        _barcodeMessage = 'Product not found';
        _barcodeNotFound = true;
      });
    } on BarcodeLookupNetworkException {
      if (!mounted) return;
      setState(() {
        _barcodeMessage = 'No connection, try again';
        _barcodeNotFound = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _barcodeMessage = 'No connection, try again';
        _barcodeNotFound = true;
      });
    } finally {
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter a food name.';
    if (name.length > 40) return 'Name must be 40 characters or fewer.';
    return null;
  }

  String? _validatePrice(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return 'Enter a price.';
    final price = double.tryParse(raw);
    if (price == null || !price.isFinite) return 'Enter a valid number.';
    if (price < 0) return 'Price must be 0 or greater.';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final today = calendarDate(DateTime.now());
    if (!widget.isEditing && _expiryDate.isBefore(today)) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expiry date cannot be in the past.')),
      );
      return;
    }

    final item = PantryItem(
      id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      expiryDate: _expiryDate,
      price: double.parse(_priceController.text.trim()),
      barcode: _barcodeController.text.trim().isEmpty
          ? null
          : _barcodeController.text.trim(),
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final dateText = MaterialLocalizations.of(context).formatMediumDate(_expiryDate);

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit item' : 'Add item')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Food name *',
                hintText: 'e.g. Milk',
                border: OutlineInputBorder(),
              ),
              validator: _validateName,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _barcodeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Barcode (optional)',
                hintText: 'Enter product barcode',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) {
                setState(() {
                  _barcodeMessage = null;
                  _barcodeNotFound = false;
                });
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _lookingUp || _barcodeController.text.trim().isEmpty
                    ? null
                    : _lookupBarcode,
                icon: _lookingUp
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.qr_code_scanner),
                label: Text(_lookingUp ? 'Looking up…' : 'Look up'),
              ),
            ),
            if (_barcodeMessage != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                _barcodeMessage!,
                style: TextStyle(
                  color: _barcodeNotFound ? Theme.of(context).colorScheme.error : Colors.green.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 20),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Expiry date *',
                border: OutlineInputBorder(),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(dateText)),
                  TextButton.icon(
                    onPressed: _chooseExpiryDate,
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Choose'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Price *',
                hintText: '0.00',
                suffixText: 'USD',
                border: OutlineInputBorder(),
              ),
              validator: _validatePrice,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(widget.isEditing ? 'Save changes' : 'Save item'),
            ),
            const SizedBox(height: 8),
            const Text(
              '* Required fields. Price must be a number greater than or equal to zero.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

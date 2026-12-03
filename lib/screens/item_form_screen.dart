import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/open_food_facts_service.dart';
import '../theme/pocketpantry_colors.dart';
import '../utils/pantry_rules.dart';
import 'barcode_scanner_screen.dart';

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({
    super.key,
    required this.barcodeService,
    this.item,
    this.onOpenSettings,
  });

  final BarcodeLookupService barcodeService;
  final PantryItem? item;
  final VoidCallback? onOpenSettings;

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
  bool _barcodeError = false;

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

  String _isoDate(DateTime date) {
    final normalized = calendarDate(date);
    final year = normalized.year.toString().padLeft(4, '0');
    final month = normalized.month.toString().padLeft(2, '0');
    final day = normalized.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  void _changeExpiryDays(int amount) {
    final next = calendarDate(_expiryDate.add(Duration(days: amount)));
    final today = calendarDate(DateTime.now());
    if (!widget.isEditing && next.isBefore(today)) return;
    setState(() => _expiryDate = next);
  }

  void _setExpiryFromNow(int days) {
    setState(() {
      _expiryDate = calendarDate(DateTime.now().add(Duration(days: days)));
    });
  }

  void _setExpiryFromMonths(int months) {
    final date = calendarDate(DateTime.now());
    final targetMonth = DateTime(date.year, date.month + months, 1);
    final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    setState(() {
      _expiryDate = DateTime(
        targetMonth.year,
        targetMonth.month,
        date.day > lastDay ? lastDay : date.day,
      );
    });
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

  Future<void> _scanWithCamera() async {
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const BarcodeScannerScreen(),
      ),
    );
    if (barcode == null || barcode.trim().isEmpty || !mounted) return;
    setState(() {
      _barcodeController.text = barcode.trim();
      _barcodeMessage = null;
      _barcodeError = false;
    });
    await _lookupBarcode();
  }

  Future<void> _lookupBarcode() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty || _lookingUp) return;

    setState(() {
      _lookingUp = true;
      _barcodeMessage = null;
      _barcodeError = false;
    });

    try {
      final productName = await widget.barcodeService.lookupProductName(barcode);
      if (!mounted) return;
      setState(() {
        _nameController.text = productName;
        _barcodeMessage = 'Found “$productName” — name filled in.';
        _barcodeError = false;
      });
    } on ProductNotFoundException {
      if (!mounted) return;
      setState(() {
        _barcodeMessage = 'Product not found';
        _barcodeError = true;
      });
    } on BarcodeLookupNetworkException {
      if (!mounted) return;
      setState(() {
        _barcodeMessage = 'No connection, try again';
        _barcodeError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _barcodeMessage = 'No connection, try again';
        _barcodeError = true;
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

  InputDecoration _fieldDecoration({
    required String hint,
    Widget? suffix,
    String? suffixText,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: PocketPantryColors.input,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 19),
      suffix: suffix,
      suffixText: suffixText,
      suffixStyle: const TextStyle(
        color: PocketPantryColors.muted,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFE4E4E2), width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFE4E4E2), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: PocketPantryColors.ink, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: PocketPantryColors.red, width: 1.3),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: PocketPantryColors.red, width: 1.5),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label,
        style: const TextStyle(
          color: PocketPantryColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _roundHeaderButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color background = const Color(0xFFF4F4F1),
    Color foreground = PocketPantryColors.ink,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 54,
            height: 54,
            child: Icon(icon, color: foreground, size: 27),
          ),
        ),
      ),
    );
  }

  Widget _barcodeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PocketPantryColors.input,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: PocketPantryColors.yellow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Center(
                  child: _BarcodeGlyph(key: Key('barcode_lookup_glyph')),
                ),
              ),
              const SizedBox(width: 15),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Barcode lookup',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Scan or enter a product barcode',
                      style: TextStyle(
                        color: PocketPantryColors.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 70,
            child: FilledButton.icon(
              key: const Key('scan_with_camera_button'),
              onPressed: _lookingUp ? null : _scanWithCamera,
              icon: const Icon(Icons.crop_free_rounded, size: 25),
              label: const Text(
                'Scan with camera',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: PocketPantryColors.ink,
                foregroundColor: Colors.white,
                disabledBackgroundColor: PocketPantryColors.ink.withValues(alpha: 0.45),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              ),
            ),
          ),
          const SizedBox(height: 23),
          const Text(
            'Or type the barcode',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: const Color(0xFFE3E3E0), width: 1.5),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('barcode_input'),
                    controller: _barcodeController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      setState(() {
                        _barcodeMessage = null;
                        _barcodeError = false;
                      });
                    },
                    decoration: const InputDecoration(
                      hintText: 'e.g. 3017620422003',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    ),
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    key: const Key('barcode_lookup_button'),
                    onPressed: _lookingUp || _barcodeController.text.trim().isEmpty
                        ? null
                        : _lookupBarcode,
                    style: FilledButton.styleFrom(
                      backgroundColor: PocketPantryColors.ink,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: PocketPantryColors.ink.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    child: _lookingUp
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Look up',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                  ),
                ),
              ],
            ),
          ),
          if (_barcodeMessage != null) ...<Widget>[
            const SizedBox(height: 15),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
              decoration: BoxDecoration(
                color: _barcodeError
                    ? const Color(0xFFFFE6E5)
                    : const Color(0xFFCCF8E8),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    _barcodeError ? Icons.error_outline_rounded : Icons.check_circle,
                    color: _barcodeError
                        ? PocketPantryColors.red
                        : const Color(0xFF07845F),
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _barcodeMessage!,
                      style: TextStyle(
                        color: _barcodeError
                            ? const Color(0xFF9D302D)
                            : PocketPantryColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _expiryDateField() {
    final today = calendarDate(DateTime.now());
    final canSubtract = widget.isEditing || _expiryDate.isAfter(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: _chooseExpiryDate,
          child: Container(
            height: 76,
            padding: const EdgeInsets.fromLTRB(20, 9, 9, 9),
            decoration: BoxDecoration(
              color: PocketPantryColors.input,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE4E4E2), width: 1.5),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _isoDate(_expiryDate),
                    style: const TextStyle(
                      color: PocketPantryColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _dateStepButton(
                  icon: Icons.remove_rounded,
                  enabled: canSubtract,
                  onTap: () => _changeExpiryDays(-1),
                ),
                const SizedBox(width: 8),
                _dateStepButton(
                  icon: Icons.add_rounded,
                  enabled: true,
                  onTap: () => _changeExpiryDays(1),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 11),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              _datePreset('Today', 0),
              _datePreset('+3 days', 3),
              _datePreset('+1 week', 7),
              _datePreset('+2 weeks', 14),
              _datePreset('+1 month', 0, onTap: () => _setExpiryFromMonths(1)),
            ],
          ),
        ),
      ],
    );
  }

  String _formattedExpiryDate(DateTime date) {
    const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Widget _expirySummaryField() {
    final remaining = daysLeft(_expiryDate, DateTime.now());
    final daysText = remaining < 0
        ? '${remaining.abs()} ${remaining.abs() == 1 ? 'day' : 'days'} ago'
        : remaining == 0
            ? 'Expires today'
            : '$remaining ${remaining == 1 ? 'day' : 'days'} left';

    return Container(
      key: const Key('expiry_summary_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: const Color(0xFFCCF8E8),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.calendar_month_rounded, color: Color(0xFF087A5D), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${_formattedExpiryDate(_expiryDate)} · $daysText',
              style: const TextStyle(
                color: Color(0xFF087A5D),
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateStepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? Colors.white : const Color(0xFFEAEAE7),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 52,
          height: 54,
          child: Icon(
            icon,
            size: 23,
            color: enabled ? PocketPantryColors.ink : PocketPantryColors.muted,
          ),
        ),
      ),
    );
  }

  Widget _datePreset(String label, int days, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: Material(
        color: const Color(0xFFE1E0DE),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap ?? () => _setExpiryFromNow(days),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
            child: Text(
              label,
              style: const TextStyle(
                color: PocketPantryColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
            children: <Widget>[
              Row(
                children: <Widget>[
                  _roundHeaderButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        widget.isEditing ? 'Edit food' : 'Add food',
                        style: const TextStyle(
                          color: PocketPantryColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  _roundHeaderButton(
                    icon: Icons.settings_rounded,
                    tooltip: 'Settings',
                    onPressed: widget.onOpenSettings ?? () {},
                    background: const Color(0xFFF4F4F1),
                    foreground: const Color(0xFF969692),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _barcodeCard(),
              const SizedBox(height: 34),
              _sectionLabel('Food name *'),
              TextFormField(
                key: const Key('food_name_input'),
                controller: _nameController,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                decoration: _fieldDecoration(hint: 'e.g. Greek yogurt'),
                validator: _validateName,
              ),
              const SizedBox(height: 24),
              _sectionLabel('Expiry date *'),
              _expiryDateField(),
              const SizedBox(height: 12),
              _expirySummaryField(),
              const SizedBox(height: 29),
              _sectionLabel('Price (USD) *'),
              TextFormField(
                key: const Key('food_price_input'),
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                decoration: _fieldDecoration(hint: '0.00', suffixText: 'USD'),
                validator: _validatePrice,
              ),
              const SizedBox(height: 29),
              SizedBox(
                height: 78,
                child: FilledButton.icon(
                  key: const Key('save_food_button'),
                  onPressed: _save,
                  icon: const Icon(Icons.check_circle, size: 22),
                  label: Text(
                    widget.isEditing ? 'Save changes' : 'Add to pantry',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: PocketPantryColors.ink,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '* Required fields. Price must be a number greater than or equal to zero.',
                textAlign: TextAlign.center,
                style: TextStyle(color: PocketPantryColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// A compact vertical-bar glyph used to distinguish product barcodes from QR codes.
class _BarcodeGlyph extends StatelessWidget {
  const _BarcodeGlyph({super.key});

  static const List<double> _barWidths = <double>[
    2, 1, 3, 1, 2, 1, 4, 1, 2, 2, 1, 3, 1,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 39,
      height: 34,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < _barWidths.length; i++)
            Container(
              width: _barWidths[i],
              margin: EdgeInsets.only(right: i == _barWidths.length - 1 ? 0 : 1.2),
              decoration: BoxDecoration(
                color: PocketPantryColors.ink,
                borderRadius: BorderRadius.circular(0.5),
              ),
            ),
        ],
      ),
    );
  }
}

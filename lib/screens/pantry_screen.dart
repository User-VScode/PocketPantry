import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/open_food_facts_service.dart';
import '../services/pantry_auth_repository.dart';
import '../services/pantry_repository.dart';
import '../services/reminder_preferences_repository.dart';
import '../theme/pocketpantry_colors.dart';
import '../utils/pantry_rules.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'pantry_settings_screen.dart';

enum _PantryFilter { all, expired, soon, ok }

class PantryScreen extends StatefulWidget {
  const PantryScreen({
    super.key,
    required this.repository,
    required this.barcodeService,
    this.authRepository,
    this.reminderPreferences,
    this.onLogout,
  });

  final PantryRepository repository;
  final BarcodeLookupService barcodeService;
  final PantryAuthRepository? authRepository;
  final ReminderPreferencesRepository? reminderPreferences;
  final VoidCallback? onLogout;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  late final ReminderPreferencesRepository _reminderPreferences =
      widget.reminderPreferences ?? InMemoryReminderPreferencesRepository();

  List<PantryItem> _items = <PantryItem>[];
  bool _loading = true;
  String? _loadError;
  String _displayName = 'there';
  String _email = '';
  bool _remindersEnabled = false;
  _PantryFilter _selectedFilter = _PantryFilter.all;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final loaded = await widget.repository.loadItems();
      final account = widget.authRepository == null
          ? null
          : await widget.authRepository!.loadAccount();
      final remindersEnabled = await _reminderPreferences.loadExpiryRemindersEnabled();
      if (!mounted) return;
      setState(() {
        _items = sortPantryItems(loaded);
        if (account != null) {
          _displayName = account.name;
          _email = account.email;
        }
        _remindersEnabled = remindersEnabled;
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
        builder: (_) => ItemFormScreen(
          barcodeService: widget.barcodeService,
          onOpenSettings: _openProfile,
        ),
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
          onOpenSettings: _openProfile,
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

  Future<void> _openProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PantrySettingsScreen(
          displayName: _displayName,
          email: _email,
          itemCount: _items.length,
          reminderPreferences: _reminderPreferences,
          onLogout: () {
            widget.onLogout?.call();
          },
        ),
      ),
    );
    if (!mounted) return;
    // Re-read the setting in case it was changed on the settings page.
    try {
      final enabled = await _reminderPreferences.loadExpiryRemindersEnabled();
      if (mounted) setState(() => _remindersEnabled = enabled);
    } catch (_) {}
  }

  Future<void> _enableReminders() async {
    try {
      await _reminderPreferences.saveExpiryRemindersEnabled(true);
      if (!mounted) return;
      setState(() => _remindersEnabled = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expiry reminder preference turned on.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not turn on reminders. Please try again.')),
      );
    }
  }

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
        return 'Expired';
      case PantryStatus.soon:
        return 'Soon';
      case PantryStatus.ok:
        return 'OK';
    }
  }

  List<PantryItem> _itemsForFilter(DateTime today) {
    if (_selectedFilter == _PantryFilter.all) return _items;
    return _items.where((item) {
      final status = statusForDaysLeft(daysLeft(item.expiryDate, today));
      return switch (_selectedFilter) {
        _PantryFilter.all => true,
        _PantryFilter.expired => status == PantryStatus.expired,
        _PantryFilter.soon => status == PantryStatus.soon,
        _PantryFilter.ok => status == PantryStatus.ok,
      };
    }).toList();
  }

  int _countFor(PantryStatus status, DateTime today) => _items
      .where((item) => statusForDaysLeft(daysLeft(item.expiryDate, today)) == status)
      .length;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final visibleItems = _itemsForFilter(today);
    final expiredCount = _countFor(PantryStatus.expired, today);
    final soonCount = _countFor(PantryStatus.soon, today);
    final okCount = _countFor(PantryStatus.ok, today);

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_food_button'),
        onPressed: _loading ? null : _addItem,
        backgroundColor: PocketPantryColors.ink,
        foregroundColor: Colors.white,
        elevation: 5,
        icon: const Icon(Icons.add_rounded, size: 25),
        label: const Text('Add food', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? _ErrorState(message: _loadError!, onRetry: _loadItems)
                : RefreshIndicator(
                    onRefresh: _loadItems,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 17, 20, 110),
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Hi $_displayName 👋',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: PocketPantryColors.muted,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: <Widget>[
                                      const Text(
                                        'My Pantry',
                                        style: TextStyle(
                                          color: PocketPantryColors.ink,
                                          fontSize: 35,
                                          height: 1.05,
                                          letterSpacing: -1.1,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 4),
                                        child: Text(
                                          '(${_items.length})',
                                          style: const TextStyle(
                                            color: PocketPantryColors.muted,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Tooltip(
                              message: 'Profile and settings',
                              child: Material(
                                color: PocketPantryColors.input,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  key: const Key('pantry_profile_button'),
                                  customBorder: const CircleBorder(),
                                  onTap: _openProfile,
                                  child: const SizedBox(
                                    width: 56,
                                    height: 56,
                                    child: Icon(Icons.settings_rounded, color: PocketPantryColors.ink, size: 28),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: <Widget>[
                            Expanded(child: _StatusSummaryCard(count: expiredCount, label: 'Expired', color: PocketPantryColors.red, textColor: Colors.white)),
                            const SizedBox(width: 9),
                            Expanded(child: _StatusSummaryCard(count: soonCount, label: 'Soon', color: PocketPantryColors.orange, textColor: PocketPantryColors.ink)),
                            const SizedBox(width: 9),
                            Expanded(child: _StatusSummaryCard(count: okCount, label: 'OK', color: PocketPantryColors.green, textColor: Colors.white)),
                          ],
                        ),
                        const SizedBox(height: 25),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              _FilterPill(label: 'All', count: _items.length, selected: _selectedFilter == _PantryFilter.all, onTap: () => setState(() => _selectedFilter = _PantryFilter.all)),
                              const SizedBox(width: 9),
                              _FilterPill(label: 'Expired', count: expiredCount, selected: _selectedFilter == _PantryFilter.expired, onTap: () => setState(() => _selectedFilter = _PantryFilter.expired)),
                              const SizedBox(width: 9),
                              _FilterPill(label: 'Soon', count: soonCount, selected: _selectedFilter == _PantryFilter.soon, onTap: () => setState(() => _selectedFilter = _PantryFilter.soon)),
                              const SizedBox(width: 9),
                              _FilterPill(label: 'OK', count: okCount, selected: _selectedFilter == _PantryFilter.ok, onTap: () => setState(() => _selectedFilter = _PantryFilter.ok)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _ReminderBanner(
                          enabled: _remindersEnabled,
                          onPressed: _remindersEnabled ? _openProfile : _enableReminders,
                        ),
                        const SizedBox(height: 13),
                        if (visibleItems.isEmpty)
                          _FilteredEmptyState(isEntirePantryEmpty: _items.isEmpty, filter: _selectedFilter)
                        else
                          ...visibleItems.map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _PantryItemCard(
                                  item: item,
                                  today: today,
                                  statusColor: _statusColor(statusForDaysLeft(daysLeft(item.expiryDate, today))),
                                  statusLabel: _statusLabel(statusForDaysLeft(daysLeft(item.expiryDate, today))),
                                  onTap: () => _openDetails(item),
                                ),
                              )),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _StatusSummaryCard extends StatelessWidget {
  const _StatusSummaryCard({required this.count, required this.label, required this.color, required this.textColor});

  final int count;
  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.fromLTRB(17, 14, 10, 12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(25)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text('$count', style: TextStyle(color: textColor, fontSize: 34, height: 1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('$label $count'),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      labelStyle: TextStyle(
        color: selected ? Colors.white : PocketPantryColors.ink,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
      selectedColor: PocketPantryColors.ink,
      backgroundColor: PocketPantryColors.input,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide.none),
    );
  }
}

class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 13, 14),
      decoration: BoxDecoration(color: PocketPantryColors.yellow, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: <Widget>[
          const Icon(Icons.notifications_active_rounded, color: PocketPantryColors.ink, size: 25),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              enabled ? 'Expiry reminders are on. We will help you waste less food.' : 'Get a heads-up 3 days before food expires.',
              style: const TextStyle(color: PocketPantryColors.ink, fontSize: 14, height: 1.25, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: PocketPantryColors.ink,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: Text(enabled ? 'Manage' : 'Turn on', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _PantryItemCard extends StatelessWidget {
  const _PantryItemCard({
    required this.item,
    required this.today,
    required this.statusColor,
    required this.statusLabel,
    required this.onTap,
  });

  final PantryItem item;
  final DateTime today;
  final Color statusColor;
  final String statusLabel;
  final VoidCallback onTap;

  String _dateLabel(BuildContext context) {
    const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekday = weekdays[item.expiryDate.weekday - 1];
    final date = MaterialLocalizations.of(context).formatMediumDate(item.expiryDate);
    return '$weekday, $date';
  }

  String _remainingLabel(int days) {
    if (days < 0) return days.abs() == 1 ? '1 day ago' : '${days.abs()} days ago';
    if (days == 0) return 'Today';
    return days == 1 ? '1 day' : '$days days';
  }

  @override
  Widget build(BuildContext context) {
    final remaining = daysLeft(item.expiryDate, today);
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x1F000000),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border(left: BorderSide(color: statusColor, width: 8)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(color: const Color(0xFFDDF8EF), borderRadius: BorderRadius.circular(17)),
                child: const Icon(Icons.eco_rounded, color: Color(0xFF0B8E69), size: 31),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: PocketPantryColors.ink, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(
                      '${_dateLabel(context)} · ${formatPrice(item.price)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: PocketPantryColors.muted, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              Container(
                constraints: const BoxConstraints(minWidth: 82),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(17)),
                child: Column(
                  children: <Widget>[
                    Text(statusLabel, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(_remainingLabel(remaining), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.05, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilteredEmptyState extends StatelessWidget {
  const _FilteredEmptyState({required this.isEntirePantryEmpty, required this.filter});

  final bool isEntirePantryEmpty;
  final _PantryFilter filter;

  @override
  Widget build(BuildContext context) {
    final message = isEntirePantryEmpty
        ? 'Your pantry is empty.'
        : switch (filter) {
            _PantryFilter.all => 'Your pantry is empty.',
            _PantryFilter.expired => 'No expired food right now.',
            _PantryFilter.soon => 'Nothing is expiring soon.',
            _PantryFilter.ok => 'No OK items to show.',
          };
    return Padding(
      padding: const EdgeInsets.only(top: 42),
      child: Column(
        children: <Widget>[
          const Icon(Icons.kitchen_rounded, color: PocketPantryColors.green, size: 55),
          const SizedBox(height: 13),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          if (isEntirePantryEmpty) ...<Widget>[
            const SizedBox(height: 7),
            const Text('Add the food you have at home to keep an eye on expiry dates.', textAlign: TextAlign.center, style: TextStyle(color: PocketPantryColors.muted, height: 1.4)),
          ],
        ],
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
            FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/reminder_preferences_repository.dart';
import '../theme/pocketpantry_colors.dart';

class PantrySettingsScreen extends StatefulWidget {
  const PantrySettingsScreen({
    super.key,
    required this.displayName,
    required this.email,
    required this.itemCount,
    required this.reminderPreferences,
    required this.onLogout,
  });

  final String displayName;
  final String email;
  final int itemCount;
  final ReminderPreferencesRepository reminderPreferences;
  final VoidCallback onLogout;

  @override
  State<PantrySettingsScreen> createState() => _PantrySettingsScreenState();
}

class _PantrySettingsScreenState extends State<PantrySettingsScreen> {
  bool _remindersEnabled = false;
  bool _savingReminderSetting = false;

  @override
  void initState() {
    super.initState();
    _loadReminderSetting();
  }

  Future<void> _loadReminderSetting() async {
    try {
      final enabled = await widget.reminderPreferences.loadExpiryRemindersEnabled();
      if (!mounted) return;
      setState(() => _remindersEnabled = enabled);
    } catch (_) {
      // Keep the switch usable with its default off state if storage is unavailable.
    }
  }

  Future<void> _setReminderSetting(bool enabled) async {
    setState(() {
      _remindersEnabled = enabled;
      _savingReminderSetting = true;
    });
    try {
      await widget.reminderPreferences.saveExpiryRemindersEnabled(enabled);
    } catch (_) {
      if (!mounted) return;
      setState(() => _remindersEnabled = !enabled);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save reminder preference.')),
      );
    } finally {
      if (mounted) setState(() => _savingReminderSetting = false);
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of PocketPantry?'),
        content: const Text('You can sign in again whenever you want.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: PocketPantryColors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop();
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.displayName.trim().isEmpty
        ? 'PocketPantry user'
        : widget.displayName.trim();
    final initial = displayName[0].toUpperCase();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: <Widget>[
            Row(
              children: <Widget>[
                _CircleButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back to pantry',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Expanded(
                  child: Text(
                    'Settings',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: PocketPantryColors.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1689F5),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFD7EAFE), width: 4),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(color: Color(0x221688F5), blurRadius: 8, offset: Offset(0, 3)),
                    ],
                  ),
                  child: const Icon(Icons.settings_rounded, color: Colors.white, size: 28),
                ),
              ],
            ),
            const SizedBox(height: 34),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: PocketPantryColors.yellow,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: PocketPantryColors.ink,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PocketPantryColors.ink,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          widget.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF584A20),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 14, 20),
              decoration: BoxDecoration(
                color: PocketPantryColors.input,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: <Widget>[
                  const _SettingIcon(color: PocketPantryColors.orange, icon: Icons.notifications_active_rounded),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Expiry notifications',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Allow notifications so we can remind you before food expires.',
                          style: TextStyle(
                            color: PocketPantryColors.muted,
                            fontSize: 14,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    key: const Key('expiry_reminders_switch'),
                    value: _remindersEnabled,
                    onChanged: _savingReminderSetting ? null : _setReminderSetting,
                    activeTrackColor: PocketPantryColors.green,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                color: PocketPantryColors.input,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: <Widget>[
                  const _SettingIcon(color: PocketPantryColors.green, icon: Icons.inventory_2_rounded),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Items tracked', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        SizedBox(height: 4),
                        Text(
                          'Saved on this device and available offline',
                          style: TextStyle(
                            color: PocketPantryColors.muted,
                            fontSize: 14,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${widget.itemCount}',
                    key: const Key('settings_item_count'),
                    style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 34),
            SizedBox(
              height: 72,
              child: ElevatedButton.icon(
                key: const Key('settings_logout_button'),
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded, size: 23),
                label: const Text('Log out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PocketPantryColors.red,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(17)),
      child: Icon(icon, color: PocketPantryColors.ink, size: 28),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PocketPantryColors.input,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: PocketPantryColors.ink, size: 27),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/open_food_facts_service.dart';
import '../services/pantry_auth_repository.dart';
import '../services/pantry_repository.dart';
import '../services/reminder_preferences_repository.dart';
import '../theme/pocketpantry_colors.dart';
import 'pantry_auth_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.repository,
    required this.barcodeService,
    required this.authRepository,
    this.reminderPreferences,
  });

  final PantryRepository repository;
  final BarcodeLookupService barcodeService;
  final PantryAuthRepository authRepository;
  final ReminderPreferencesRepository? reminderPreferences;

  void _openAuth(BuildContext context, {bool showLogin = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantryAuthScreen(
          repository: repository,
          barcodeService: barcodeService,
          authRepository: authRepository,
          reminderPreferences: reminderPreferences,
          initiallyShowLogin: showLogin,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PocketPantryColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            'assets/images/welcome_produce.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: <double>[0, 0.28, 0.48, 1],
                colors: <Color>[
                  Color(0x12000000),
                  Color(0x39000000),
                  Color(0xD51D1917),
                  PocketPantryColors.ink,
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 26),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 50),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Align(
                            alignment: Alignment.topRight,
                            child: _SettingsButton(
                              onPressed: () => _showSettings(context),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: PocketPantryColors.yellow,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(Icons.shopping_basket_rounded, size: 19),
                                SizedBox(width: 8),
                                Text(
                                  'PocketPantry',
                                  style: TextStyle(
                                    color: PocketPantryColors.ink,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Eat it before\nit expires.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 43,
                              height: 1.04,
                              letterSpacing: -1.6,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            "Track everything in your kitchen, see what's going off at a glance, and waste less food.",
                            style: TextStyle(
                              color: Color(0xFFF0EEEB),
                              fontSize: 18,
                              height: 1.48,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 28),
                          const _FeatureRow(
                            color: PocketPantryColors.orange,
                            icon: Icons.alarm_rounded,
                            text: 'Reminders before food expires',
                          ),
                          const SizedBox(height: 14),
                          const _FeatureRow(
                            color: PocketPantryColors.green,
                            icon: Icons.qr_code_scanner_rounded,
                            text: 'Scan barcodes to add in seconds',
                          ),
                          const SizedBox(height: 14),
                          const _FeatureRow(
                            color: PocketPantryColors.red,
                            icon: Icons.account_balance_wallet_rounded,
                            text: 'Stop throwing money in the bin',
                          ),
                          const SizedBox(height: 32),
                          SizedBox(
                            width: double.infinity,
                            height: 74,
                            child: ElevatedButton.icon(
                              onPressed: () => _openAuth(context),
                              icon: const Icon(Icons.arrow_forward_rounded, size: 25),
                              label: const Text("Get started — it's free"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: PocketPantryColors.ink,
                                elevation: 0,
                                textStyle: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 68,
                            child: OutlinedButton(
                              onPressed: () => _openAuth(context, showLogin: true),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white, width: 2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              child: const Text(
                                'I already have an account',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('PocketPantry settings'),
        content: const Text('Account and reminder settings will be available here.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onPressed,
        tooltip: 'Settings',
        icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 25),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.color,
    required this.icon,
    required this.text,
  });

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: Colors.white, size: 25),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

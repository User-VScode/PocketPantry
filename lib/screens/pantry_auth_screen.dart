import 'package:flutter/material.dart';

import '../services/open_food_facts_service.dart';
import '../services/pantry_auth_repository.dart';
import '../services/pantry_repository.dart';
import '../services/reminder_preferences_repository.dart';
import '../theme/pocketpantry_colors.dart';
import 'pantry_screen.dart';

class PantryAuthScreen extends StatefulWidget {
  const PantryAuthScreen({
    super.key,
    required this.repository,
    required this.barcodeService,
    required this.authRepository,
    this.reminderPreferences,
    this.initiallyShowLogin = false,
  });

  final PantryRepository repository;
  final BarcodeLookupService barcodeService;
  final PantryAuthRepository authRepository;
  final ReminderPreferencesRepository? reminderPreferences;
  final bool initiallyShowLogin;

  @override
  State<PantryAuthScreen> createState() => _PantryAuthScreenState();
}

class _PantryAuthScreenState extends State<PantryAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late bool _showLogin;
  bool _obscurePassword = true;
  bool _busy = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _showLogin = widget.initiallyShowLogin;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(bool showLogin) {
    if (_busy || _showLogin == showLogin) return;
    setState(() {
      _showLogin = showLogin;
      _message = null;
      _messageIsError = false;
      _passwordController.clear();
    });
    _formKey.currentState?.reset();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _message = null;
      _messageIsError = false;
    });

    try {
      if (!_showLogin) {
        final created = await widget.authRepository.createAccount(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
        if (!mounted) return;
        if (!created) {
          setState(() {
            _busy = false;
            _message = 'An account with this email already exists. Log in instead.';
            _messageIsError = true;
          });
          return;
        }

        // After account creation, take the user to the requested Welcome Back page.
        setState(() {
          _showLogin = true;
          _busy = false;
          _passwordController.clear();
          _message = 'Account created! Sign in with your email and password.';
          _messageIsError = false;
        });
        return;
      }

      final signedIn = await widget.authRepository.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (!signedIn) {
        setState(() {
          _busy = false;
          _message = 'Email or password is incorrect. Please try again.';
          _messageIsError = true;
        });
        return;
      }

      final navigator = Navigator.of(context);
      final pantryRepository = widget.repository;
      final barcodeService = widget.barcodeService;
      final authRepository = widget.authRepository;
      final reminderPreferences = widget.reminderPreferences;
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => PantryScreen(
            repository: pantryRepository,
            barcodeService: barcodeService,
            authRepository: authRepository,
            reminderPreferences: reminderPreferences,
            onLogout: () {
              navigator.pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (_) => PantryAuthScreen(
                    repository: pantryRepository,
                    barcodeService: barcodeService,
                    authRepository: authRepository,
                    reminderPreferences: reminderPreferences,
                    initiallyShowLogin: true,
                  ),
                ),
                (route) => false,
              );
            },
          ),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Something went wrong. Please try again.';
        _messageIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _showLogin ? 'Welcome Back' : 'Create your pantry';
    final subtitle = _showLogin
        ? 'Sign in to pick up where you left off.'
        : 'Free forever. Start tracking in under a minute.';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 34),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 50),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        _RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        _RoundIconButton(
                          icon: Icons.settings_rounded,
                          tooltip: 'Settings',
                          onPressed: _showSettings,
                          large: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: PocketPantryColors.green,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Text(
                      title,
                      style: const TextStyle(
                        color: PocketPantryColors.ink,
                        fontSize: 35,
                        height: 1.08,
                        letterSpacing: -1.1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: PocketPantryColors.muted,
                        fontSize: 17,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 30),
                    _ModeSelector(
                      showLogin: _showLogin,
                      onChanged: _switchMode,
                    ),
                    const SizedBox(height: 31),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (!_showLogin) ...<Widget>[
                            const _FieldLabel('Your name'),
                            const SizedBox(height: 9),
                            TextFormField(
                              key: const Key('auth_name_field'),
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration('Alex'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter your name.';
                                }
                                if (value.trim().length > 40) {
                                  return 'Name must be 40 characters or fewer.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 25),
                          ],
                          const _FieldLabel('Email'),
                          const SizedBox(height: 9),
                          TextFormField(
                            key: const Key('auth_email_field'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            decoration: _inputDecoration('you@example.com'),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (email.isEmpty) return 'Please enter your email.';
                              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                                return 'Enter a valid email address.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 25),
                          const _FieldLabel('Password'),
                          const SizedBox(height: 9),
                          TextFormField(
                            key: const Key('auth_password_field'),
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!_busy) _submit();
                            },
                            decoration: _inputDecoration(
                              'At least 6 characters',
                            ).copyWith(
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                                onPressed: () => setState(() {
                                  _obscurePassword = !_obscurePassword;
                                }),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_rounded
                                      : Icons.visibility_off_rounded,
                                  color: PocketPantryColors.muted,
                                ),
                              ),
                            ),
                            validator: (value) {
                              final password = value ?? '';
                              if (password.isEmpty) return 'Please enter your password.';
                              if (password.length < 6) {
                                return 'Password must be at least 6 characters.';
                              }
                              return null;
                            },
                          ),
                          if (_message != null) ...<Widget>[
                            const SizedBox(height: 17),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: _messageIsError
                                    ? const Color(0xFFFFEEEE)
                                    : const Color(0xFFEAF8F2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                _message!,
                                style: TextStyle(
                                  color: _messageIsError
                                      ? const Color(0xFFB42318)
                                      : const Color(0xFF087E59),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 76,
                            child: ElevatedButton(
                              key: const Key('auth_submit_button'),
                              onPressed: _busy ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: PocketPantryColors.ink,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: PocketPantryColors.ink.withValues(alpha: 0.6),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              child: _busy
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: <Widget>[
                                        const Icon(Icons.arrow_forward_rounded, size: 24),
                                        const SizedBox(width: 12),
                                        Text(_showLogin ? 'Sign in' : 'Create free account'),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Center(
                            child: TextButton(
                              onPressed: _busy ? null : () => _switchMode(!_showLogin),
                              child: Text(
                                _showLogin
                                    ? "Don't have an account? Sign up"
                                    : 'Already have an account? Log in',
                                style: const TextStyle(
                                  color: PocketPantryColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          if (!_showLogin)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'By creating an account, you agree to use PocketPantry responsibly.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: PocketPantryColors.muted,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF858580),
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: PocketPantryColors.input,
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 21),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(23),
        borderSide: const BorderSide(color: Color(0xFFE2E2DF), width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(23),
        borderSide: const BorderSide(color: Color(0xFFE2E2DF), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(23),
        borderSide: const BorderSide(color: PocketPantryColors.green, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(23),
        borderSide: const BorderSide(color: Color(0xFFE5484D), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(23),
        borderSide: const BorderSide(color: Color(0xFFE5484D), width: 2),
      ),
    );
  }

  void _showSettings() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('PocketPantry settings'),
        content: const Text('You can manage your account and reminders here in a future update.'),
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

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.showLogin, required this.onChanged});

  final bool showLogin;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F0),
        borderRadius: BorderRadius.circular(38),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _ModeButton(
              label: 'Sign up',
              selected: !showLogin,
              onPressed: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ModeButton(
              label: 'Log in',
              selected: showLogin,
              onPressed: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected ? PocketPantryColors.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(32),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : PocketPantryColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.large = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 68.0 : 60.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: large ? const Color(0xFFE4E4E4) : const Color(0xFFF5F5F2),
        shape: BoxShape.circle,
        border: large ? Border.all(color: const Color(0xFFF1F1F1), width: 5) : null,
      ),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: large ? 28 : 27, color: const Color(0xFF242220)),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: PocketPantryColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 16,
      ),
    );
  }
}

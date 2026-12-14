import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';

class AuthScreen extends StatefulWidget {
  final bool initialRegisterMode;
  final String initialRole; // 'customer' | 'seller'

  const AuthScreen({
    super.key,
    this.initialRegisterMode = false,
    this.initialRole = 'customer',
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _registerMode;
  late String _accountType;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _registerMode = widget.initialRegisterMode;
    _accountType = widget.initialRole == 'seller' ? 'seller' : 'customer';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    if (_registerMode && _nameCtrl.text.trim().length < 2) {
      setState(() => _error = 'Enter your full name.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final state = context.read<AppState>();
      if (_registerMode) {
        await state.registerAccount(
          fullName: _nameCtrl.text.trim(),
          email: email,
          phoneNumber: _phoneCtrl.text.trim(),
          password: password,
          accountType: _accountType,
        );
      } else {
        await state.signInWithEmail(email, password);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_registerMode ? 'Create Account' : 'Sign In'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/images/affin_logo.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Affin Connect Mobile',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Customer & Verified Seller Accounts',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AffinColors.darkMuted
                            : AffinColors.lightMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (!AppConfig.isFirebaseConfigured)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AffinColors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AffinColors.amber.withValues(alpha: 0.4),
                ),
              ),
              child: const Text(
                'Firebase environment variables are not set yet. Copy mobile/env.example.json to mobile/env.json and run with --dart-define-from-file=env.json to enable cloud sign-in.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Sign In')),
              ButtonSegment(value: true, label: Text('Register')),
            ],
            selected: {_registerMode},
            onSelectionChanged: (val) {
              setState(() {
                _registerMode = val.first;
                _error = null;
              });
            },
          ),
          const SizedBox(height: 18),
          if (_registerMode) ...[
            Text(
              'Account Type',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'customer',
                  icon: Icon(Icons.shopping_bag_outlined, size: 18),
                  label: Text('Customer'),
                ),
                ButtonSegment(
                  value: 'seller',
                  icon: Icon(Icons.storefront_outlined, size: 18),
                  label: Text('Seller'),
                ),
              ],
              selected: {_accountType},
              onSelectionChanged: (val) =>
                  setState(() => _accountType = val.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                hintText: 'e.g. Selamawit Tadesse',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Phone Number (Ethiopia)',
                hintText: '+251 91 234 5678',
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              hintText: 'you@example.com',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordCtrl,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Password',
              hintText: 'Minimum 6 characters',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                color: AffinColors.rose,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_registerMode ? 'Create Account' : 'Sign In'),
          ),
          const SizedBox(height: 16),
          Text(
            'Note: Marketplace administration & merchant verification are handled separately in the Affin Connect Web Admin Control System.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark ? AffinColors.darkMuted : AffinColors.lightMuted,
            ),
          ),
        ],
      ),
    );
  }
}

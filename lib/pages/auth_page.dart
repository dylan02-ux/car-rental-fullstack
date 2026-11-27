import 'package:flutter/material.dart';

import '../config.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';

/// Sign in / Sign up with email and password.
///
/// Opened on top of whatever the user was doing. Closes with `true` when they're
/// signed in, so they go straight back to the car they picked.
class AuthPage extends StatefulWidget {
  /// Why we're asking, e.g. "Sign in to rent the BMW M4".
  final String? reason;

  final bool startWithSignUp;

  const AuthPage({super.key, this.reason, this.startWithSignUp = false});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late bool _isSignUp = widget.startWithSignUp;
  bool _obscurePassword = true;
  bool _loading = false;

  String? _formError;
  Map<String, List<String>> _fieldErrors = {};

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _switchMode() {
    setState(() {
      _isSignUp = !_isSignUp;
      _formError = null;
      _fieldErrors = {};
    });
  }

  /// Showcase shortcut: signs straight in with the seeded demo account, no typing.
  Future<void> _signInAsDemo() async {
    _emailController.text = AppConfig.demoEmail;
    _passwordController.text = AppConfig.demoPassword;
    setState(() => _isSignUp = false);
    await _submit(skipValidation: true);
  }

  Future<void> _submit({bool skipValidation = false}) async {
    setState(() {
      _formError = null;
      _fieldErrors = {};
    });

    if (!skipValidation && !_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      if (_isSignUp) {
        await AuthService.register(
          name: _nameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
          passwordConfirmation: _confirmController.text,
        );
      } else {
        await AuthService.login(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }

      if (!mounted) return;

      final name = AuthService.currentUser.value?.firstName ?? '';
      showMessage(context, _isSignUp ? 'Welcome, $name! Your account is ready.' : 'Welcome back, $name!');
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = error.fieldErrors;
        // Field problems are shown under the fields; anything else at the top.
        _formError = error.fieldErrors.isEmpty ? error.message : null;
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _serverError(String field) => _fieldErrors[field]?.first;

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    final dark = isDarkMode(context);
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: accentColor(context)),
      suffixIcon: suffix,
      filled: true,
      fillColor: dark ? Theme.of(context).colorScheme.surfaceContainerHighest : Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: pageBackground(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(colorScheme),
                      const SizedBox(height: 24),
                      _demoButton(),
                      const SizedBox(height: 16),
                      _orDivider(colorScheme),
                      const SizedBox(height: 16),
                      if (widget.reason != null) ...[
                        _infoBanner(widget.reason!, Icons.info_outline, accentColor(context)),
                        const SizedBox(height: 16),
                      ],
                      if (_formError != null) ...[
                        _infoBanner(_formError!, Icons.error_outline, Colors.red),
                        const SizedBox(height: 16),
                      ],
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: cardDecoration(context, radius: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _fields(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: _isSignUp ? 'Create account' : 'Sign in',
                        loading: _loading,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isSignUp ? 'Already have an account?' : "Don't have an account?",
                            style: TextStyle(color: colorScheme.onSurfaceVariant),
                          ),
                          TextButton(
                            onPressed: _loading ? null : _switchMode,
                            child: Text(_isSignUp ? 'Sign in' : 'Sign up'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ColorScheme colorScheme) {
    return Column(
      children: [
        Container(
          height: 64,
          width: 64,
          decoration: BoxDecoration(
            color: Colors.indigo,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.directions_car, color: Colors.white, size: 34),
        ),
        const SizedBox(height: 16),
        Text(
          _isSignUp ? 'Create your account' : 'Welcome back',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
        ),
        const SizedBox(height: 6),
        Text(
          _isSignUp
              ? 'Sign up to rent cars and save your favorites.'
              : 'Sign in to continue with your rental.',
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 15),
        ),
      ],
    );
  }

  Widget _demoButton() {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _loading ? null : _signInAsDemo,
        icon: const Icon(Icons.bolt),
        label: const Text(
          'Continue with demo account',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: accentColor(context),
          side: BorderSide(color: accentColor(context), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  Widget _orDivider(ColorScheme colorScheme) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            _isSignUp ? 'or create your own account' : 'or sign in with email',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }

  Widget _infoBanner(String text, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDarkMode(context) ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ),
        ],
      ),
    );
  }

  List<Widget> _fields() {
    const gap = SizedBox(height: 14);

    return [
      if (_isSignUp) ...[
        TextFormField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          decoration: _decoration('Full name', Icons.person_outline),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) return 'Please enter your name.';
            return _serverError('name');
          },
        ),
        gap,
      ],
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        decoration: _decoration('Email', Icons.email_outlined),
        validator: (value) {
          final email = (value ?? '').trim();
          if (email.isEmpty) return 'Please enter your email.';
          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
            return 'Please enter a valid email address.';
          }
          return _serverError('email');
        },
      ),
      gap,
      if (_isSignUp) ...[
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: _decoration('Phone (optional)', Icons.phone_outlined),
          validator: (_) => _serverError('phone'),
        ),
        gap,
      ],
      TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        textInputAction: _isSignUp ? TextInputAction.next : TextInputAction.done,
        autofillHints: [_isSignUp ? AutofillHints.newPassword : AutofillHints.password],
        onFieldSubmitted: _isSignUp ? null : (_) => _submit(),
        decoration: _decoration(
          'Password',
          Icons.lock_outline,
          suffix: IconButton(
            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
            icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        validator: (value) {
          final password = value ?? '';
          if (password.isEmpty) return 'Please enter your password.';
          if (_isSignUp) {
            if (password.length < 8) return 'Use at least 8 characters.';
            if (!RegExp(r'[A-Za-z]').hasMatch(password) || !RegExp(r'\d').hasMatch(password)) {
              return 'Use at least one letter and one number.';
            }
          }
          return _serverError('password');
        },
      ),
      if (_isSignUp) ...[
        gap,
        TextFormField(
          controller: _confirmController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: _decoration('Confirm password', Icons.lock_outline),
          validator: (value) {
            if (value != _passwordController.text) return "Passwords don't match.";
            return null;
          },
        ),
      ],
    ];
  }
}

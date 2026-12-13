import 'package:flutter/material.dart';
import '../core/constants/api_constants.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  final _usernameController = TextEditingController(text: 'mengtheth');
  final _passwordController = TextEditingController(text: 'password123');
  final _emailController = TextEditingController(text: 'mengtheth@example.com');
  final _fullNameController = TextEditingController(text: 'Meng Theth');
  final _hostController = TextEditingController(text: ApiConstants.baseUrl);

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _hostController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _errorMessage = null);

    try {
      if (_isRegisterMode) {
        await _authService.register(
          _usernameController.text.trim(),
          _emailController.text.trim(),
          _passwordController.text,
          fullName: _fullNameController.text.trim().isNotEmpty ? _fullNameController.text.trim() : null,
        );
      } else {
        await _authService.login(
          _usernameController.text.trim(),
          _passwordController.text,
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('ApiException: ', '');
      });
    }
  }

  Future<void> _handleDemoLogin() async {
    setState(() => _errorMessage = null);
    try {
      await _authService.loginDemoUser();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('ApiException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Icon & Header
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 36),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'MyDay',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Plan Your Day. Build Your Future.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 32),

                    // Error Alert
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.danger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(color: AppTheme.danger, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Registration Specific Fields
                    if (_isRegisterMode) ...[
                      TextFormField(
                        controller: _fullNameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return 'Email is required';
                          if (!value.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Username Field
                    TextFormField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'Username is required';
                        if (value.trim().length < 3) return 'At least 3 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Password Field
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Password is required';
                        if (value.length < 6) return 'At least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit Action Button
                    AnimatedBuilder(
                      animation: _authService,
                      builder: (context, _) {
                        return ElevatedButton(
                          onPressed: _authService.isLoading ? null : _handleAuth,
                          child: _authService.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(_isRegisterMode ? 'Create Account' : 'Sign In'),
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // 1-Click Offline Desktop / Local SQLite Workspace
                    ElevatedButton.icon(
                      onPressed: () => _authService.enterOfflineMode(),
                      icon: const Icon(Icons.storage_rounded),
                      label: const Text('Continue Offline (Local SQLite)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.success,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 1-Click Demo Button (Server API)
                    OutlinedButton.icon(
                      onPressed: _handleDemoLogin,
                      icon: const Icon(Icons.bolt_rounded, color: AppTheme.warning),
                      label: const Text(
                        'Try Demo Account (mengtheth)',
                        style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: AppTheme.warning.withValues(alpha: 0.08),
                        side: BorderSide(color: AppTheme.warning.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Mode Switcher
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _isRegisterMode ? 'Already have an account? ' : "Don't have an account? ",
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            _isRegisterMode = !_isRegisterMode;
                            _errorMessage = null;
                          }),
                          child: Text(
                            _isRegisterMode ? 'Sign In' : 'Register',
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primary),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Server Host Settings Accordion
                    ExpansionTile(
                      title: const Text(
                        'Backend Host Settings',
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                      iconColor: AppTheme.textMuted,
                      collapsedIconColor: AppTheme.textMuted,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _hostController,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                    labelText: 'API Base URL',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(minimumSize: const Size(60, 42)),
                                onPressed: () {
                                  ApiConstants.baseUrl = _hostController.text.trim();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Host updated to: ${ApiConstants.baseUrl}')),
                                  );
                                },
                                child: const Text('Save', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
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
    );
  }
}

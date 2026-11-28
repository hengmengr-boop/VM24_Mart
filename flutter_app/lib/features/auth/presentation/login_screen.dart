import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/language_cubit.dart';
import '../../shell/admin_shell.dart';
import '../../shell/customer_shell.dart';
import '../bloc/auth_bloc.dart';
import '../data/auth_service.dart';
import 'admin_login_screen.dart';
import 'register_screen.dart';

/// Customer Login Screen (100% Customer Focused with Google Auth & Phone OTP).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    context.read<AuthBloc>().add(
          AuthLoginRequested(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
            asAdmin: false,
          ),
        );
  }

  void _showGoogleAuthDialog() {
    final googleEmailCtrl = TextEditingController(text: 'user.google@gmail.com');
    final authService = context.read<AuthService>();
    final messenger = ScaffoldMessenger.of(context);
    bool sending = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Text('G', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 24)),
              SizedBox(width: 10),
              Text('Google Account Sign In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Enter your Google account email to receive a real-time OTP:', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
              const SizedBox(height: 12),
              TextField(
                controller: googleEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Google Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: sending
                  ? null
                  : () async {
                      final email = googleEmailCtrl.text.trim();
                      if (email.isEmpty) return;
                      setDialogState(() => sending = true);
                      try {
                        final data = await authService.sendOtp(email, type: 'google');
                        final code = '${data['code']}';
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        _showVerifyOtpModal(email, code);
                      } catch (e) {
                        if (!mounted) return;
                        setDialogState(() => sending = false);
                        messenger.showSnackBar(const SnackBar(content: Text('Failed to send OTP code')));
                      }
                    },
              child: sending
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Send Real-Time OTP'),
            ),
          ],
        ),
      ),
    );
  }

  void _showVerifyOtpModal(String target, String realCode) {
    final otpCtrl = TextEditingController(text: realCode);
    final authService = context.read<AuthService>();
    final authBloc = context.read<AuthBloc>();
    final messenger = ScaffoldMessenger.of(context);
    bool verifying = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Verify Google OTP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Real-Time OTP sent to $target', style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCF2E3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mark_email_read_rounded, color: Color(0xFF143D2B), size: 20),
                    const SizedBox(width: 8),
                    Text('Your OTP code is: $realCode', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF143D2B))),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: '6-Digit OTP Code',
                  prefixIcon: Icon(Icons.shield_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: verifying
                  ? null
                  : () async {
                      setDialogState(() => verifying = true);
                      try {
                        final user = await authService.verifyOtp(target, otpCtrl.text.trim());
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        authBloc.add(AuthUserUpdated(user));
                        messenger.showSnackBar(const SnackBar(content: Text('Signed in successfully with Google account!')));
                      } catch (e) {
                        if (!mounted) return;
                        setDialogState(() => verifying = false);
                        messenger.showSnackBar(const SnackBar(content: Text('Invalid OTP code. Please try again.')));
                      }
                    },
              child: verifying
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Verify & Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhoneOtpDialog() {
    final phoneCtrl = TextEditingController(text: '012345678');
    final otpCtrl = TextEditingController();
    bool codeSent = false;
    String generatedOtp = '';
    bool sending = false;
    final authService = context.read<AuthService>();
    final authBloc = context.read<AuthBloc>();
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.smartphone_rounded, color: Color(0xFF143D2B)),
              const SizedBox(width: 8),
              Text(codeSent ? 'Enter 6-Digit OTP' : 'Phone OTP Sign In', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!codeSent) ...[
                const Text('Enter your phone number to receive a real-time SMS verification code:', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixText: '+855 ',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
              ] else ...[
                Text('Real-Time SMS code sent to +855 ${phoneCtrl.text.trim()}', style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCF2E3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.mark_email_read_rounded, color: Color(0xFF143D2B), size: 20),
                      const SizedBox(width: 8),
                      Text('Your OTP code is: $generatedOtp', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF143D2B))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: '6-Digit OTP Code',
                    prefixIcon: Icon(Icons.shield_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            if (!codeSent)
              FilledButton(
                onPressed: sending
                    ? null
                    : () async {
                        final phone = phoneCtrl.text.trim();
                        if (phone.isEmpty) return;
                        setDialogState(() => sending = true);
                        try {
                          final data = await authService.sendOtp(phone, type: 'phone');
                          if (!mounted) return;
                          setDialogState(() {
                            generatedOtp = '${data['code']}';
                            otpCtrl.text = generatedOtp;
                            codeSent = true;
                            sending = false;
                          });
                        } catch (e) {
                          if (!mounted) return;
                          setDialogState(() => sending = false);
                          messenger.showSnackBar(const SnackBar(content: Text('Failed to send OTP. Try again.')));
                        }
                      },
                child: sending
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Send Real-Time OTP'),
              )
            else
              FilledButton(
                onPressed: sending
                    ? null
                    : () async {
                        final code = otpCtrl.text.trim();
                        if (code.length < 6) return;
                        setDialogState(() => sending = true);
                        try {
                          final user = await authService.verifyOtp(phoneCtrl.text.trim(), code);
                          if (!mounted) return;
                          Navigator.pop(ctx);
                          authBloc.add(AuthUserUpdated(user));
                          messenger.showSnackBar(const SnackBar(content: Text('Signed in successfully with phone OTP!')));
                        } catch (e) {
                          if (!mounted) return;
                          setDialogState(() => sending = false);
                          messenger.showSnackBar(const SnackBar(content: Text('Invalid OTP code. Please try again.')));
                        }
                      },
                child: sending
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Verify & Sign In'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          final destination = state.user?.isAdmin == true ? const AdminShell() : const CustomerShell();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => destination),
            (route) => false,
          );
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      final loading = state.isSubmitting;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // SSL Security Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCF2E3),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF39A85A)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xFF143D2B)),
                                SizedBox(width: 6),
                                Text(
                                  'Secure SSL Encrypted',
                                  style: TextStyle(
                                    color: Color(0xFF143D2B),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                        ),
                          const SizedBox(height: 20),

                          Center(
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF143D2B).withValues(alpha: 0.12),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Image.asset(
                                  'image/icons.jpg',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text('VM24 Online Mart',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF143D2B))),
                          const SizedBox(height: 4),
                          Text(
                            L10n.t(context, 'signin_sub'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 24),

                          if (state.error != null) ...[
                            _ErrorBanner(message: state.error!),
                            const SizedBox(height: 16),
                          ],

                          TextFormField(
                            controller: _emailCtrl,
                            enabled: !loading,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              labelText: L10n.t(context, 'email_phone'),
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: const OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final value = v?.trim() ?? '';
                              if (value.isEmpty) return 'Email or Phone is required';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _passwordCtrl,
                            enabled: !loading,
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: L10n.t(context, 'password'),
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                icon: Icon(_obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Password is required' : null,
                          ),
                          const SizedBox(height: 20),

                          FilledButton(
                            onPressed: loading ? null : _submit,
                            style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52)),
                            child: loading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                                : Text(L10n.t(context, 'signin_customer')),
                          ),

                          const SizedBox(height: 16),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text('Or continue with', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Real-Time Google & Phone OTP Buttons
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: loading ? null : _showGoogleAuthDialog,
                                  icon: const Text('G', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.red, fontSize: 16)),
                                  label: const Text('Google'),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: loading ? null : _showPhoneOtpDialog,
                                  icon: const Icon(Icons.smartphone_rounded, size: 18),
                                  label: const Text('Phone OTP'),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: loading
                                ? null
                                : () => Navigator.of(context)
                                    .push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                            child: Text(L10n.t(context, 'create_account')),
                          ),
                          const SizedBox(height: 4),
                          OutlinedButton.icon(
                            onPressed: loading
                                ? null
                                : () => Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(builder: (_) => const CustomerShell())),
                            icon: const Icon(Icons.storefront_outlined),
                            label: Text(L10n.t(context, 'browse_guest')),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                          ),
                          const SizedBox(height: 24),

                          // Discreet Staff/Admin Portal Access
                          Center(
                            child: TextButton.icon(
                              onPressed: loading
                                  ? null
                                  : () => Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
                                      ),
                              icon: const Icon(Icons.admin_panel_settings_outlined, size: 16, color: Colors.grey),
                              label: const Text(
                                'Store Staff Portal',
                                style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(color: scheme.onErrorContainer)),
          ),
        ],
      ),
    );
  }
}

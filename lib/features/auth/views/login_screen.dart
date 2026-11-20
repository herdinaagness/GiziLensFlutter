import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/utils/app_logger.dart';
import '../../../routes/app_routes.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    AppLogger.info('LoginScreen', 'Screen initialized');
  }

  @override
  void dispose() {
    AppLogger.info('LoginScreen', 'Screen disposed');
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLoginPressed() async {
    AppLogger.action('LoginScreen', 'Login button pressed');
    
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      AppLogger.warning('LoginScreen', 'Validation failed: Empty email or password', data: {
        'emailEmpty': _emailController.text.isEmpty,
        'passwordEmpty': _passwordController.text.isEmpty,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan password wajib diisi')),
      );
      return;
    }

    AppLogger.info('LoginScreen', 'Validation passed, attempting login', data: {
      'email': _emailController.text,
    });

    setState(() => _isLoading = true);
    AppLogger.state('LoginScreen', 'Loading state changed', newState: {'isLoading': true});
    
    final result = await ref.read(authProvider.notifier).login(
      _emailController.text,
      _passwordController.text,
    );

    setState(() => _isLoading = false);
    AppLogger.state('LoginScreen', 'Loading state changed', newState: {'isLoading': false});

    AppLogger.info('LoginScreen', 'Login result received', data: result);

    if (result['success']) {
      AppLogger.success('LoginScreen', 'Login successful, navigating to dashboard');
      if (mounted) {
        AppLogger.navigation('LoginScreen', 'Dashboard');
        context.go(AppRoutes.dashboard);
      }
    } else if (result['requires_activation'] == true) {
      AppLogger.warning('LoginScreen', 'Account requires activation, navigating to OTP', data: {
        'email': result['email'],
      });
      if (mounted) {
        AppLogger.navigation('LoginScreen', 'OTPVerification', params: {'email': result['email']});
        context.push(AppRoutes.otpVerification, extra: result['email']);
      }
    } else {
      AppLogger.error('LoginScreen', 'Login failed', data: {
        'message': result['message'],
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      }
    }
  }

  void _showForgotPasswordBottomSheet() {
    final emailController = TextEditingController();
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Lupa Password', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Masukkan email Anda untuk mereset password.'),
              const SizedBox(height: 24),
              CustomTextField(controller: emailController, label: 'Email', hint: 'contoh@email.com', prefixIcon: Icons.email_outlined),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: isLoading ? null : () async {
                  setModalState(() => isLoading = true);
                  final result = await ref.read(authProvider.notifier).forgotPassword(emailController.text);
                  setModalState(() => isLoading = false);
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'])));
                    if (result['success']) {
                      context.push(AppRoutes.resetPassword, extra: emailController.text);
                    }
                  }
                },
                child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Kirim OTP'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLogger.info('LoginScreen', 'Building UI');
    final textTheme = Theme.of(context).textTheme;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.1),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/Gizilens_App_logo.jpeg',
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.eco,
                        size: 60,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 48),
              Text('Selamat Datang Kembali', style: textTheme.titleLarge?.copyWith(fontSize: 24)),
              const SizedBox(height: 8),
              Text('Masuk untuk melanjutkan memantau gizi.', style: textTheme.bodyMedium),
              const SizedBox(height: 32),
              
              CustomTextField(
                controller: _emailController,
                label: 'Alamat Email',
                hint: 'contoh@email.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _passwordController,
                label: 'Password',
                hint: 'Masukkan password Anda',
                prefixIcon: Icons.lock_outline,
                isPassword: _obscurePassword,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _showForgotPasswordBottomSheet,
                  child: const Text('Lupa Password?', style: TextStyle(color: AppColors.primary)),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _onLoginPressed,
                child: _isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Masuk'),
              ),
              const SizedBox(height: 32),

              Center(
                child: GestureDetector(
                  onTap: () => context.go(AppRoutes.register),
                  child: RichText(
                    text: const TextSpan(
                      text: 'Belum punya akun? ',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                      children: [
                        TextSpan(
                          text: 'Daftar',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

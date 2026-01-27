import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/auth_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(authProvider);
    final theme = Theme.of(context);

    // Listen for state changes
    ref.listen(authProvider, (previous, next) {
      if (next.step == LoginStep.success) {
        // Navigation is handled by the Router
      } else if (next.step == LoginStep.otpInput && next.otp != null) {
        // Autofill OTP for prototyping
        _otpController.text = next.otp!;
        
        // Notify user
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Your OTP is ${next.otp}'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'COPY',
              onPressed: () {
                _otpController.text = next.otp!;
              },
            ),
          ),
        );
      }
    });

    // Illustration
    final Widget illustration = Container(
      constraints: const BoxConstraints(maxHeight: 250),
      width: double.infinity,
      child: Image.asset(
        'assets/images/login_illustration.png',
        fit: BoxFit.contain,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),
                  // 1. Top Logo
                  Column(
                    children: [
                      Icon(Icons.electric_car,
                          size: 40, color: Colors.blue[700]),
                      const SizedBox(height: 8),
                      Text(
                        'EV for NITJ',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // 2. Illustration
                  illustration,

                  const SizedBox(height: 40),

                  // 3. Google Sign In Button
                  if (loginState.step == LoginStep.emailInput ||
                      loginState.step == LoginStep.loading ||
                      loginState.step == LoginStep.error)
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: loginState.step == LoginStep.loading
                            ? null
                            : () => ref
                                .read(authProvider.notifier)
                                .signInWithGoogle(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black87,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Arial'),
                                children: [
                                  TextSpan(
                                      text: 'G',
                                      style: TextStyle(color: Colors.blue)),
                                  TextSpan(
                                      text: 'o',
                                      style: TextStyle(color: Colors.red)),
                                  TextSpan(
                                      text: 'o',
                                      style: TextStyle(color: Colors.yellow)),
                                  TextSpan(
                                      text: 'g',
                                      style: TextStyle(color: Colors.blue)),
                                  TextSpan(
                                      text: 'l',
                                      style: TextStyle(color: Colors.green)),
                                  TextSpan(
                                      text: 'e',
                                      style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Google',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 30),

                  // 4. "Or" Divider
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey[300])),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'OR',
                          style:
                              TextStyle(color: Colors.grey[500], fontSize: 12),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey[300])),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // 5. Existing Email Login Logic
                  if (loginState.error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        loginState.error!,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (loginState.step == LoginStep.emailInput ||
                      loginState.step == LoginStep.loading ||
                      loginState.step == LoginStep.error) ...[
                    TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'NITJ Email',
                        hintText: 'user@nitj.ac.in',
                        filled: true,
                        fillColor: Colors.grey[50],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      enabled: loginState.step != LoginStep.loading,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: loginState.step == LoginStep.loading
                            ? null
                            : () {
                                ref
                                    .read(authProvider.notifier)
                                    .sendOtp(_emailController.text.trim());
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.blue[700], // Match image blue
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: loginState.step == LoginStep.loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Continue with Email'),
                      ),
                    ),
                  ],

                  if (loginState.step == LoginStep.otpInput) ...[
                    Text(
                      'Enter OTP sent to ${loginState.email}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _otpController,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, letterSpacing: 8),
                      decoration: InputDecoration(
                        hintText: '000000',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        counterText: '',
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          ref
                              .read(authProvider.notifier)
                              .verifyOtp(_otpController.text.trim());
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.blue[700],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Verify & Login'),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref.read(authProvider.notifier).reset();
                        _otpController.clear();
                      },
                      child: const Text('Change Email'),
                    ),
                  ],

                  if (loginState.step == LoginStep.nameInput) ...[
                    Text(
                      'Welcome! What should we call you?',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        hintText: 'John Doe',
                        filled: true,
                        fillColor: Colors.grey[50],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          if (_nameController.text.trim().isNotEmpty) {
                            ref
                                .read(authProvider.notifier)
                                .updateName(_nameController.text.trim());
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.blue[700],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: loginState.step == LoginStep.loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Complete Setup'),
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),

                  // 6. Footer Layout
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          height: 1.5,
                        ),
                        children: const [
                          TextSpan(text: 'By continuing, you agree to our '),
                          TextSpan(
                            text: 'Terms of Service',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(text: ' and '),
                          TextSpan(
                            text: 'Privacy Policy',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(text: '.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

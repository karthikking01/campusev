import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';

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
      if (next.step == LoginStep.otpInput && next.otp != null) {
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

                  // Google Sign In Button - TEMPORARILY DISABLED due to PigeonUserDetails compatibility issue
                  // TODO: Re-enable once google_sign_in package is updated
                  // if (loginState.step == LoginStep.emailInput ||
                  //     loginState.step == LoginStep.loading ||
                  //     loginState.step == LoginStep.error)
                  //   SizedBox(
                  //     width: double.infinity,
                  //     height: 56,
                  //     child: ElevatedButton(
                  //       onPressed: loginState.step == LoginStep.loading
                  //           ? null
                  //           : () => ref
                  //               .read(authProvider.notifier)
                  //               .signInWithGoogle(),
                  //       ...
                  //     ),
                  //   ),

                  // const SizedBox(height: 30),
                  // "Or" Divider - hidden since Google Sign-In is disabled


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
                        hintText: 'driver@nitj.ac.in',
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
                          backgroundColor: Colors.indigo,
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
                          backgroundColor: Colors.indigo,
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
                          backgroundColor: Colors.indigo,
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

                  // Driver Type Selection
                  if (loginState.step == LoginStep.selectDriverType) ...[
                    Text(
                      'Select Driver Type',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Logged in as ${loginState.email}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    
                    // EV Driver Button
                    SizedBox(
                      width: double.infinity,
                      height: 80,
                      child: ElevatedButton(
                        onPressed: () {
                          ref.read(authProvider.notifier).setDriverType(DriverType.ev);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade50,
                          foregroundColor: Colors.blue.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.blue.shade200),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.electric_car, size: 36, color: Colors.blue.shade700),
                            const SizedBox(width: 16),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('EV Driver',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade700)),
                                Text('Regular campus rides',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.blue.shade600)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Ambulance Driver Button
                    SizedBox(
                      width: double.infinity,
                      height: 80,
                      child: ElevatedButton(
                        onPressed: () {
                          ref.read(authProvider.notifier).setDriverType(DriverType.ambulance);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade50,
                          foregroundColor: Colors.red.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.red.shade200),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.local_hospital, size: 36, color: Colors.red.shade700),
                            const SizedBox(width: 16),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Ambulance Driver',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red.shade700)),
                                Text('Medical emergencies only',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.red.shade600)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        ref.read(authProvider.notifier).signOut();
                      },
                      child: const Text('Sign out'),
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

                  const SizedBox(height: 20),
                  
                  // Admin Panel Link
                  TextButton.icon(
                    onPressed: () async {
                      final url = Uri.parse(Uri.base.origin);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      } else {
                         if (mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Could not launch Admin Panel')),
                           );
                         }
                      }
                    },
                    icon: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                    label: const Text('Access Admin Panel'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey[600],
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

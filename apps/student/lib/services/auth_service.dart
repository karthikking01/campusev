import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

// State for the Login UI
enum LoginStep { emailInput, otpInput, loading, success, error }

class LoginState {
  final LoginStep step;
  final String? error;
  final String? email;

  LoginState({required this.step, this.error, this.email});

  LoginState copyWith({LoginStep? step, String? error, String? email}) {
    return LoginState(
      step: step ?? this.step,
      error: error,
      email: email ?? this.email,
    );
  }
}

class AuthNotifier extends StateNotifier<LoginState> {
  AuthNotifier() : super(LoginState(step: LoginStep.emailInput));

  String? _generatedOtp;

  Future<void> sendOtp(String email) async {
    if (!email.endsWith('@nitj.ac.in')) {
      state = LoginState(
          step: LoginStep.emailInput, error: 'Email must end with @nitj.ac.in');
      return;
    }

    state = LoginState(step: LoginStep.loading);

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    // Generate 6-digit OTP
    final rng = Random();
    _generatedOtp = (100000 + rng.nextInt(900000)).toString();

    // Print to console (Simulated SMS/Email)
    debugPrint('==========================================');
    debugPrint('          Your OTP is: $_generatedOtp');
    debugPrint('==========================================');

    state = LoginState(step: LoginStep.otpInput, email: email);
  }

  Future<void> verifyOtp(String otp) async {
    if (state.step != LoginStep.otpInput) return;

    state = state.copyWith(step: LoginStep.loading);

    await Future.delayed(const Duration(milliseconds: 500));

    if (otp == _generatedOtp) {
      try {
        await FirebaseAuth.instance.signInAnonymously();
        state = LoginState(step: LoginStep.success, email: state.email);
      } catch (e) {
        state = LoginState(
            step: LoginStep.otpInput,
            email: state.email,
            error: 'Failed to sign in: $e');
      }
    } else {
      state = LoginState(
          step: LoginStep.otpInput, email: state.email, error: 'Invalid OTP');
    }
  }

  Future<void> signInWithGoogle() async {
    state = LoginState(step: LoginStep.loading);
    try {
      // Google Sign-In is not supported on Linux
      if (defaultTargetPlatform.toString().contains('linux')) {
        state = LoginState(
            step: LoginStep.emailInput,
            error: 'Google Sign-In is not available on this platform');
        return;
      }

      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      if (googleUser == null) {
        // User canceled
        state = LoginState(step: LoginStep.emailInput);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      state = LoginState(step: LoginStep.success, email: googleUser.email);
    } catch (e) {
      state = LoginState(
          step: LoginStep.emailInput, error: 'Google Sign-In failed: $e');
    }
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    try {
      await GoogleSignIn().signOut();
    } catch (e) {
      // Ignore
    }
    state = LoginState(step: LoginStep.emailInput);
  }

  void reset() {
    state = LoginState(step: LoginStep.emailInput);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, LoginState>((ref) {
  return AuthNotifier();
});

final authStateChangesProvider = StreamProvider<User?>((ref) {
  // Firebase is not available on Linux, return null stream
  if (defaultTargetPlatform.toString().contains('linux')) {
    return Stream.value(null);
  }
  return FirebaseAuth.instance.authStateChanges();
});

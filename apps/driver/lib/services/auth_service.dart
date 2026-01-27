import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

// State for the Login UI
enum LoginStep { emailInput, otpInput, nameInput, loading, selectDriverType, success, error }

// Driver type enum
enum DriverType { ev, ambulance }

class LoginState {
  final LoginStep step;
  final String? error;
  final String? email;
  final DriverType? driverType;
  final String? otp;

  LoginState({required this.step, this.error, this.email, this.driverType, this.otp});

  LoginState copyWith({LoginStep? step, String? error, String? email, DriverType? driverType, String? otp}) {
    return LoginState(
      step: step ?? this.step,
      error: error,
      email: email ?? this.email,
      driverType: driverType ?? this.driverType,
      otp: otp ?? this.otp,
    );
  }
}

class AuthNotifier extends StateNotifier<LoginState> {
  AuthNotifier() : super(LoginState(step: LoginStep.emailInput)) {
    // Listen for existing auth session
    _checkExistingAuth();
  }

  String? _generatedOtp;

  /// Check if user is already authenticated from a previous session
  /// Uses authStateChanges to properly wait for Firebase to load persisted session
  Future<void> _checkExistingAuth() async {
    // Wait a brief moment for Firebase to initialize
    await Future.delayed(const Duration(milliseconds: 100));
    
    // Check current user after Firebase has initialized
    final currentUser = FirebaseAuth.instance.currentUser;
    debugPrint('_checkExistingAuth: currentUser = $currentUser');
    debugPrint('_checkExistingAuth: current step = ${state.step}');
    
    if (currentUser != null && state.step == LoginStep.emailInput) {
      // User is already signed in, show driver type selection
      debugPrint('_checkExistingAuth: Found existing user, showing driver type selection');
      state = LoginState(
        step: LoginStep.selectDriverType,
        email: currentUser.email,
      );
    }
  }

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

    debugPrint('==========================================');

    state = LoginState(step: LoginStep.otpInput, email: email, otp: _generatedOtp);
  }

  Future<void> verifyOtp(String otp) async {
    debugPrint('verifyOtp called with otp: $otp');
    debugPrint('verifyOtp: current step = ${state.step}');
    debugPrint('verifyOtp: expected otp = $_generatedOtp');
    
    if (state.step != LoginStep.otpInput) {
      debugPrint('verifyOtp: Not in otpInput step, returning');
      return;
    }

    state = state.copyWith(step: LoginStep.loading);
    debugPrint('verifyOtp: Set state to loading');

    await Future.delayed(const Duration(milliseconds: 500));

    if (otp == _generatedOtp) {
      debugPrint('verifyOtp: OTP matches!');
      try {
        debugPrint('verifyOtp: Calling signInAnonymously...');
        await FirebaseAuth.instance.signInAnonymously();
        debugPrint('verifyOtp: signInAnonymously SUCCESS');
        
        // Check if name exists
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(state.email).get();
        if (userDoc.exists && userDoc.data()!.containsKey('name') && userDoc.data()!['name'] != null && userDoc.data()!['name'].toString().isNotEmpty) {
           // Go to driver type selection instead of success
           state = LoginState(step: LoginStep.selectDriverType, email: state.email);
           debugPrint('verifyOtp: Set state to selectDriverType');
        } else {
           state = LoginState(step: LoginStep.nameInput, email: state.email);
           debugPrint('verifyOtp: Set state to nameInput');
        }
      } catch (e) {
        debugPrint('verifyOtp: signInAnonymously FAILED: $e');
        state = LoginState(
            step: LoginStep.otpInput,
            email: state.email,
            error: 'Failed to sign in: $e');
      }
    } else {
      debugPrint('verifyOtp: OTP does not match');
      state = LoginState(
          step: LoginStep.otpInput, email: state.email, error: 'Invalid OTP');
    }
  }

  Future<void> updateName(String name) async {
    state = state.copyWith(step: LoginStep.loading);
    try {
      await FirebaseFirestore.instance.collection('users').doc(state.email).set({
        'name': name,
        'email': state.email,
        'role': 'driver',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      state = LoginState(step: LoginStep.selectDriverType, email: state.email);
    } catch (e) {
      state = LoginState(
        step: LoginStep.nameInput,
        email: state.email,
        error: 'Failed to update name: $e',
      );
    }
  }

  Future<void> signInWithGoogle() async {
    state = LoginState(step: LoginStep.loading);
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      if (googleUser == null) {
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
      // Go to driver type selection instead of success
      state = LoginState(step: LoginStep.selectDriverType, email: googleUser.email);
    } catch (e) {
      state = LoginState(
          step: LoginStep.emailInput, error: 'Google Sign-In failed: $e');
    }
  }

  /// Set the driver type after authentication
  void setDriverType(DriverType type) {
    state = state.copyWith(step: LoginStep.success, driverType: type);
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    try {
      await GoogleSignIn().signOut();
    } catch (e) {
      // Ignore errors if not signed in with Google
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
  return FirebaseAuth.instance.authStateChanges();
});

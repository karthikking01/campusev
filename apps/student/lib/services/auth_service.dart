import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_models/shared_models.dart';

// State for the Login UI
enum LoginStep { emailInput, otpInput, nameInput, loading, success, error }

class LoginState {
  final LoginStep step;
  final String? error;
  final String? email;
  final String? otp;

  LoginState({required this.step, this.error, this.email, this.otp});

  LoginState copyWith({LoginStep? step, String? error, String? email, String? otp}) {
    return LoginState(
      step: step ?? this.step,
      error: error,
      email: email ?? this.email,
      otp: otp ?? this.otp,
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

    debugPrint('==========================================');

    state = LoginState(step: LoginStep.otpInput, email: email, otp: _generatedOtp);
  }

  Future<void> verifyOtp(String otp) async {
    if (state.step != LoginStep.otpInput) return;

    state = state.copyWith(step: LoginStep.loading);

    await Future.delayed(const Duration(milliseconds: 500));

    if (otp == _generatedOtp) {
      try {
        await FirebaseAuth.instance.signInAnonymously();
        
        // Check if name exists
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(state.email).get();
        if (userDoc.exists && userDoc.data()!.containsKey('name') && userDoc.data()!['name'] != null && userDoc.data()!['name'].toString().isNotEmpty) {
           state = LoginState(step: LoginStep.success, email: state.email);
        } else {
           state = LoginState(step: LoginStep.nameInput, email: state.email);
        }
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

  Future<void> updateName(String name) async {
    state = state.copyWith(step: LoginStep.loading);
    try {
      await FirebaseFirestore.instance.collection('users').doc(state.email).set({
        'name': name,
        'email': state.email,
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      state = LoginState(step: LoginStep.success, email: state.email);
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

final userStreamProvider = StreamProvider<UserModel?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      return FirebaseFirestore.instance
          .collection('users')
          .doc(user.email) // Using email as ID for students as per conventions in this project (or uid if email is not ID)
          // Wait, RideService uses email? No, ride service cancelRide uses `_updateTrustScore(studentId)`.
          // `BookingScreen` uses `userEmail.split('@')[0]` as name.
          // RideService implementation: `_firestore.collection('users').doc(studentId)`.
          // In `BookingScreen`: `studentId` is set to `userEmail`.
          // So the User ID is the EMAIL.
          // CAUTION: Firebase Auth UIDs are not emails. But the legacy code (or current convention) seems to use Email.
          // Let's check `requestRide` in BookingScreen.
          // `studentId: userEmail`.
          // So yes, we should look up by Email.
          .snapshots()
          .map((snapshot) {
            if (!snapshot.exists) return null;
            return UserModel.fromMap(snapshot.data()!, snapshot.id);
          });
    },
    loading: () => const Stream.empty(),
    error: (_, __) => const Stream.empty(),
  );
});

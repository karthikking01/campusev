import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_models/shared_models.dart';
import 'firebase_options.dart';
import 'presentation/screens/ride_tracking_screen.dart';
import 'presentation/screens/login_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: CampusEvDriverApp()));
}

final _routerProvider = Provider<GoRouter>((ref) {
  final authStateAsync = ref.watch(authStateChangesProvider);
  final loginState = ref.watch(authProvider);
  
  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true, // Enable GoRouter debug logging
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const RideTrackingScreen(),
      ),
    ],
    redirect: (context, state) {
      debugPrint('=== ROUTER REDIRECT ===');
      debugPrint('authStateAsync.isLoading: ${authStateAsync.isLoading}');
      debugPrint('authStateAsync.value: ${authStateAsync.value}');
      debugPrint('loginState.step: ${loginState.step}');
      debugPrint('current path: ${state.uri.path}');
      
      if (authStateAsync.isLoading) {
        debugPrint('-> Auth loading, returning null');
        return null;
      }

      final isLoggedIn = authStateAsync.value != null;
      final isLoggingIn = state.uri.path == '/login';
      
      // Check if driver type selection is complete
      final hasSelectedDriverType = loginState.step == LoginStep.success;
      
      debugPrint('isLoggedIn: $isLoggedIn, isLoggingIn: $isLoggingIn, hasSelectedDriverType: $hasSelectedDriverType');

      // Not logged in -> go to login
      if (!isLoggedIn && !isLoggingIn) {
        debugPrint('-> Not logged in, redirecting to /login');
        return '/login';
      }
      
      // Logged in but hasn't selected driver type -> stay on login screen
      if (isLoggedIn && !hasSelectedDriverType && !isLoggingIn) {
        debugPrint('-> Logged in but no driver type, redirecting to /login');
        return '/login';
      }
      
      // Fully authenticated with driver type selected -> go to queue
      if (isLoggedIn && hasSelectedDriverType && isLoggingIn) {
        debugPrint('-> Fully authenticated, redirecting to /');
        return '/';
      }

      debugPrint('-> No redirect needed');
      return null;
    },
  );
});

class CampusEvDriverApp extends ConsumerWidget {
  const CampusEvDriverApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    
    return MaterialApp.router(
      title: 'CampusEV Driver',
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/finance_provider.dart';
import 'screens/splash_screen.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseError = await _initializeFirebase();
  runApp(SpendSnapApp(firebaseError: firebaseError));
}

Future<String?> _initializeFirebase() async {
  try {
    if (Firebase.apps.isNotEmpty) return null;

    final options = AppFirebaseOptions.currentPlatform;
    if (options != null) {
      await Firebase.initializeApp(options: options);
      return null;
    }

    if (kIsWeb) {
      return 'Firebase config is missing. Run FlutterFire CLI or pass Firebase values with --dart-define.';
    }

    await Firebase.initializeApp();
    return null;
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
    return 'Firebase could not be initialized. Check your project config and try again.';
  }
}

class SpendSnapApp extends StatelessWidget {
  const SpendSnapApp({super.key, this.firebaseError});

  final String? firebaseError;

  @override
  Widget build(BuildContext context) {
    if (firebaseError != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SpendSnap',
        theme: AppTheme.dark,
        home: FirebaseSetupScreen(message: firebaseError!),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SpendSnap',
        theme: AppTheme.dark,
        home: const SplashScreen(),
      ),
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_balance_wallet_rounded, size: 72),
                const SizedBox(height: 24),
                Text(
                  'Firebase setup needed',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

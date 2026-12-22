import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/routes/app_router.dart';
import 'config/theme/app_theme.dart';
import 'core/di/injection.dart';
import 'core/services/fcm_service.dart';
import 'core/utils/logger.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';

// 🔔 Background message handler - MUST be top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // ignore: avoid_print
  print('🔔 Background message: ${message.notification?.title}');
}

/// Auto-subscribe to FCM topics if user is logged in
/// This runs ONCE on app start to ensure all users are subscribed
Future<void> _autoSubscribeToFCMTopics() async {
  try {
    // Check if user is logged in
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('[MAIN] ⚠️ No user logged in, skipping FCM auto-subscribe');
      return;
    }

    print('[MAIN] 🔔 User logged in: ${currentUser.uid}, checking subscription...');

    // Get user document from Firestore to know the role
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();

    if (!userDoc.exists) {
      print('[MAIN] ⚠️ User document not found in Firestore');
      return;
    }

    final userData = userDoc.data();
    final role = userData?['role'] as String?;

    if (role == null) {
      print('[MAIN] ⚠️ User role not found');
      return;
    }

    print('[MAIN] 🔔 Auto-subscribing user to FCM topics (role: $role)...');

    // Subscribe to topics
    await FCMService().autoSubscribeToTopics(
      userId: currentUser.uid,
      role: role,
    );

    print('[MAIN] ✅ Auto-subscribe completed successfully');
  } catch (e) {
    print('[MAIN] ❌ Error in auto-subscribe: $e');
    // Don't throw - this shouldn't block app startup
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // ✅ Initialize Firebase without explicit options (uses google-services.json automatically)
    await Firebase.initializeApp();
    
    // 🔔 Initialize FCM background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // 🔔 Initialize FCM Service
    await FCMService().initialize();
    
    // 🔔 Auto-subscribe to FCM topics if user is logged in
    await _autoSubscribeToFCMTopics();
    
    // ✅ Enable Firestore offline persistence for better UX
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    
    AppLogger.info('Firebase initialized successfully with offline persistence');
    AppLogger.info('FCM Service initialized successfully');
  } catch (e, stackTrace) {
    AppLogger.error('Failed to initialize Firebase', e);
    // ⚠️ Log full error details for debugging
    // ignore: avoid_print
    print('Firebase initialization error: $e');
    // ignore: avoid_print
    print('Stack trace: $stackTrace');
    // Don't throw - app can still work in offline mode
  }

  await setupInjection();
  AppLogger.info('Dependency injection setup complete');

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // ✅ Run app directly without DevicePreview
  runApp(const ProfZoneApp());
}

class ProfZoneApp extends StatelessWidget {
  const ProfZoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => getIt<AuthCubit>(),
          lazy: false, // Load immediately
        ),
      ],
      child: MaterialApp.router(
        title: 'ProfZone',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: AppRouter.router,
        
        // RTL Configuration for Arabic
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [
          Locale('ar', 'EG'), // Arabic (Egypt)
          Locale('en', 'US'), // English (fallback)
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

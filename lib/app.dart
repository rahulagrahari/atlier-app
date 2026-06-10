import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/auth/auth_provider.dart';
import 'core/auth/clerk_service.dart';
import 'core/constants.dart';
import 'screens/add_url_screen.dart';
import 'screens/home_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/splash_screen.dart';

class CompoundingMindApp extends StatefulWidget {
  const CompoundingMindApp({super.key});

  @override
  State<CompoundingMindApp> createState() => _CompoundingMindAppState();
}

class _CompoundingMindAppState extends State<CompoundingMindApp> {
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider(ClerkService());
    _auth.initialize();

    _router = GoRouter(
      initialLocation: '/splash',
      refreshListenable: _auth,
      redirect: _redirect,
      routes: [
        GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/sign-in', builder: (_, __) => const SignInScreen()),
        GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: '/add-url',
          pageBuilder: (_, __) => const MaterialPage(
            fullscreenDialog: true,
            child: AddUrlScreen(),
          ),
        ),
      ],
    );
  }

  String? _redirect(BuildContext context, GoRouterState state) {
    // Splash manages its own navigation — don't interrupt it
    if (state.matchedLocation == '/splash') return null;

    if (!_auth.isInitialized) return null;

    final signedIn = _auth.isSignedIn;
    final loc = state.matchedLocation;

    if (!signedIn && loc != '/sign-in') return '/sign-in';
    if (signedIn && loc == '/sign-in') return '/home';
    return null;
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _auth,
      child: MaterialApp.router(
        title: 'CompoundingMind',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primaryGreen,
            brightness: Brightness.dark,
            surface: AppColors.surface,
          ),
          dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.background,
            elevation: 0,
            iconTheme: IconThemeData(color: AppColors.textPrimary),
            titleTextStyle: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.black,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
            ),
            labelStyle: const TextStyle(color: AppColors.textSecondary),
            hintStyle: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        routerConfig: _router,
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/auth/auth_provider.dart';
import '../core/constants.dart';
import '../widgets/app_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    _scheduleNavigation();
  }

  Future<void> _scheduleNavigation() async {
    final auth = context.read<AuthProvider>();
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 2400)),
      _waitForAuth(auth),
    ]);
    if (!mounted) return;
    context.go(auth.isSignedIn ? '/home' : '/sign-in');
  }

  Future<void> _waitForAuth(AuthProvider auth) async {
    if (auth.isInitialized) return;
    final completer = Completer<void>();
    void listener() {
      if (auth.isInitialized && !completer.isCompleted) completer.complete();
    }
    auth.addListener(listener);
    await completer.future;
    auth.removeListener(listener);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const _BackgroundIcons(),
          FadeTransition(
            opacity: _fade,
            child: SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  const AppLogo(size: 92),
                  const SizedBox(height: 36),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -1.2,
                        ),
                        children: [
                          TextSpan(
                            text: 'Never lose what\n',
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                          TextSpan(
                            text: 'you learn.',
                            style: TextStyle(color: AppColors.primaryGreen),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 52),
                    child: Text(
                      'Auto-compiled into one growing wiki.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.1,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primaryGreen.withOpacity(0.35),
                      ),
                    ),
                    child: const Text(
                      'Now in early access',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      valueColor: AlwaysStoppedAnimation(AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(height: 44),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackgroundIcons extends StatelessWidget {
  const _BackgroundIcons();

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;

    return Stack(
      children: [
        _pos(top: h * 0.07, left: w * 0.06, child: _faIcon(FontAwesomeIcons.youtube, const Color(0xFFFF0000))),
        _pos(top: h * 0.11, right: w * 0.08, child: _faIcon(FontAwesomeIcons.instagram, const Color(0xFFE4405F))),
        _pos(top: h * 0.20, right: w * 0.04, child: _faIcon(FontAwesomeIcons.redditAlien, const Color(0xFFFF4500))),
        _pos(top: h * 0.30, left: w * 0.04, child: _faIcon(FontAwesomeIcons.spotify, const Color(0xFF1DB954))),
        _pos(top: h * 0.14, left: w * 0.78, child: _faIcon(FontAwesomeIcons.linkedin, const Color(0xFF0A66C2))),
        _pos(top: h * 0.25, right: w * 0.10, child: _faIcon(FontAwesomeIcons.xTwitter, Colors.white)),
        _pos(top: h * 0.70, left: w * 0.05, child: _faIcon(FontAwesomeIcons.twitter, const Color(0xFF1DA1F2))),
        _pos(top: h * 0.74, right: w * 0.06, child: _faIcon(FontAwesomeIcons.medium, Colors.white)),
        _pos(top: h * 0.81, left: w * 0.12, child: _faIcon(FontAwesomeIcons.github, Colors.white)),
        _pos(top: h * 0.85, right: w * 0.18, child: _faIcon(FontAwesomeIcons.tiktok, Colors.white)),
        _pos(top: h * 0.08, left: w * 0.46, child: Icon(Icons.podcasts, size: 20, color: const Color(0xFF9B59B6).withOpacity(0.13))),
      ],
    );
  }

  Widget _faIcon(IconData icon, Color color) =>
      FaIcon(icon, size: 20, color: color.withOpacity(0.13));

  Widget _pos({double? top, double? bottom, double? left, double? right, required Widget child}) =>
      Positioned(top: top, bottom: bottom, left: left, right: right, child: child);
}

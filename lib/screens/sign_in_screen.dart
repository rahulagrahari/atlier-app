import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/auth/auth_provider.dart';
import '../core/constants.dart';
import '../widgets/app_logo.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  String? _loadingStrategy;

  Future<void> _signIn(String strategy) async {
    if (_loadingStrategy != null) return;
    setState(() => _loadingStrategy = strategy);

    final auth = context.read<AuthProvider>();
    final success = await auth.signInWithOAuth(strategy);

    if (!mounted) return;
    setState(() => _loadingStrategy = null);

    if (!success && auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign in failed: ${auth.error}'),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } else if (success) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Vivid green top accent line
            Container(
              height: 3,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryGreen, Color(0xFF00A87A)],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 52),

                    // Logo mark
                    const Center(child: AppLogo(size: 80)),

                    const SizedBox(height: 28),

                    // Brand name
                    const Text(
                      'CompoundingMind',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Never lose what you learn.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.primaryGreen,
                        letterSpacing: 0.1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 52),

                    // Divider label
                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppColors.border)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'SIGN IN WITH',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: AppColors.border)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    _SocialButton(
                      label: 'Continue with Google',
                      icon: FontAwesomeIcons.google,
                      iconColor: const Color(0xFFDB4437),
                      isLoading: _loadingStrategy == 'oauth_google',
                      onTap: () => _signIn('oauth_google'),
                    ),
                    const SizedBox(height: 12),

                    _SocialButton(
                      label: 'Continue with Facebook',
                      icon: FontAwesomeIcons.facebook,
                      iconColor: const Color(0xFF1877F2),
                      isLoading: _loadingStrategy == 'oauth_facebook',
                      onTap: () => _signIn('oauth_facebook'),
                    ),
                    const SizedBox(height: 12),

                    _SocialButton(
                      label: 'Continue with LinkedIn',
                      icon: FontAwesomeIcons.linkedin,
                      iconColor: const Color(0xFF0A66C2),
                      isLoading: _loadingStrategy == 'oauth_linkedin_oidc',
                      onTap: () => _signIn('oauth_linkedin_oidc'),
                    ),

                    const SizedBox(height: 40),

                    // Feature chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _FeatureChip(icon: Icons.bookmark_rounded, label: 'Save links'),
                        const SizedBox(width: 12),
                        _FeatureChip(icon: Icons.auto_awesome, label: 'Extract insights'),
                        const SizedBox(width: 12),
                        _FeatureChip(icon: Icons.trending_up_rounded, label: 'Grow smarter'),
                      ],
                    ),

                    const SizedBox(height: 36),

                    const Text(
                      'By continuing you agree to our Terms of Service and Privacy Policy.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final bool isLoading;
  final VoidCallback onTap;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: AnimatedOpacity(
        opacity: isLoading ? 0.6 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: isLoading
              ? const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.primaryGreen),
                    ),
                  ),
                )
              : Row(
                  children: [
                    FaIcon(icon, color: iconColor, size: 20),
                    const Spacer(),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 20),
                  ],
                ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.primaryGreen),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

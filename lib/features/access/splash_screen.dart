import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _scale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
    _routeNext();
  }

  Future<void> _routeNext() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    if (SupabaseService.currentSession != null) {
      ref.read(authProvider.notifier).loginSuccess(isSupabase: true);
      await ref.read(supabaseSyncProvider).syncFromCloud();
      if (!mounted) return;
      context.go('/');
      return;
    }
    final auth = ref.read(authProvider);
    final settings = ref.read(settingsProvider);
    if (!auth.hasCompletedOnboarding) {
      context.go('/onboarding');
    } else if (!auth.isLoggedIn) {
      context.go('/login');
    } else if (settings.biometricEnabled && !auth.isBiometricUnlocked) {
      context.go('/biometric-lock');
    } else {
      context.go('/');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              children: [
                const Spacer(),
                FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 176,
                          height: 176,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                zc.primary.withValues(alpha: 0.24),
                                zc.primary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const ZetraxLogoMark(size: 80),
                            const SizedBox(height: 24),
                            Text(
                              'zetrax',
                              style: TextStyle(
                                fontSize: 32,
                                height: 40 / 32,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Uang tertata. Hidup lebih tenang.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                height: 24 / 16,
                                color: zc.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Dibuat untuk langkah finansialmu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 16 / 13,
                    color: zc.muted,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

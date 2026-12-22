import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;
  bool _notifGranted = false;
  bool _micGranted = false;
  bool _cameraGranted = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      ref.read(authProvider.notifier).completeOnboarding();
      context.go('/login');
    }
  }

  void _skipToLogin() {
    ref.read(authProvider.notifier).completeOnboarding();
    context.go('/login');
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const ZetraxLogoMark(size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'zetrax',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: _skipToLogin,
                          child: Text(
                            'Lewati',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: zc.primaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (i) => setState(() => _page = i),
                        children: [
                          _SlideOverview(),
                          _SlideVoiceAndScan(),
                          _SlideControl(),
                          _SlidePermissions(
                            notifGranted: _notifGranted,
                            micGranted: _micGranted,
                            cameraGranted: _cameraGranted,
                            onToggleNotif: () =>
                                setState(() => _notifGranted = !_notifGranted),
                            onToggleMic: () =>
                                setState(() => _micGranted = !_micGranted),
                            onToggleCam: () =>
                                setState(() => _cameraGranted = !_cameraGranted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: List.generate(4, (i) {
                        final active = i == _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 8),
                          width: active ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active ? zc.primary : zc.border,
                            borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    ZetraxButton(
                      label: _page == 3 ? 'Mulai sekarang' : 'Lanjut',
                      onPressed: _next,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: TextButton(
                        onPressed: _skipToLogin,
                        child: Text(
                          'Sudah punya akun? Masuk',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: zc.primaryText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideOverview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZetraxGlassSurface(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total saldo',
                    style: TextStyle(fontSize: 13, color: zc.muted)),
                const SizedBox(height: 12),
                Text(
                  'Rp 12.840.500',
                  style: TextStyle(
                    fontSize: 32,
                    height: 40 / 32,
                    fontWeight: FontWeight.w600,
                    color: zc.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '↗  +Rp 1.240.000 bulan ini',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: zc.incomeText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ZetraxCard(
              padding: const EdgeInsets.all(ZetraxSpace.s16),
              child: Row(
                children: [
                  Text('↗',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: zc.expenseText)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kopi sore',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: zc.text)),
                        Text('Rp 28.000 · Makanan & minuman',
                            style: TextStyle(fontSize: 13, color: zc.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            '01 / PAHAMI UANGMU',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Semua uangmu.\nSatu pandangan.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pantau saldo, pemasukan, dan pengeluaran. Biar keputusan kecil terasa lebih pasti.',
            style: TextStyle(fontSize: 16, height: 24 / 16, color: zc.muted),
          ),
        ],
      ),
    );
  }
}

class _SlideVoiceAndScan extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZetraxGlassSurface(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: zc.tint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.mic_rounded, color: zc.primaryText),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '“Tadi beli kopi 25 ribu pakai GoPay”',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: zc.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: zc.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Makanan · GoPay',
                          style: TextStyle(fontSize: 13, color: zc.muted)),
                      Text(
                        '−Rp 25.000',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: zc.expenseText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            '02 / SUPER CEPAT',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bicara atau foto.\nTercatat otomatis.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Catat lewat suara kurang dari 5 detik atau pindai struk belanja dengan AI sebelum disimpan.',
            style: TextStyle(fontSize: 16, height: 24 / 16, color: zc.muted),
          ),
        ],
      ),
    );
  }
}

class _SlideControl extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZetraxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Dana darurat',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: zc.text)),
                    Text('50%',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: zc.primaryText)),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                  child: LinearProgressIndicator(
                    value: 0.5,
                    minHeight: 8,
                    backgroundColor: zc.raised,
                    valueColor: AlwaysStoppedAnimation(zc.primary),
                  ),
                ),
                const SizedBox(height: 10),
                Text('Rp 7.500.000 dari Rp 15.000.000',
                    style: TextStyle(fontSize: 13, color: zc.muted)),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            '03 / DISIPLIN KEUANGAN',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Target & cicilan\nterjaga rapi.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Dapatkan pengingat jatuh tempo H-3, diskusi keuangan lewat chat, dan tanya Asisten AI kapan saja.',
            style: TextStyle(fontSize: 16, height: 24 / 16, color: zc.muted),
          ),
        ],
      ),
    );
  }
}

class _SlidePermissions extends StatelessWidget {
  const _SlidePermissions({
    required this.notifGranted,
    required this.micGranted,
    required this.cameraGranted,
    required this.onToggleNotif,
    required this.onToggleMic,
    required this.onToggleCam,
  });

  final bool notifGranted;
  final bool micGranted;
  final bool cameraGranted;
  final VoidCallback onToggleNotif;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleCam;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'IZIN APLIKASI',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Aktifkan bila\nkamu siap.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Semua izin bersifat opsional dan dapat diubah kapan saja di Pengaturan.',
            style: TextStyle(fontSize: 16, height: 24 / 16, color: zc.muted),
          ),
          const SizedBox(height: 20),
          _PermissionCard(
            icon: Icons.notifications_rounded,
            title: 'Notifikasi',
            subtitle: 'Pengingat cicilan H-3, target tabungan, dan pesan.',
            granted: notifGranted,
            onTap: onToggleNotif,
          ),
          const SizedBox(height: 12),
          _PermissionCard(
            icon: Icons.mic_rounded,
            title: 'Mikrofon',
            subtitle: 'Hanya aktif saat kamu menekan rekam transaksi suara.',
            granted: micGranted,
            onTap: onToggleMic,
          ),
          const SizedBox(height: 12),
          _PermissionCard(
            icon: Icons.camera_alt_rounded,
            title: 'Kamera',
            subtitle: 'Memindai struk belanja dan foto profil.',
            granted: cameraGranted,
            onTap: onToggleCam,
          ),
        ],
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return ZetraxCard(
      padding: const EdgeInsets.all(ZetraxSpace.s16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: zc.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: zc.primaryText),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: zc.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: zc.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: granted ? zc.tint : zc.raised,
              borderRadius: BorderRadius.circular(ZetraxRadius.pill),
              border: Border.all(color: granted ? zc.primary : zc.border),
            ),
            child: Text(
              granted ? '✓ Aktif' : 'Izinkan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: granted ? zc.primaryText : zc.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

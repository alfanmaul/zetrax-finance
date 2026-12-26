import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/supabase_config.dart';
import '../../core/services/supabase_service.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final profile = ref.watch(profileProvider);
    final settings = ref.watch(settingsProvider);

    final themeLabel = switch (settings.themeMode) {
      ZetraxThemeMode.light => 'Terang',
      ZetraxThemeMode.dark => 'Gelap',
      ZetraxThemeMode.system => 'Ikuti sistem',
    };

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: settings.reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.chevron_left_rounded,
                            size: 28, color: zc.text),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Pengaturan',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Atur Zetrax agar pas untukmu.',
                    style: TextStyle(fontSize: 13, color: zc.muted),
                  ),
                  const SizedBox(height: 16),

                  // Account summary card
                  ZetraxCard(
                    color: zc.tint,
                    padding: const EdgeInsets.all(ZetraxSpace.s16),
                    onTap: () => context.push('/profile'),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: zc.primary,
                          child: Text(
                            profile.displayName.isEmpty
                                ? 'A'
                                : profile.displayName[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: zc.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.displayName,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: zc.text,
                                ),
                              ),
                              Text(
                                profile.email,
                                style:
                                    TextStyle(fontSize: 13, color: zc.muted),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: zc.muted),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  _SupabaseStatusCard(
                    isSupabaseSession: ref.watch(authProvider).isSupabaseSession,
                  ),
                  const SizedBox(height: 16),

                  _SettingsGroupTile(
                    title: 'Umum',
                    subtitle:
                        '${settings.languageCode == 'id' ? 'Bahasa Indonesia' : 'English'} · ${settings.primaryCurrency}',
                    onTap: () => _openGeneralSheet(context, ref),
                  ),
                  const SizedBox(height: 10),
                  _SettingsGroupTile(
                    title: 'Tampilan',
                    subtitle: '$themeLabel · ${settings.accent.label}',
                    onTap: () => _openAppearanceSheet(context, ref),
                  ),
                  const SizedBox(height: 10),
                  _SettingsGroupTile(
                    title: 'Notifikasi',
                    subtitle: 'Cicilan, tujuan, pesan & jam tenang',
                    onTap: () => _openNotificationsSheet(context, ref),
                  ),
                  const SizedBox(height: 10),
                  _SettingsGroupTile(
                    title: 'Keamanan',
                    subtitle: 'PIN, biometrik & tampilan saldo',
                    onTap: () => _openSecuritySheet(context, ref),
                  ),
                  const SizedBox(height: 10),
                  _SettingsGroupTile(
                    title: 'Data',
                    subtitle: 'Ekspor data, cadangan & hapus akun',
                    onTap: () => _openDataSheet(context, ref),
                  ),
                  const SizedBox(height: 10),
                  _SettingsGroupTile(
                    title: 'Tentang',
                    subtitle: 'Versi 1.1.0 · Privasi & bantuan',
                    onTap: () => _openAboutSheet(context),
                  ),
                  const SizedBox(height: 24),
                  ZetraxButton(
                    label: 'Keluar akun',
                    emphasis: ZetraxButtonEmphasis.secondary,
                    onPressed: () {
                      AdaptiveAlertDialog.show(
                        context: context,
                        title: 'Keluar akun?',
                        message: 'Kamu dapat masuk kembali kapan saja.',
                        actions: [
                          AlertAction(
                            title: 'Batal',
                            style: AlertActionStyle.cancel,
                            onPressed: () {},
                          ),
                          AlertAction(
                            title: 'Keluar',
                            style: AlertActionStyle.destructive,
                            onPressed: () {
                              ref.read(authProvider.notifier).logout();
                              context.go('/login');
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openGeneralSheet(BuildContext context, WidgetRef ref) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium],
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(settingsProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Umum',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 16),
                  Text('Bahasa',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ZetraxChip(
                        label: 'Indonesia',
                        selected: s.languageCode == 'id',
                        onTap: () => ref
                            .read(settingsProvider.notifier)
                            .update((c) => c.copyWith(languageCode: 'id')),
                      ),
                      ZetraxChip(
                        label: 'English',
                        selected: s.languageCode == 'en',
                        onTap: () => ref
                            .read(settingsProvider.notifier)
                            .update((c) => c.copyWith(languageCode: 'en')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Mata uang utama',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['IDR', 'USD', 'SGD'].map((cCode) {
                      return ZetraxChip(
                        label: cCode,
                        selected: s.primaryCurrency == cCode,
                        onTap: () => ref
                            .read(settingsProvider.notifier)
                            .update((c) => c.copyWith(primaryCurrency: cCode)),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Hari pertama minggu',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Senin', 'Minggu'].map((d) {
                      return ZetraxChip(
                        label: d,
                        selected: s.firstDayOfWeek == d,
                        onTap: () => ref
                            .read(settingsProvider.notifier)
                            .update((c) => c.copyWith(firstDayOfWeek: d)),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openAppearanceSheet(BuildContext context, WidgetRef ref) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium, AdaptiveSheetDetent.large],
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(settingsProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tampilan',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 16),
                  Text('Mode tema',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 8),
                  AdaptiveSegmentedControl(
                    labels: const ['Sistem', 'Terang', 'Gelap'],
                    selectedIndex: switch (s.themeMode) {
                      ZetraxThemeMode.system => 0,
                      ZetraxThemeMode.light => 1,
                      ZetraxThemeMode.dark => 2,
                    },
                    onValueChanged: (i) {
                      final m = switch (i) {
                        1 => ZetraxThemeMode.light,
                        2 => ZetraxThemeMode.dark,
                        _ => ZetraxThemeMode.system,
                      };
                      ref
                          .read(settingsProvider.notifier)
                          .update((c) => c.copyWith(themeMode: m));
                    },
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 16),
                  Text('Warna aksen',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ZetraxAccent.values.map((a) {
                      return ZetraxChip(
                        label: a.label,
                        selected: s.accent == a,
                        onTap: () => ref
                            .read(settingsProvider.notifier)
                            .update((c) => c.copyWith(accent: a)),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  _SwitchRow(
                    label: 'Kurangi animasi (Reduce Motion)',
                    value: s.reduceMotion,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(reduceMotion: v)),
                  ),
                  _SwitchRow(
                    label: 'Permukaan solid (Reduce Transparency)',
                    value: s.reduceTransparency,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(reduceTransparency: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openNotificationsSheet(BuildContext context, WidgetRef ref) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium, AdaptiveSheetDetent.large],
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(settingsProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notifikasi',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 16),
                  _SwitchRow(
                    label: 'Izinkan semua notifikasi',
                    value: s.notifMaster,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(notifMaster: v)),
                  ),
                  _SwitchRow(
                    label: 'Pengingat cicilan',
                    value: s.notifInstallments,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(notifInstallments: v)),
                  ),
                  _SwitchRow(
                    label: 'Target tabungan & milestone',
                    value: s.notifGoals,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(notifGoals: v)),
                  ),
                  _SwitchRow(
                    label: 'Peringatan anggaran 80% / 100%',
                    value: s.notifBudgets,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(notifBudgets: v)),
                  ),
                  _SwitchRow(
                    label: 'Pesan chat baru',
                    value: s.notifChat,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(notifChat: v)),
                  ),
                  _SwitchRow(
                    label: 'Jam tenang (22.00 – 07.00)',
                    value: s.dndEnabled,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(dndEnabled: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openSecuritySheet(BuildContext context, WidgetRef ref) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium],
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(settingsProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Keamanan',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 16),
                  _SwitchRow(
                    label: 'Kunci biometrik (Face ID / Sidik jari)',
                    value: s.biometricEnabled,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(biometricEnabled: v)),
                  ),
                  _SwitchRow(
                    label: 'Kunci PIN aplikasi',
                    value: s.pinEnabled,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(pinEnabled: v)),
                  ),
                  _SwitchRow(
                    label: 'Sembunyikan saldo secara default',
                    value: s.hideBalance,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(hideBalance: v)),
                  ),
                  _SwitchRow(
                    label: 'Sembunyikan konten di app switcher',
                    value: s.hideInAppSwitcher,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(hideInAppSwitcher: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openDataSheet(BuildContext context, WidgetRef ref) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium],
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(settingsProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Data akun',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 16),
                  _SwitchRow(
                    label: 'Analitik produk anonim (tanpa nominal)',
                    value: s.analyticsEnabled,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update((c) => c.copyWith(analyticsEnabled: v)),
                  ),
                  const SizedBox(height: 12),
                  ZetraxButton(
                    label: 'Ekspor seluruh data (JSON/CSV)',
                    emphasis: ZetraxButtonEmphasis.secondary,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      context.push('/reports');
                    },
                  ),
                  const SizedBox(height: 12),
                  ZetraxButton(
                    label: 'Hapus akun permanen',
                    emphasis: ZetraxButtonEmphasis.destructive,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      AdaptiveAlertDialog.show(
                        context: context,
                        title: 'Hapus akun permanen?',
                        message:
                            'Seluruh riwayat transaksi, dompet, dan tujuan tabungan akan dihapus secara permanen.',
                        actions: [
                          AlertAction(
                            title: 'Batal',
                            style: AlertActionStyle.cancel,
                            onPressed: () {},
                          ),
                          AlertAction(
                            title: 'Hapus akun',
                            style: AlertActionStyle.destructive,
                            onPressed: () {
                              ref.read(authProvider.notifier).logout();
                              context.go('/login');
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openAboutSheet(BuildContext context) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium],
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(ZetraxSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tentang Zetrax',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: ctx.zc.text)),
              const SizedBox(height: 8),
              Text(
                'Zetrax v1.1.0 · Aplikasi manajemen keuangan pribadi dengan tampilan Liquid Glass adaptif.',
                style: TextStyle(fontSize: 15, color: ctx.zc.muted),
              ),
              const SizedBox(height: 16),
              Text(
                'Kepatuhan privasi: Data finansial terenkripsi dan berada di bawah kendali penuh pengguna sesuai UU PDP.',
                style: TextStyle(fontSize: 13, color: ctx.zc.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroupTile extends StatelessWidget {
  const _SettingsGroupTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return ZetraxCard(
      padding: const EdgeInsets.all(ZetraxSpace.s16),
      onTap: onTap,
      child: Row(
        children: [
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
          Icon(Icons.chevron_right_rounded, color: zc.muted),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 15, color: zc.text),
            ),
          ),
          const SizedBox(width: 12),
          AdaptiveSwitch(
            value: value,
            activeColor: zc.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SupabaseStatusCard extends StatefulWidget {
  const _SupabaseStatusCard({required this.isSupabaseSession});

  final bool isSupabaseSession;

  @override
  State<_SupabaseStatusCard> createState() => _SupabaseStatusCardState();
}

class _SupabaseStatusCardState extends State<_SupabaseStatusCard> {
  bool _checking = false;
  SupabaseConnectionCheckResult? _lastResult;

  Future<void> _runCheck() async {
    setState(() => _checking = true);
    final res = await SupabaseService.testConnection();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _lastResult = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final user = SupabaseService.currentUser;
    final sdkReady = SupabaseService.isInitialized;

    return ZetraxCard(
      padding: const EdgeInsets.all(ZetraxSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                sdkReady ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                size: 20,
                color: sdkReady ? zc.incomeText : zc.warningText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Koneksi Supabase',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: zc.text,
                  ),
                ),
              ),
              TextButton(
                onPressed: _checking ? null : _runCheck,
                child: Text(
                  _checking ? 'Menguji...' : 'Uji Koneksi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: zc.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Host: ${SupabaseConfig.projectHost}',
            style: TextStyle(fontSize: 13, color: zc.muted),
          ),
          const SizedBox(height: 2),
          Text(
            widget.isSupabaseSession && user != null
                ? 'Sesi aktif: ${user.email ?? user.id}'
                : 'Sesi saat ini: Mode Demo Lokal',
            style: TextStyle(fontSize: 13, color: zc.muted),
          ),
          if (_lastResult != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _lastResult!.ok
                    ? zc.income.withValues(alpha: 0.12)
                    : zc.expense.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _lastResult!.message,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _lastResult!.ok ? zc.incomeText : zc.expenseText,
                ),
              ),
            ),
          ],
          ValueListenableBuilder<String?>(
            valueListenable: SupabaseService.lastSyncError,
            builder: (context, syncErr, _) {
              if (syncErr == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: zc.expense.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Error sinkronisasi terakhir: $syncErr',
                    style: TextStyle(
                      fontSize: 12,
                      color: zc.expenseText,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

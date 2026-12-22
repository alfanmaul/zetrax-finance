import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const _bannerGradients = [
    [Color(0xFF15803D), Color(0xFF4ADE80)],
    [Color(0xFF0F766E), Color(0xFF2DD4BF)],
    [Color(0xFF1E3A8A), Color(0xFF60A5FA)],
  ];

  static const _avatarColors = [
    Color(0xFF16A34A),
    Color(0xFF0D9488),
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
  ];

  void _openEditProfile(BuildContext context, WidgetRef ref, UserProfile profile) {
    final nameCtrl = TextEditingController(text: profile.displayName);
    final userCtrl = TextEditingController(text: profile.username);
    final bioCtrl = TextEditingController(text: profile.bio);
    final statusCtrl = TextEditingController(text: profile.statusText);
    int avatarIdx = profile.avatarPresetIndex;
    int bannerIdx = profile.bannerPresetIndex;

    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.large],
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit profil',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Warna avatar',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ctx.zc.text)),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(_avatarColors.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () => setModal(() => avatarIdx = i),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _avatarColors[i],
                            shape: BoxShape.circle,
                            border: avatarIdx == i
                                ? Border.all(color: ctx.zc.text, width: 3)
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            nameCtrl.text.isEmpty
                                ? 'A'
                                : nameCtrl.text[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                Text('Tema sampul / banner',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ctx.zc.text)),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(_bannerGradients.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () => setModal(() => bannerIdx = i),
                        child: Container(
                          width: 72,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: LinearGradient(colors: _bannerGradients[i]),
                            border: bannerIdx == i
                                ? Border.all(color: ctx.zc.text, width: 2.5)
                                : null,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                ZetraxInput(label: 'Nama tampilan', controller: nameCtrl),
                const SizedBox(height: 12),
                ZetraxInput(label: 'Username', controller: userCtrl),
                const SizedBox(height: 12),
                ZetraxInput(label: 'Bio', controller: bioCtrl, maxLines: 2),
                const SizedBox(height: 12),
                ZetraxInput(label: 'Status', controller: statusCtrl),
                const SizedBox(height: 20),
                ZetraxButton(
                  label: 'Simpan profil',
                  onPressed: () {
                    ref.read(profileProvider.notifier).update(
                          (p) => p.copyWith(
                            displayName: nameCtrl.text.trim(),
                            username: userCtrl.text.trim(),
                            bio: bioCtrl.text.trim(),
                            statusText: statusCtrl.text.trim(),
                            avatarPresetIndex: avatarIdx,
                            bannerPresetIndex: bannerIdx,
                          ),
                        );
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPersonalization(
      BuildContext context, WidgetRef ref, UserProfile profile, AppSettings settings) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium, AdaptiveSheetDetent.large],
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final currentSettings = ref.watch(settingsProvider);
          final currentProfile = ref.watch(profileProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personalisasi',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: ctx.zc.text,
                    ),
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
                        selected: currentSettings.accent == a,
                        onTap: () => ref.read(settingsProvider.notifier).update(
                              (s) => s.copyWith(accent: a),
                            ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Gaya kartu saldo',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BalanceCardStyle.values.map((style) {
                      return ZetraxChip(
                        label: style.label,
                        selected: currentProfile.cardStyle == style,
                        onTap: () => ref.read(profileProvider.notifier).update(
                              (p) => p.copyWith(cardStyle: style),
                            ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  ZetraxButton(
                    label: 'Selesai',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openPublicPreview(BuildContext context, UserProfile profile) {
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
              Text(
                'Pratinjau publik',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: ctx.zc.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tampilan profilmu saat dicari pengguna lain. Data keuangan selalu privat.',
                style: TextStyle(fontSize: 13, color: ctx.zc.muted),
              ),
              const SizedBox(height: 16),
              ZetraxCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: _avatarColors[
                          profile.avatarPresetIndex % _avatarColors.length],
                      child: Text(
                        profile.displayName.isEmpty
                            ? 'A'
                            : profile.displayName[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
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
                              color: ctx.zc.text,
                            ),
                          ),
                          Text(
                            profile.username,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ctx.zc.primaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.bio,
                            style:
                                TextStyle(fontSize: 13, color: ctx.zc.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final profile = ref.watch(profileProvider);
    final settings = ref.watch(settingsProvider);
    final totalBalance = ref.watch(totalBalanceProvider);

    final bannerColors =
        _bannerGradients[profile.bannerPresetIndex % _bannerGradients.length];
    final avatarColor =
        _avatarColors[profile.avatarPresetIndex % _avatarColors.length];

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
                        'Profil',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Buat ruang yang terasa seperti dirimu.',
                    style: TextStyle(fontSize: 13, color: zc.muted),
                  ),
                  const SizedBox(height: 20),

                  // Banner + Avatar + Bio Card matching Figma `Zetrax • Akun / 01 Profil`
                  ZetraxCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              height: 112,
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(ZetraxRadius.card),
                                ),
                                gradient: LinearGradient(colors: bannerColors),
                              ),
                            ),
                            Positioned(
                              left: 20,
                              bottom: -28,
                              child: CircleAvatar(
                                radius: 34,
                                backgroundColor: zc.surface,
                                child: CircleAvatar(
                                  radius: 30,
                                  backgroundColor: avatarColor,
                                  child: Text(
                                    profile.displayName.isEmpty
                                        ? 'A'
                                        : profile.displayName[0].toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.displayName,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w600,
                                  color: zc.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                profile.username,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: zc.primaryText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                profile.bio,
                                style:
                                    TextStyle(fontSize: 15, color: zc.muted),
                              ),
                              if (profile.statusText.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: zc.tint,
                                    borderRadius: BorderRadius.circular(
                                        ZetraxRadius.pill),
                                  ),
                                  child: Text(
                                    profile.statusText,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: zc.primaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Balance Style Preview Card
                  ZetraxGlassSurface(
                    padding: const EdgeInsets.all(ZetraxSpace.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total saldo · Hanya kamu',
                            style: TextStyle(fontSize: 13, color: zc.muted)),
                        const SizedBox(height: 8),
                        Text(
                          settings.hideBalance
                              ? 'Rp ••••••••'
                              : ZetraxFormat.rupiah(totalBalance),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${profile.cardStyle.label} · ${settings.accent.label}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: zc.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: ZetraxButton(
                          label: 'Edit profil',
                          onPressed: () =>
                              _openEditProfile(context, ref, profile),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ZetraxButton(
                          label: 'Pratinjau publik',
                          emphasis: ZetraxButtonEmphasis.secondary,
                          onPressed: () =>
                              _openPublicPreview(context, profile),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ZetraxCard(
                    padding: const EdgeInsets.all(ZetraxSpace.s16),
                    onTap: () => _openPersonalization(
                        context, ref, profile, settings),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Personalisasi warna & gaya kartu',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: zc.muted),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ZetraxCard(
                    padding: const EdgeInsets.all(ZetraxSpace.s16),
                    onTap: () => context.push('/settings'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pengaturan & privasi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: zc.muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

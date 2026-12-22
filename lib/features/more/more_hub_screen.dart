import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/zetrax_controls.dart';

class MoreHubScreen extends ConsumerWidget {
  const MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final profile = ref.watch(profileProvider);
    final unreadNotif = ref.watch(unreadNotificationsCountProvider);
    final unreadChat = ref
        .watch(chatThreadsProvider)
        .fold<int>(0, (s, t) => s + t.unreadCount);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          ZetraxSpace.s24,
          ZetraxSpace.s16,
          ZetraxSpace.s24,
          MediaQuery.paddingOf(context).bottom + 148,
        ),
        children: [
          Text(
            'Lainnya',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Asisten cerdas, laporan, pesan & akunmu.',
            style: TextStyle(fontSize: 13, color: zc.muted),
          ),
          const SizedBox(height: 20),

          // Profile Quick Card
          ZetraxCard(
            color: zc.tint,
            padding: const EdgeInsets.all(ZetraxSpace.s16),
            onTap: () => context.push('/profile'),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: zc.primary,
                  child: Text(
                    profile.displayName.isEmpty
                        ? 'A'
                        : profile.displayName[0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 20,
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
                        '${profile.username} · Lihat & edit profil',
                        style: TextStyle(fontSize: 13, color: zc.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: zc.primaryText),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _MoreMenuTile(
            icon: Icons.auto_awesome_rounded,
            title: 'Asisten AI',
            subtitle: 'Tanya pengeluaran, tren, dan simulasi target.',
            onTap: () => context.push('/assistant'),
          ),
          const SizedBox(height: 10),
          _MoreMenuTile(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Pesan & Chat',
            subtitle: 'Diskusi keuangan realtime antar pengguna.',
            badge: unreadChat > 0 ? '$unreadChat' : null,
            onTap: () => context.push('/chat'),
          ),
          const SizedBox(height: 10),
          _MoreMenuTile(
            icon: Icons.bar_chart_rounded,
            title: 'Laporan & Export',
            subtitle: 'Ringkasan arus kas, grafik, PDF, CSV & Excel.',
            onTap: () => context.push('/reports'),
          ),
          const SizedBox(height: 10),
          _MoreMenuTile(
            icon: Icons.notifications_none_rounded,
            title: 'Pusat Notifikasi',
            subtitle: 'Pengingat cicilan, tujuan tabungan & pesan.',
            badge: unreadNotif > 0 ? '$unreadNotif' : null,
            onTap: () => context.push('/notifications'),
          ),
          const SizedBox(height: 10),
          _MoreMenuTile(
            icon: Icons.person_outline_rounded,
            title: 'Profil & Personalisasi',
            subtitle: 'Avatar, warna aksen, gaya kartu & privasi.',
            onTap: () => context.push('/profile'),
          ),
          const SizedBox(height: 10),
          _MoreMenuTile(
            icon: Icons.settings_outlined,
            title: 'Pengaturan',
            subtitle: 'Umum, tampilan, keamanan, data & tentang Zetrax.',
            onTap: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }
}

class _MoreMenuTile extends StatelessWidget {
  const _MoreMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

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
          if (badge != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: zc.primary,
                borderRadius: BorderRadius.circular(ZetraxRadius.pill),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: zc.onPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Icon(Icons.chevron_right_rounded, color: zc.muted),
        ],
      ),
    );
  }
}

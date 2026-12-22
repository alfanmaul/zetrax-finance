import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final items = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;

    final filtered =
        _unreadOnly ? items.where((n) => n.unread).toList() : items;

    final grouped = <String, List<AppNotification>>{};
    for (final n in filtered) {
      grouped.putIfAbsent(n.groupLabel, () => []).add(n);
    }

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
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
                      Expanded(
                        child: Text(
                          'Notifikasi',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: unreadCount > 0
                          ? () => ref
                              .read(notificationsProvider.notifier)
                              .markAllRead()
                          : null,
                      child: Text(
                        'Tandai semua dibaca',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: unreadCount > 0 ? zc.primaryText : zc.muted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ZetraxChip(
                          label: 'Semua',
                          selected: !_unreadOnly,
                          onTap: () => setState(() => _unreadOnly = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ZetraxChip(
                          label: 'Belum dibaca · $unreadCount',
                          selected: _unreadOnly,
                          onTap: () => setState(() => _unreadOnly = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (filtered.isEmpty)
                    const ZetraxEmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'Semua sudah dibaca',
                      subtitle:
                          'Notifikasi cicilan, tujuan tabungan, dan pesan baru akan muncul di sini.',
                    )
                  else
                    ...grouped.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: zc.muted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...entry.value.map((n) {
                              final iconData = switch (n.kind) {
                                NotificationKind.installment =>
                                  Icons.calendar_today_rounded,
                                NotificationKind.goal => Icons.flag_rounded,
                                NotificationKind.budget =>
                                  Icons.pie_chart_outline_rounded,
                                _ => Icons.notifications_none_rounded,
                              };
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: ZetraxCard(
                                  color: n.unread ? zc.surface : zc.raised,
                                  padding:
                                      const EdgeInsets.all(ZetraxSpace.s16),
                                  onTap: () {
                                    ref
                                        .read(notificationsProvider.notifier)
                                        .markRead(n.id);
                                    if (n.route != null) {
                                      context.push(n.route!);
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      if (n.avatarInitials != null)
                                        CircleAvatar(
                                          radius: 22,
                                          backgroundColor: zc.primary,
                                          child: Text(
                                            n.avatarInitials!,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: zc.onPrimary,
                                            ),
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: zc.tint,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Icon(iconData,
                                              color: zc.primaryText),
                                        ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              n.title,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: zc.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              n.body,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: zc.muted,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              n.timeLabel,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: zc.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (n.unread)
                                        Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            color: zc.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

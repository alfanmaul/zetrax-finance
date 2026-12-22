import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';
import 'chat_room_screen.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedThreadId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSearchUserSheet() {
    final userCtrl = TextEditingController();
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
                'Cari pengguna',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: ctx.zc.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Masukkan username atau email untuk mulai chat 1:1.',
                style: TextStyle(fontSize: 13, color: ctx.zc.muted),
              ),
              const SizedBox(height: 16),
              ZetraxInput(
                label: 'Username atau email',
                controller: userCtrl,
                hintText: 'Contoh: @nadia.k / nadia@email.com',
              ),
              const SizedBox(height: 16),
              ZetraxCard(
                padding: const EdgeInsets.all(ZetraxSpace.s16),
                onTap: () {
                  ref
                      .read(chatThreadsProvider.notifier)
                      .startNewConversation('Nadia Kusuma', '@nadia.k');
                  Navigator.of(ctx).pop();
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: ctx.zc.tint,
                      child: Text(
                        'NK',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ctx.zc.primaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nadia Kusuma',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ctx.zc.text,
                            ),
                          ),
                          Text(
                            '@nadia.k · Ketuk untuk mulai chat',
                            style: TextStyle(fontSize: 13, color: ctx.zc.muted),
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
  Widget build(BuildContext context) {
    final zc = context.zc;
    final threads = ref.watch(chatThreadsProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    final isTwoPane = MediaQuery.sizeOf(context).width >= 840;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = threads.where((t) {
      if (query.isEmpty) return true;
      return t.name.toLowerCase().contains(query) ||
          t.username.toLowerCase().contains(query);
    }).toList();

    final listPane = SafeArea(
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
                  'Percakapan',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: zc.text,
                  ),
                ),
              ),
              IconButton(
                onPressed: _openSearchUserSheet,
                icon: Icon(Icons.person_add_alt_1_outlined,
                    color: zc.primaryText),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ZetraxInput(
            label: 'Cari percakapan',
            controller: _searchCtrl,
            hintText: 'Nama atau @username',
            onChanged: (_) => setState(() {}),
            prefix: Icon(Icons.search_rounded, color: zc.muted),
          ),
          const SizedBox(height: 16),
          ...filtered.map((t) {
            final lastMsg = t.messages.isNotEmpty
                ? t.messages.last.text
                : 'Mulai percakapan baru...';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ZetraxCard(
                padding: const EdgeInsets.all(ZetraxSpace.s16),
                onTap: () {
                  ref.read(chatThreadsProvider.notifier).markThreadRead(t.id);
                  if (isTwoPane) {
                    setState(() => _selectedThreadId = t.id);
                  } else {
                    context.push('/chat/${t.id}');
                  }
                },
                child: Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: Color(t.avatarColor),
                          child: Text(
                            t.initials,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (t.online)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: zc.income,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: zc.surface, width: 2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: zc.text,
                                  ),
                                ),
                              ),
                              if (t.muted)
                                Icon(Icons.notifications_off_outlined,
                                    size: 16, color: zc.muted),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            lastMsg,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: zc.muted),
                          ),
                        ],
                      ),
                    ),
                    if (t.unreadCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: zc.primary,
                          borderRadius:
                              BorderRadius.circular(ZetraxRadius.pill),
                        ),
                        child: Text(
                          '${t.unreadCount}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: zc.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );

    if (!isTwoPane) {
      return Scaffold(
        backgroundColor: zc.background,
        body: AnimatedMintBackdrop(reduceMotion: reduceMotion, child: listPane),
      );
    }

    final activeId =
        _selectedThreadId ?? (filtered.isNotEmpty ? filtered.first.id : null);

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: Row(
          children: [
            Expanded(flex: 4, child: listPane),
            Container(width: 1, color: zc.border),
            Expanded(
              flex: 6,
              child: activeId == null
                  ? const Center(child: Text('Pilih percakapan'))
                  : ChatRoomScreen(threadId: activeId, embedded: true),
            ),
          ],
        ),
      ),
    );
  }
}

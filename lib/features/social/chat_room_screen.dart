import 'dart:async';
import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.threadId,
    this.embedded = false,
  });

  final String threadId;
  final bool embedded;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _msgCtrl = TextEditingController();
  bool _otherTyping = false;
  String? _replyTo;
  Timer? _typingTimer;

  @override
  void dispose() {
    _typingTimer?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  void _send({String? sharedTitle, String? sharedAmount}) {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty && sharedTitle == null) return;
    ref.read(chatThreadsProvider.notifier).sendMessage(
          widget.threadId,
          text.isEmpty ? 'Berbagi ringkasan keuangan' : text,
          replyTo: _replyTo,
          sharedTitle: sharedTitle,
          sharedAmount: sharedAmount,
        );
    _msgCtrl.clear();
    setState(() {
      _replyTo = null;
      _otherTyping = true;
    });
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _otherTyping = false);
    });
  }

  void _openContactInfo(ChatThread thread) {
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
                thread.name,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: ctx.zc.text,
                ),
              ),
              Text(
                '${thread.username} · ${thread.lastSeenLabel}',
                style: TextStyle(fontSize: 13, color: ctx.zc.muted),
              ),
              const SizedBox(height: 20),
              ZetraxButton(
                label: thread.muted
                    ? 'Bunyikan notifikasi'
                    : 'Bisukan notifikasi',
                emphasis: ZetraxButtonEmphasis.secondary,
                onPressed: () {
                  ref.read(chatThreadsProvider.notifier).toggleMute(thread.id);
                  Navigator.of(ctx).pop();
                },
              ),
              const SizedBox(height: 12),
              ZetraxButton(
                label: thread.blocked ? 'Buka blokir' : 'Blokir & laporkan',
                emphasis: ZetraxButtonEmphasis.destructive,
                onPressed: () {
                  ref
                      .read(chatThreadsProvider.notifier)
                      .toggleBlock(thread.id);
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(thread.blocked
                          ? '${thread.name} dibuka blokirnya'
                          : '${thread.name} diblokir & dilaporkan'),
                    ),
                  );
                },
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
    final thread = threads.where((t) => t.id == widget.threadId).firstOrNull;

    if (thread == null) {
      return Scaffold(
        backgroundColor: zc.background,
        body: Center(
          child: ZetraxButton(
            label: 'Kembali',
            expand: false,
            onPressed: () => context.pop(),
          ),
        ),
      );
    }

    final body = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    if (!widget.embedded)
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.chevron_left_rounded,
                            size: 28, color: zc.text),
                      ),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(thread.avatarColor),
                      child: Text(
                        thread.initials,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            thread.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                          Text(
                            _otherTyping
                                ? 'Sedang mengetik...'
                                : thread.lastSeenLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  _otherTyping ? zc.primaryText : zc.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openContactInfo(thread),
                      icon: Icon(Icons.more_vert_rounded, color: zc.text),
                    ),
                  ],
                ),
              ),
              Center(
                child: Text(
                  'Hari ini · 17 November 2026',
                  style: TextStyle(fontSize: 12, color: zc.muted),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: ZetraxSpace.s24, vertical: 8),
                  itemCount: thread.messages.length + (_otherTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_otherTyping && index == thread.messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: zc.surface,
                            borderRadius:
                                BorderRadius.circular(ZetraxRadius.card),
                          ),
                          child: _TypingDots(color: zc.primary),
                        ),
                      );
                    }

                    final m = thread.messages[index];
                    return Align(
                      alignment: m.senderMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: GestureDetector(
                        onLongPress: () => setState(() => _replyTo = m.text),
                        child: Container(
                          margin: EdgeInsets.only(
                            bottom: 10,
                            left: m.senderMe ? 56 : 0,
                            right: m.senderMe ? 0 : 56,
                          ),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: m.senderMe ? zc.tint : zc.surface,
                            borderRadius:
                                BorderRadius.circular(ZetraxRadius.card),
                            border: Border.all(
                              color: zc.border.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (m.replyToText != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: zc.raised,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Membalas: ${m.replyToText}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12, color: zc.muted),
                                  ),
                                ),
                              ],
                              if (m.sharedSummaryTitle != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: zc.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: zc.border),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          m.sharedSummaryTitle!,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: zc.text,
                                          ),
                                        ),
                                      ),
                                      if (m.sharedSummaryAmount != null)
                                        Text(
                                          m.sharedSummaryAmount!,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: zc.primaryText,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                              Text(
                                m.text,
                                style: TextStyle(fontSize: 15, color: zc.text),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    m.timeLabel,
                                    style: TextStyle(
                                        fontSize: 11, color: zc.muted),
                                  ),
                                  if (m.senderMe) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      switch (m.status) {
                                        MessageDeliveryStatus.pending => '◷',
                                        MessageDeliveryStatus.sent =>
                                          '✓ Terkirim',
                                        MessageDeliveryStatus.delivered =>
                                          '✓✓ Tersampaikan',
                                        MessageDeliveryStatus.read =>
                                          '✓✓ Dibaca',
                                      },
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: m.status ==
                                                MessageDeliveryStatus.read
                                            ? zc.primaryText
                                            : zc.muted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (thread.blocked)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Pengguna ini diblokir. Buka blokir di info kontak untuk mengirim pesan.',
                    style: TextStyle(fontSize: 13, color: zc.expenseText),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      ZetraxSpace.s24, 4, ZetraxSpace.s24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_replyTo != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: zc.raised,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Membalas: $_replyTo',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      TextStyle(fontSize: 12, color: zc.muted),
                                ),
                              ),
                              InkWell(
                                onTap: () => setState(() => _replyTo = null),
                                child: Icon(Icons.close_rounded,
                                    size: 16, color: zc.muted),
                              ),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _msgCtrl,
                              onSubmitted: (_) => _send(),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: zc.surface,
                                hintText: 'Tulis pesan...',
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                      ZetraxRadius.button),
                                  borderSide: BorderSide(color: zc.border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                      ZetraxRadius.button),
                                  borderSide: BorderSide(color: zc.border),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: zc.primary,
                            borderRadius:
                                BorderRadius.circular(ZetraxRadius.button),
                            child: InkWell(
                              onTap: () => _send(),
                              borderRadius:
                                  BorderRadius.circular(ZetraxRadius.button),
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Icon(Icons.arrow_upward_rounded,
                                    color: zc.onPrimary),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () => _send(
                          sharedTitle: 'Ringkasan belanja mingguan',
                          sharedAmount: 'Rp 325.000',
                        ),
                        icon: Icon(Icons.receipt_outlined,
                            size: 16, color: zc.primaryText),
                        label: Text(
                          'Bagikan kartu transaksi (opt-in)',
                          style: TextStyle(fontSize: 13, color: zc.muted),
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

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(reduceMotion: reduceMotion, child: body),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.color});
  final Color color;

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = ((_ctrl.value * 3) - i).abs().clamp(0.0, 1.0);
            final opacity = (1 - t * 0.65).clamp(0.3, 1.0);
            return Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

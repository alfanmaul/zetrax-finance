import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  int _quotaLeft = 19;
  bool _isStreaming = false;
  Timer? _streamTimer;

  final List<AiMessage> _messages = [
    const AiMessage(
      id: 'ai_1',
      fromUser: true,
      text: 'Ke mana uangku paling banyak bulan ini?',
    ),
    const AiMessage(
      id: 'ai_2',
      fromUser: false,
      text:
          'Makanan paling besar: Rp 2.250.000, atau 36% dari pengeluaranmu.\n\nCoba batasi makan di luar agar ada ruang lebih untuk tujuan Dana darurat.',
      footerMeta: '10 transaksi · Semua dompet · 09.41',
      chartTitle: 'November · Rp 6.250.000',
      chartBars: [
        AiChartBar('Makanan', 36),
        AiChartBar('Belanja', 28),
        AiChartBar('Tagihan', 24),
        AiChartBar('Transportasi', 12),
      ],
    ),
  ];

  @override
  void dispose() {
    _streamTimer?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _sendPrompt([String? preset]) {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty || _isStreaming || _quotaLeft <= 0) return;

    _inputCtrl.clear();
    final lower = text.toLowerCase();

    // Guardrail check (PRD 6.11): only personal finance & Zetrax topics allowed.
    final isOffTopic = lower.contains('resep') ||
        lower.contains('politik') ||
        lower.contains('saham spesifik') ||
        lower.contains('kripto') ||
        lower.contains('cuaca');

    final totalBalance = ref.read(totalBalanceProvider);
    final monthlyExpense = ref.read(monthlyExpenseProvider);

    final String fullAnswer;
    final List<AiChartBar> bars;
    final String? chartTitle;

    if (isOffTopic) {
      fullAnswer =
          'Maaf, Zetrax AI hanya membantu seputar keuangan pribadi dan penggunaan aplikasi Zetrax. Untuk rekomendasi investasi spesifik, konsultasikan dengan penasihat berlisensi.';
      bars = const [];
      chartTitle = null;
    } else if (lower.contains('hemat') || lower.contains('saran')) {
      fullAnswer =
          'Jika pengeluaran Makanan dikurangi 15% (sekitar Rp 337.500/bulan), kamu bisa menambah setoran Dana darurat menjadi Rp 1.837.500/bulan dan mencapainya 2 bulan lebih cepat.';
      bars = const [
        AiChartBar('Makanan (target baru)', 30),
        AiChartBar('Dana darurat (+15%)', 45),
      ];
      chartTitle = 'Simulasi Penghematan';
    } else {
      fullAnswer =
          'Total saldo aktifmu saat ini ${ZetraxFormat.rupiah(totalBalance)} dengan pengeluaran bulan ini ${ZetraxFormat.rupiah(monthlyExpense)}. Semua catatan dompetmu dalam kondisi seimbang.';
      bars = const [];
      chartTitle = null;
    }

    final userMsg = AiMessage(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      fromUser: true,
      text: text,
    );
    final aiId = 'a_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _messages.add(userMsg);
      _messages.add(AiMessage(
        id: aiId,
        fromUser: false,
        text: '',
        isOutOfScope: isOffTopic,
      ));
      _isStreaming = true;
      _quotaLeft--;
    });

    int charIndex = 0;
    _streamTimer = Timer.periodic(const Duration(milliseconds: 18), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      charIndex = (charIndex + 4).clamp(0, fullAnswer.length);
      setState(() {
        _messages[_messages.length - 1] = AiMessage(
          id: aiId,
          fromUser: false,
          text: fullAnswer.substring(0, charIndex),
          chartTitle: charIndex == fullAnswer.length ? chartTitle : null,
          chartBars: charIndex == fullAnswer.length ? bars : const [],
          footerMeta: charIndex == fullAnswer.length
              ? 'Data terstruktur Zetrax · Baru saja'
              : null,
          isOutOfScope: isOffTopic,
        );
      });
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
      if (charIndex >= fullAnswer.length) {
        timer.cancel();
        setState(() => _isStreaming = false);
      }
    });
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
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ZetraxSpace.s24,
                      ZetraxSpace.s16,
                      ZetraxSpace.s24,
                      ZetraxSpace.s8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Asisten AI',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                            Text(
                              'Teman memahami keuanganmu',
                              style: TextStyle(fontSize: 13, color: zc.muted),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(Icons.close_rounded, color: zc.primaryText),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: ZetraxSpace.s24),
                      children: [
                        ActionChip(
                          label: const Text('Saran hemat 15%'),
                          backgroundColor: zc.tint,
                          side: BorderSide.none,
                          onPressed: () =>
                              _sendPrompt('Bagaimana saran hemat 15% bulan ini?'),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          label: const Text('Cek ringkasan saldo'),
                          backgroundColor: zc.surface,
                          side: BorderSide(color: zc.border),
                          onPressed: () =>
                              _sendPrompt('Berapa total saldo dan pengeluaranku?'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(ZetraxSpace.s24),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        if (msg.fromUser) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 14, left: 48),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: zc.tint,
                                borderRadius:
                                    BorderRadius.circular(ZetraxRadius.card),
                              ),
                              child: Text(
                                msg.text,
                                style: TextStyle(fontSize: 15, color: zc.text),
                              ),
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ZetraxCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.isOutOfScope
                                      ? 'BATASAN TOPIK ZETRAX'
                                      : 'ZETRAX AI',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: msg.isOutOfScope
                                        ? zc.warningText
                                        : zc.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  msg.text.isEmpty ? 'Mengetik...' : msg.text,
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 22 / 15,
                                    color: zc.text,
                                  ),
                                ),
                                if (msg.chartBars.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: zc.background,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (msg.chartTitle != null)
                                          Text(
                                            msg.chartTitle!,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: zc.text,
                                            ),
                                          ),
                                        const SizedBox(height: 10),
                                        ...msg.chartBars.map((bar) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 8),
                                            child: Column(
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(bar.label,
                                                        style: TextStyle(
                                                            fontSize: 13,
                                                            color: zc.muted)),
                                                    Text('${bar.percent}%',
                                                        style: TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: zc.text)),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          ZetraxRadius.pill),
                                                  child:
                                                      LinearProgressIndicator(
                                                    value: bar.percent / 100,
                                                    minHeight: 6,
                                                    backgroundColor: zc.raised,
                                                    valueColor:
                                                        AlwaysStoppedAnimation(
                                                            zc.primary),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                      ],
                                    ),
                                  ),
                                ],
                                if (msg.footerMeta != null) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(msg.footerMeta!,
                                          style: TextStyle(
                                              fontSize: 12, color: zc.muted)),
                                      InkWell(
                                        onTap: () {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Masukan dicatat untuk peningkatan AI'),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          'Respons kurang tepat',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: zc.primaryText),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ZetraxSpace.s24,
                      0,
                      ZetraxSpace.s24,
                      ZetraxSpace.s16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI bisa keliru. Periksa kembali jawaban. Bukan nasihat keuangan profesional.',
                          style: TextStyle(fontSize: 12, color: zc.muted),
                        ),
                        const SizedBox(height: 8),
                        ZetraxInput(
                          label: 'Pesanmu',
                          controller: _inputCtrl,
                          hintText: 'Tanyakan tentang keuanganmu...',
                          onSubmitted: (_) => _sendPrompt(),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$_quotaLeft pertanyaan tersisa hari ini',
                          style: TextStyle(fontSize: 12, color: zc.muted),
                        ),
                        const SizedBox(height: 8),
                        ZetraxButton(
                          label: _isStreaming ? 'Menjawab...' : 'Kirim pesan ↑',
                          onPressed: _isStreaming || _quotaLeft <= 0
                              ? null
                              : () => _sendPrompt(),
                        ),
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

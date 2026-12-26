import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

enum _VoiceStage { ready, listening, processing, confirm }

class VoiceTransactionScreen extends ConsumerStatefulWidget {
  const VoiceTransactionScreen({super.key});

  @override
  ConsumerState<VoiceTransactionScreen> createState() =>
      _VoiceTransactionScreenState();
}

class _VoiceTransactionScreenState
    extends ConsumerState<VoiceTransactionScreen>
    with SingleTickerProviderStateMixin {
  _VoiceStage _stage = _VoiceStage.ready;
  late final AnimationController _waveCtrl;
  Timer? _flowTimer;
  String _transcript = '';
  int _sampleIndex = 0;

  static const _samples = [
    (
      transcript: 'Beli sarapan 45 ribu pakai GoPay hari ini',
      title: 'Sarapan',
      amount: 45000,
      categoryId: 'c_makanan',
      categoryName: 'Makanan',
      walletId: 'w_gopay',
      walletName: 'GoPay',
    ),
    (
      transcript: 'Tadi beli kopi dua puluh lima ribu pakai GoPay',
      title: 'Kopi susu',
      amount: 25000,
      categoryId: 'c_makanan',
      categoryName: 'Makanan',
      walletId: 'w_gopay',
      walletName: 'GoPay',
    ),
    (
      transcript: 'Isi bensin lima puluh ribu tunai',
      title: 'Bensin harian',
      amount: 50000,
      categoryId: 'c_transport',
      categoryName: 'Transportasi',
      walletId: 'w_tunai',
      walletName: 'Tunai',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _flowTimer?.cancel();
    _waveCtrl.dispose();
    super.dispose();
  }

  void _startListening() {
    HapticFeedback.mediumImpact();
    _flowTimer?.cancel();
    final sample = _samples[_sampleIndex];
    setState(() {
      _stage = _VoiceStage.listening;
      _transcript = '';
    });
    _waveCtrl.repeat(reverse: true);

    final words = sample.transcript.split(' ');
    int idx = 0;
    _flowTimer = Timer.periodic(const Duration(milliseconds: 220), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (idx < words.length) {
        setState(() {
          _transcript = words.take(idx + 1).join(' ');
        });
        idx++;
      } else {
        timer.cancel();
        _finishListening();
      }
    });
  }

  Future<void> _finishListening() async {
    _waveCtrl.stop();
    setState(() => _stage = _VoiceStage.processing);
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() => _stage = _VoiceStage.confirm);
  }

  void _saveExtracted() {
    final sample = _samples[_sampleIndex];
    final wallets = ref.read(walletsProvider).where((w) => !w.archived).toList();
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan dompet terlebih dahulu.')),
      );
      return;
    }
    final cats = ref.read(categoriesProvider);
    final cat = cats.where((c) => c.id == sample.categoryId).firstOrNull ??
        cats.where((c) => c.type == TransactionType.expense).firstOrNull;
    final wallet = wallets.where((w) => w.id == sample.walletId).firstOrNull ??
        wallets.first;
    final isSupa = ref.read(authProvider).isSupabaseSession;
    ref.read(transactionsProvider.notifier).addTransaction(
          TransactionItem(
            id: isSupa
                ? SupabaseService.newUuid()
                : 'tx_voice_${DateTime.now().millisecondsSinceEpoch}',
            title: sample.title,
            amount: sample.amount,
            type: TransactionType.expense,
            categoryId: cat?.id ?? sample.categoryId,
            walletId: wallet.id,
            date: isSupa ? DateTime.now() : zetraxReferenceNow,
            note: 'Dicatat lewat suara: "${sample.transcript}"',
            source: TransactionSource.voice,
          ),
        );
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tersimpan: ${sample.title} (${ZetraxFormat.rupiah(sample.amount)})',
        ),
      ),
    );
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    final sample = _samples[_sampleIndex];

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Catat lewat suara',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(Icons.close_rounded, color: zc.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sebutkan nominal, kategori, dan dompetmu. Kamu bisa memperbaikinya sebelum menyimpan.',
                      style: TextStyle(fontSize: 13, color: zc.muted),
                    ),
                    const SizedBox(height: 20),

                    if (_stage == _VoiceStage.ready) ...[
                      ZetraxCard(
                        onTap: () => setState(
                          () => _sampleIndex =
                              (_sampleIndex + 1) % _samples.length,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CONTOH UCAPAN (KETUK UNTUK GANTI)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: zc.primaryText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '“${sample.transcript}.”',
                              style: TextStyle(
                                fontSize: 18,
                                height: 26 / 18,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_stage == _VoiceStage.listening ||
                        _stage == _VoiceStage.processing) ...[
                      ZetraxGlassSurface(
                        padding: const EdgeInsets.all(ZetraxSpace.s24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _stage == _VoiceStage.listening
                                  ? 'MENDENGARKAN...'
                                  : 'MEMAHAMI TRANSAKSI...',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: zc.primaryText,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _transcript.isEmpty ? 'Bicara sekarang...' : '“$_transcript”',
                              style: TextStyle(
                                fontSize: 20,
                                height: 28 / 20,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (_stage == _VoiceStage.listening)
                              SizedBox(
                                height: 40,
                                child: AnimatedBuilder(
                                  animation: _waveCtrl,
                                  builder: (context, _) {
                                    return Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: List.generate(14, (i) {
                                        final h = 10 +
                                            26 *
                                                (0.5 +
                                                    0.5 *
                                                        math.sin(
                                                            _waveCtrl.value *
                                                                    math.pi *
                                                                    2 +
                                                                i * 0.6));
                                        return Container(
                                          width: 5,
                                          height: h,
                                          decoration: BoxDecoration(
                                            color: zc.primary,
                                            borderRadius: BorderRadius.circular(
                                                ZetraxRadius.pill),
                                          ),
                                        );
                                      }),
                                    );
                                  },
                                ),
                              )
                            else
                              LinearProgressIndicator(
                                color: zc.primary,
                                backgroundColor: zc.raised,
                              ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // Confirm extracted result
                      ZetraxCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: zc.tint,
                                borderRadius:
                                    BorderRadius.circular(ZetraxRadius.pill),
                              ),
                              child: Text(
                                '✓ Hasil ekstraksi AI · Periksa dulu',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: zc.primaryText,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              ZetraxFormat.rupiah(sample.amount),
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              sample.title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${sample.categoryName} · ${sample.walletName} · Hari ini',
                              style: TextStyle(fontSize: 13, color: zc.muted),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),

                    if (_stage == _VoiceStage.confirm) ...[
                      ZetraxButton(
                        label: 'Simpan transaksi',
                        onPressed: _saveExtracted,
                      ),
                      const SizedBox(height: 10),
                      ZetraxButton(
                        label: 'Edit hasil',
                        emphasis: ZetraxButtonEmphasis.secondary,
                        onPressed: () {
                          context.pushReplacement(
                            '/add-transaction?title=${Uri.encodeComponent(sample.title)}&amount=${sample.amount}&cat=${sample.categoryId}&wallet=${sample.walletId}&source=voice',
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: _startListening,
                          child: Text(
                            'Rekam ulang',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: zc.primaryText,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      Center(
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: _stage == _VoiceStage.ready
                                  ? _startListening
                                  : _finishListening,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: _stage == _VoiceStage.listening ? 84 : 72,
                                height: _stage == _VoiceStage.listening ? 84 : 72,
                                decoration: BoxDecoration(
                                  color: zc.primary,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: zc.primary.withValues(alpha: 0.35),
                                      blurRadius: 24,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _stage == _VoiceStage.listening
                                      ? Icons.stop_rounded
                                      : Icons.mic_rounded,
                                  size: 32,
                                  color: zc.onPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _stage == _VoiceStage.ready
                                  ? 'Ketuk untuk mulai'
                                  : 'Ketuk untuk selesai',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: zc.primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      ZetraxButton(
                        label: 'Ketik manual',
                        emphasis: ZetraxButtonEmphasis.secondary,
                        onPressed: () =>
                            context.pushReplacement('/add-transaction'),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'Mikrofon hanya aktif saat merekam.\nTransaksi tidak tersimpan secara otomatis.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: zc.muted),
                        ),
                      ),
                    ],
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

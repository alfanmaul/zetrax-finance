import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

enum _ScanStage { camera, reading, result }

class ReceiptScannerScreen extends ConsumerStatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  ConsumerState<ReceiptScannerScreen> createState() =>
      _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends ConsumerState<ReceiptScannerScreen> {
  _ScanStage _stage = _ScanStage.camera;
  bool _flashOn = false;
  String _zoomLabel = '1×';

  Future<void> _capture() async {
    HapticFeedback.mediumImpact();
    setState(() => _stage = _ScanStage.reading);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() => _stage = _ScanStage.result);
  }

  void _saveReceipt() {
    final wallets = ref.read(walletsProvider).where((w) => !w.archived).toList();
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan dompet terlebih dahulu.')),
      );
      return;
    }
    final cats = ref.read(categoriesProvider);
    final cat = cats
            .where((c) =>
                c.type == TransactionType.expense &&
                c.name.toLowerCase().contains('belanja'))
            .firstOrNull ??
        cats.where((c) => c.type == TransactionType.expense).firstOrNull;
    final isSupa = ref.read(authProvider).isSupabaseSession;
    ref.read(transactionsProvider.notifier).addTransaction(
          TransactionItem(
            id: isSupa
                ? SupabaseService.newUuid()
                : 'tx_scan_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Toko Harian',
            amount: 128500,
            type: TransactionType.expense,
            categoryId: cat?.id ?? 'c_belanja',
            walletId: wallets.first.id,
            date: isSupa ? DateTime.now() : zetraxReferenceNow,
            note: 'Susu UHT, Roti Gandum, Telur Ayam, Air Mineral, Buah Segar',
            receiptLabel: 'TOKO HARIAN · Rp 128.500',
            source: TransactionSource.scan,
          ),
        );
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Struk Toko Harian (Rp 128.500) tersimpan'),
      ),
    );
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;

    if (_stage == _ScanStage.result) {
      return Scaffold(
        backgroundColor: zc.background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Hasil pindai struk',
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
                    const SizedBox(height: 16),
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
                              '✓ OCR Struk Terstruktur',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: zc.primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'TOKO HARIAN',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                          Text(
                            'Jl. Melati No. 12, Jakarta · 17 Nov 2026',
                            style: TextStyle(fontSize: 13, color: zc.muted),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            ZetraxFormat.rupiah(128500),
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
                            'Saran kategori: Belanja · Debit BCA',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: zc.primaryText,
                            ),
                          ),
                          Divider(color: zc.border, height: 24),
                          const _ReceiptLine(item: 'Susu UHT (2x)', price: 'Rp 36.000'),
                          const _ReceiptLine(item: 'Roti Gandum', price: 'Rp 25.000'),
                          const _ReceiptLine(item: 'Telur Ayam', price: 'Rp 32.000'),
                          const _ReceiptLine(item: 'Air Mineral', price: 'Rp 5.500'),
                          const _ReceiptLine(item: 'Buah Segar', price: 'Rp 30.000'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ZetraxButton(
                      label: 'Simpan transaksi',
                      onPressed: _saveReceipt,
                    ),
                    const SizedBox(height: 12),
                    ZetraxButton(
                      label: 'Edit detail',
                      emphasis: ZetraxButtonEmphasis.secondary,
                      onPressed: () {
                        context.pushReplacement(
                          '/add-transaction?title=${Uri.encodeComponent("Toko Harian")}&amount=128500&cat=c_belanja&wallet=w_bca&receipt=${Uri.encodeComponent("TOKO HARIAN · Rp 128.500")}&source=scan',
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _stage = _ScanStage.camera),
                        child: Text(
                          'Foto ulang struk',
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
      );
    }

    // Dark viewfinder matching Figma `Zetrax • Rekam / 08 Pindai • Kamera`
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F0D),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.chevron_left_rounded,
                            color: Colors.white, size: 28),
                      ),
                      const Text(
                        'Pindai struk',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setState(() => _flashOn = !_flashOn),
                        icon: Icon(
                          _flashOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: _flashOn
                              ? const Color(0xFF22C55E)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xC2202A24),
                      borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                      border: Border.all(color: const Color(0x29FFFFFF)),
                    ),
                    child: Text(
                      _stage == _ScanStage.reading
                          ? 'Membaca teks & total struk...'
                          : '✓ Struk terdeteksi',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF22C55E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Simulated paper receipt inside edge-detection brackets
                        Container(
                          width: 220,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F1EA),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'TOKO HARIAN',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                              Text(
                                'Jl. Melati No. 12, Jakarta',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                              SizedBox(height: 12),
                              _PaperLine('Susu UHT (2x)', '36.000'),
                              _PaperLine('Roti Gandum', '25.000'),
                              _PaperLine('Telur Ayam', '32.000'),
                              _PaperLine('Air Mineral', '5.500'),
                              _PaperLine('Buah Segar', '30.000'),
                              Divider(color: Color(0xFF9CA3AF)),
                              _PaperLine('TOTAL', 'Rp 128.500', bold: true),
                              SizedBox(height: 6),
                              Text(
                                'DEBIT BCA',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 244,
                          height: 310,
                          child: CustomPaint(
                            painter: _EdgeBracketPainter(),
                          ),
                        ),
                        if (_stage == _ScanStage.reading)
                          ZetraxGlassSurface(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 14),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF22C55E),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Mengekstrak item...',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xC2202A24),
                      borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                      border: Border.all(color: const Color(0x29FFFFFF)),
                    ),
                    child: const Text(
                      'Pastikan semua sudut struk terlihat.',
                      style: TextStyle(fontSize: 13, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => setState(
                      () => _zoomLabel = _zoomLabel == '1×' ? '1.5×' : '1×',
                    ),
                    borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xC2202A24),
                        borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                        border: Border.all(color: const Color(0x29FFFFFF)),
                      ),
                      child: Text(
                        _zoomLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      InkWell(
                        onTap: _capture,
                        child: const Column(
                          children: [
                            Icon(Icons.photo_library_outlined,
                                color: Colors.white, size: 28),
                            SizedBox(height: 4),
                            Text('Galeri',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.white)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _stage == _ScanStage.camera ? _capture : null,
                        child: Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () =>
                            context.pushReplacement('/add-transaction'),
                        child: const Column(
                          children: [
                            Icon(Icons.edit_outlined,
                                color: Colors.white, size: 28),
                            SizedBox(height: 4),
                            Text('Manual',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Ketuk untuk mengambil foto',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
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

class _PaperLine extends StatelessWidget {
  const _PaperLine(this.left, this.right, {this.bold = false});
  final String left;
  final String right;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 13 : 11,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: const Color(0xFF1F2937),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(left, style: style),
          Text(right, style: style),
        ],
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({required this.item, required this.price});
  final String item;
  final String price;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(item, style: TextStyle(fontSize: 14, color: zc.text)),
          Text(
            price,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: zc.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EdgeBracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF22C55E)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 26.0;
    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

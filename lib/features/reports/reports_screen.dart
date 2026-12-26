import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _period = 'Nov 2026';
  String? _walletId;
  String? _categoryId;

  void _openPreviewAndExport(
    int netCash,
    int income,
    int expense,
    int txCount,
  ) {
    String format = 'PDF';
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium, AdaptiveSheetDetent.large],
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pratinjau & Export',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 12),
                ZetraxCard(
                  padding: const EdgeInsets.all(ZetraxSpace.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('LAPORAN KEUANGAN · $_period',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: ctx.zc.primaryText)),
                      const SizedBox(height: 8),
                      Text('Arus kas bersih: ${ZetraxFormat.rupiah(netCash)}',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ctx.zc.text)),
                      const SizedBox(height: 4),
                      Text(
                        'Pemasukan ${ZetraxFormat.rupiah(income)} · Pengeluaran ${ZetraxFormat.rupiah(expense)} · $txCount transaksi',
                        style: TextStyle(fontSize: 13, color: ctx.zc.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Format export',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ctx.zc.text)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['PDF', 'CSV', 'Excel'].map((f) {
                    return ZetraxChip(
                      label: f,
                      selected: format == f,
                      onTap: () => setModal(() => format = f),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                ZetraxButton(
                  label: 'Bagikan laporan ($format)',
                  icon: Icons.ios_share_rounded,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Laporan Zetrax_$_period.$format siap dibagikan'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final wallets = ref.watch(walletsProvider);
    final categories = ref.watch(categoriesProvider);
    final allTx = ref.watch(transactionsProvider);
    final settings = ref.watch(settingsProvider);

    final filtered = allTx.where((t) {
      if (_walletId != null && t.walletId != _walletId) return false;
      if (_categoryId != null && t.categoryId != _categoryId) return false;
      return true;
    }).toList();

    final income = filtered
        .where((t) => t.type == TransactionType.income)
        .fold<int>(0, (s, t) => s + t.amount);
    final expense = filtered
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (s, t) => s + t.amount);
    final net = income - expense;

    // Top expense category
    final byCat = <String, int>{};
    for (final t in filtered) {
      if (t.type == TransactionType.expense) {
        byCat[t.categoryId] = (byCat[t.categoryId] ?? 0) + t.amount;
      }
    }
    final sortedCats = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final safeExpense = expense < 1 ? 1 : expense;

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: settings.reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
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
                          'Laporan',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Kenali arus uangmu, ambil langkah tenang.',
                    style: TextStyle(fontSize: 13, color: zc.muted),
                  ),
                  const SizedBox(height: 16),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ZetraxChip(
                          label: '$_period ▾',
                          selected: true,
                          onTap: () => setState(() => _period =
                              _period == 'Nov 2026' ? 'Okt 2026' : 'Nov 2026'),
                        ),
                        const SizedBox(width: 8),
                        ZetraxChip(
                          label: _walletId == null
                              ? 'Semua dompet'
                              : wallets
                                  .firstWhere((w) => w.id == _walletId)
                                  .name,
                          selected: _walletId != null,
                          onTap: () => setState(() {
                            if (_walletId == null && wallets.isNotEmpty) {
                              _walletId = wallets.first.id;
                            } else {
                              _walletId = null;
                            }
                          }),
                        ),
                        const SizedBox(width: 8),
                        ZetraxChip(
                          label: _categoryId == null
                              ? 'Semua kategori'
                              : categories
                                  .firstWhere((c) => c.id == _categoryId)
                                  .name,
                          selected: _categoryId != null,
                          onTap: () => setState(() {
                            _categoryId =
                                _categoryId == null ? 'c_makanan' : null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Net Cash Flow Card
                  ZetraxCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Arus kas bersih',
                            style: TextStyle(fontSize: 13, color: zc.muted)),
                        const SizedBox(height: 8),
                        Text(
                          ZetraxFormat.rupiah(net),
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '↗  Selisih masuk dan keluar',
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

                  // Grouped Weekly Bar Chart (M1..M4)
                  ZetraxCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemasukan & pengeluaran',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'November 2026 · dalam juta rupiah',
                          style: TextStyle(fontSize: 13, color: zc.muted),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 160,
                          child: BarChart(
                            BarChartData(
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                leftTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, _) => Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        'M${v.toInt() + 1}',
                                        style: TextStyle(
                                            fontSize: 12, color: zc.muted),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              barGroups: [
                                _pairGroup(0, 4.4, 1.3, zc),
                                _pairGroup(1, 3.6, 1.5, zc),
                                _pairGroup(2, 4.8, 1.8, zc),
                                _pairGroup(3, 3.8, 1.6, zc),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              '↙ Masuk ${ZetraxFormat.compactRupiah(income)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: zc.incomeText,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Text(
                              '↗ Keluar ${ZetraxFormat.compactRupiah(expense)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: zc.expenseText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Category Breakdown Bars
                  ZetraxCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran per kategori',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ...sortedCats.take(4).map((e) {
                          final cat = categories.firstWhere(
                            (c) => c.id == e.key,
                            orElse: () => categories.first,
                          );
                          final pct =
                              ((e.value / safeExpense) * 100).round();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(cat.name,
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: zc.text)),
                                    Text(
                                      '$pct% · ${ZetraxFormat.rupiah(e.value)}',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: zc.muted),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(ZetraxRadius.pill),
                                  child: LinearProgressIndicator(
                                    value: (e.value / safeExpense)
                                        .clamp(0.0, 1.0),
                                    minHeight: 7,
                                    backgroundColor: zc.raised,
                                    valueColor:
                                        AlwaysStoppedAnimation(zc.primary),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ZetraxButton(
                    label: 'Lihat pratinjau & Export',
                    onPressed: () => _openPreviewAndExport(
                      net,
                      income,
                      expense,
                      filtered.length,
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

  BarChartGroupData _pairGroup(
    int x,
    double inc,
    double exp,
    ZetraxColors zc,
  ) {
    return BarChartGroupData(
      x: x,
      barsSpace: 6,
      barRods: [
        BarChartRodData(
          toY: inc,
          width: 18,
          color: zc.primary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
        BarChartRodData(
          toY: exp,
          width: 18,
          color: zc.expense,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }
}

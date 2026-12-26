import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/transaction_row.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _periodIndex = 1; // 0 = Minggu ini, 1 = Bulan ini
  bool _isRefreshing = false;

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) setState(() => _isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final profile = ref.watch(profileProvider);
    final settings = ref.watch(settingsProvider);
    final totalBalance = ref.watch(totalBalanceProvider);
    final monthlyIncome = ref.watch(monthlyIncomeProvider);
    final monthlyExpense = ref.watch(monthlyExpenseProvider);
    final transactions = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final wallets = ref.watch(walletsProvider);
    final goals = ref.watch(savingGoalsProvider);
    final installments = ref.watch(installmentsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final periodIncome =
        _periodIndex == 0 ? (monthlyIncome * 0.24).round() : monthlyIncome;
    final periodExpense =
        _periodIndex == 0 ? (monthlyExpense * 0.22).round() : monthlyExpense;
    final periodNet = periodIncome - periodExpense;
    final periodLabel = _periodIndex == 0 ? 'Minggu ini' : 'Bulan ini';

    // Top expense categories breakdown
    final expenseByCat = <String, int>{};
    for (final tx in transactions) {
      if (tx.type == TransactionType.expense) {
        expenseByCat[tx.categoryId] =
            (expenseByCat[tx.categoryId] ?? 0) + tx.amount;
      }
    }
    final rawExpSum = expenseByCat.values.fold<int>(0, (sum, v) => sum + v);
    final totalExpSum = rawExpSum < 1 ? 1 : rawExpSum;
    final sortedCats = expenseByCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCats = sortedCats.take(4).toList();

    final upcomingInstallment = installments
        .where((i) => i.status != InstallmentStatus.paidOff)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: zc.primary,
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Collapsing Header / App Bar with Notification bell & More menu
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  ZetraxSpace.s24,
                  ZetraxSpace.s16,
                  ZetraxSpace.s24,
                  ZetraxSpace.s8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            'Ringkasan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 32,
                              height: 40 / 32,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Notification bell with unread badge (PRD 5.3 / 6.16)
                        _NotificationBellButton(
                          unreadCount: unreadCount,
                          onTap: () => context.push('/notifications'),
                        ),
                        const SizedBox(width: 4),
                        // Adaptive More menu (PRD 5.3)
                        AdaptivePopupMenuButton.icon<String>(
                          icon: Icons.more_horiz_rounded,
                          items: const [
                            AdaptivePopupMenuItem(
                              label: 'Profil',
                              value: 'profile',
                              icon: 'person.crop.circle',
                            ),
                            AdaptivePopupMenuItem(
                              label: 'Pengaturan',
                              value: 'settings',
                              icon: 'gearshape',
                            ),
                            AdaptivePopupMenuItem(
                              label: 'Export Laporan',
                              value: 'reports',
                              icon: 'doc.text',
                            ),
                            AdaptivePopupMenuItem(
                              label: 'Ubah Tema',
                              value: 'theme',
                              icon: 'circle.lefthalf.filled',
                            ),
                            AdaptivePopupMenuDivider(),
                            AdaptivePopupMenuItem(
                              label: 'Keluar',
                              value: 'logout',
                              isDestructive: true,
                              icon: 'rectangle.portrait.and.arrow.right',
                            ),
                          ],
                          onSelected: (index, item) {
                            switch (item.value) {
                              case 'profile':
                                context.push('/profile');
                              case 'settings':
                                context.push('/settings');
                              case 'reports':
                                context.push('/reports');
                              case 'theme':
                                final nextMode = zc.isDark
                                    ? ZetraxThemeMode.light
                                    : ZetraxThemeMode.dark;
                                ref.read(settingsProvider.notifier).update(
                                      (s) => s.copyWith(themeMode: nextMode),
                                    );
                              case 'logout':
                                ref.read(authProvider.notifier).logout();
                                context.go('/login');
                            }
                          },
                          buttonStyle: PopupButtonStyle.glass,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Selamat pagi, ${profile.displayName} · 17 Nov 2026',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 16 / 13,
                              color: zc.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TopPillButton(
                          label: 'AI',
                          onTap: () => context.push('/assistant'),
                        ),
                        const SizedBox(width: 6),
                        _TopPillButton(
                          label: 'Pesan',
                          onTap: () => context.push('/chat'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ZetraxSpace.s24,
                ZetraxSpace.s12,
                ZetraxSpace.s24,
                safeBottom + 116,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate(
                  _isRefreshing
                      ? const [
                          ZetraxSkeletonBox(height: 162),
                          SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(child: ZetraxSkeletonBox(height: 104)),
                              SizedBox(width: 16),
                              Expanded(child: ZetraxSkeletonBox(height: 104)),
                            ],
                          ),
                          SizedBox(height: 20),
                          ZetraxSkeletonBox(height: 220),
                          SizedBox(height: 20),
                          ZetraxSkeletonBox(height: 220),
                        ]
                      : [
                          // 1. Balance Hero Card (Glass + Mint glow + Count-up)
                          _BalanceHeroCard(
                            totalBalance: totalBalance,
                            periodNet: periodNet,
                            periodLabel: periodLabel.toLowerCase(),
                            hideBalance: settings.hideBalance,
                            cardStyle: profile.cardStyle,
                            reduceTransparency: settings.reduceTransparency,
                            onToggleHide: () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(settingsProvider.notifier)
                                  .toggleHideBalance();
                            },
                          ),
                          const SizedBox(height: 16),

                          // 2. Period Selector + Income/Expense Cards
                          SizedBox(
                            width: double.infinity,
                            child: AdaptiveSegmentedControl(
                              labels: const ['Minggu ini', 'Bulan ini'],
                              selectedIndex: _periodIndex,
                              onValueChanged: (i) =>
                                  setState(() => _periodIndex = i),
                              color: zc.surface,
                              textColor: zc.muted,
                              selectedTextColor: zc.text,
                              showSelectedIcon: false,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _MetricSummaryCard(
                                  label: '↙ Pemasukan',
                                  amount: periodIncome,
                                  color: zc.incomeText,
                                  subtitle: periodLabel,
                                  hidden: settings.hideBalance,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _MetricSummaryCard(
                                  label: '↗ Pengeluaran',
                                  amount: periodExpense,
                                  color: zc.expenseText,
                                  subtitle: periodLabel,
                                  hidden: settings.hideBalance,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // 3. AI Quick Insight Banner (PRD 6.3 P1)
                          ZetraxCard(
                            padding: const EdgeInsets.all(ZetraxSpace.s16),
                            color: zc.tint,
                            onTap: () => context.push('/assistant'),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: zc.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 18,
                                    color: zc.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'INSIGHT ZETRAX AI',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: zc.primaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Pengeluaran makan terbesar (36%) bulan ini. Tanya saran hemat →',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // 4. Quick Actions: "Catat dengan caramu"
                          Text(
                            'Catat dengan caramu',
                            style: TextStyle(
                              fontSize: 18,
                              height: 24 / 18,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _QuickActionButton(
                                icon: Icons.add_rounded,
                                label: 'Manual',
                                onTap: () => context.push('/add-transaction'),
                              ),
                              _QuickActionButton(
                                icon: Icons.swap_horiz_rounded,
                                label: 'Transfer',
                                onTap: () => context.push('/transfer'),
                              ),
                              _QuickActionButton(
                                icon: Icons.mic_none_rounded,
                                label: 'Suara',
                                onTap: () => context.push('/voice-transaction'),
                              ),
                              _QuickActionButton(
                                icon: Icons.camera_alt_outlined,
                                label: 'Pindai',
                                onTap: () => context.push('/receipt-scanner'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // 5. Balance Trend Line Chart (fl_chart)
                          _BalanceTrendCard(
                            currentBalance: totalBalance,
                            hidden: settings.hideBalance,
                          ),
                          const SizedBox(height: 24),

                          // 6. Category Breakdown Donut Chart (fl_chart)
                          _CategoryDonutCard(
                            topCats: topCats,
                            categories: categories,
                            totalExpense: totalExpSum,
                            hidden: settings.hideBalance,
                          ),
                          const SizedBox(height: 24),

                          // 7. Saving Goals Progress
                          _SectionHeader(
                            title: 'Tujuan tabungan',
                            actionLabel: 'Lihat semua',
                            onTap: () => context.go('/plan?tab=1'),
                          ),
                          const SizedBox(height: 12),
                          ...goals.take(2).map(
                                (goal) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: ZetraxCard(
                                    onTap: () =>
                                        context.push('/goal/${goal.id}'),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              goal.name,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: zc.text,
                                              ),
                                            ),
                                            Text(
                                              '${goal.percent}%',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: zc.primaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          settings.hideBalance
                                              ? 'Rp ••••••••'
                                              : ZetraxFormat.rupiah(
                                                  goal.savedAmount),
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: zc.text,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                              ZetraxRadius.pill),
                                          child: LinearProgressIndicator(
                                            value: goal.progress,
                                            minHeight: 8,
                                            backgroundColor: zc.raised,
                                            valueColor: AlwaysStoppedAnimation(
                                                zc.primary),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'dari ${ZetraxFormat.rupiah(goal.targetAmount)}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: zc.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          const SizedBox(height: 12),

                          // 8. Upcoming Installment
                          if (upcomingInstallment.isNotEmpty) ...[
                            _SectionHeader(
                              title: 'Cicilan berikutnya',
                              actionLabel: '3 hari lagi',
                              onTap: () => context.go('/plan?tab=2'),
                            ),
                            const SizedBox(height: 12),
                            Builder(
                              builder: (context) {
                                final item = upcomingInstallment.first;
                                return ZetraxCard(
                                  onTap: () =>
                                      context.push('/installment/${item.id}'),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Angsuran ${item.paidTerms + 1}/${item.totalTerms} · Jatuh tempo ${ZetraxFormat.dayMonth(item.dueDate)}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: zc.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        settings.hideBalance
                                            ? 'Rp ••••••'
                                            : ZetraxFormat.rupiah(
                                                item.monthlyAmount),
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 24),
                          ],

                          // 9. 5 Recent Transactions
                          _SectionHeader(
                            title: 'Transaksi terbaru',
                            actionLabel: 'Lihat semua',
                            onTap: () => context.go('/transactions'),
                          ),
                          const SizedBox(height: 12),
                          if (transactions.isEmpty)
                            ZetraxEmptyState(
                              icon: Icons.receipt_long_rounded,
                              title: 'Belum ada transaksi',
                              subtitle:
                                  'Catat transaksi pertamamu lewat tombol + di bawah.',
                              actionLabel: 'Catat transaksi pertama',
                              onAction: () => context.push('/add-transaction'),
                            )
                          else
                            ...transactions.take(5).map((tx) {
                              final cat = categories
                                  .where((c) => c.id == tx.categoryId)
                                  .firstOrNull;
                              final wallet = wallets
                                  .where((w) => w.id == tx.walletId)
                                  .firstOrNull;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: TransactionRow(
                                  tx: tx,
                                  metadata:
                                      '${cat?.name ?? (tx.type == TransactionType.transfer ? 'Transfer' : 'Lainnya')} · ${wallet?.name ?? 'Dompet'}',
                                  hideAmount: settings.hideBalance,
                                  onTap: () =>
                                      context.push('/transaction/${tx.id}'),
                                ),
                              );
                            }),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopPillButton extends StatelessWidget {
  const _TopPillButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Material(
      color: zc.tint,
      borderRadius: BorderRadius.circular(ZetraxRadius.button),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZetraxRadius.button),
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: zc.primaryText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.unreadCount,
    required this.onTap,
  });

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Material(
      color: zc.surface,
      borderRadius: BorderRadius.circular(ZetraxRadius.button),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZetraxRadius.button),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ZetraxRadius.button),
            border: Border.all(color: zc.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.notifications_none_rounded, color: zc.text, size: 22),
              if (unreadCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: zc.primary,
                      borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                    ),
                    child: Text(
                      '$unreadCount',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: zc.onPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  const _BalanceHeroCard({
    required this.totalBalance,
    required this.periodNet,
    required this.periodLabel,
    required this.hideBalance,
    required this.cardStyle,
    required this.reduceTransparency,
    required this.onToggleHide,
  });

  final int totalBalance;
  final int periodNet;
  final String periodLabel;
  final bool hideBalance;
  final BalanceCardStyle cardStyle;
  final bool reduceTransparency;
  final VoidCallback onToggleHide;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final isSolid = cardStyle == BalanceCardStyle.solidGreen;
    final isMinimal = cardStyle == BalanceCardStyle.minimalSurface;

    final content = Stack(
      children: [
        if (!isMinimal)
          Positioned(
            right: -36,
            top: -54,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (isSolid ? Colors.white : zc.primary)
                        .withValues(alpha: 0.22),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(ZetraxSpace.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total saldo',
                    style: TextStyle(
                      fontSize: 13,
                      color: isSolid ? zc.onPrimary.withValues(alpha: 0.8) : zc.muted,
                    ),
                  ),
                  InkWell(
                    onTap: onToggleHide,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        hideBalance
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: isSolid ? zc.onPrimary : zc.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: CountUpRupiahText(
                  amount: totalBalance,
                  hidden: hideBalance,
                  style: TextStyle(
                    fontSize: 32,
                    height: 40 / 32,
                    fontWeight: FontWeight.w600,
                    color: isSolid ? zc.onPrimary : zc.text,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    periodNet >= 0 ? '↗' : '↘',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isSolid
                          ? zc.onPrimary
                          : (periodNet >= 0 ? zc.incomeText : zc.expenseText),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hideBalance
                          ? '•••• $periodLabel'
                          : '${ZetraxFormat.signedRupiah(periodNet)} $periodLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSolid
                            ? zc.onPrimary
                            : (periodNet >= 0 ? zc.incomeText : zc.expenseText),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    if (isMinimal) {
      return ZetraxCard(padding: EdgeInsets.zero, child: content);
    }
    if (isSolid) {
      return Container(
        decoration: BoxDecoration(
          color: zc.primary,
          borderRadius: BorderRadius.circular(ZetraxRadius.card),
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      );
    }
    return ZetraxGlassSurface(
      reduceTransparency: reduceTransparency,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          zc.tint.withValues(alpha: 0.9),
          zc.glass,
        ],
        stops: const [0.0, 0.72],
      ),
      child: content,
    );
  }
}

class _MetricSummaryCard extends StatelessWidget {
  const _MetricSummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.subtitle,
    required this.hidden,
  });

  final String label;
  final int amount;
  final Color color;
  final String subtitle;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return ZetraxCard(
      padding: const EdgeInsets.all(ZetraxSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: zc.muted)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              hidden ? 'Rp ••••••' : ZetraxFormat.rupiah(amount),
              style: TextStyle(
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(fontSize: 13, color: zc.muted)),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return SizedBox(
      width: 76,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(ZetraxRadius.button),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: zc.tint,
                borderRadius: BorderRadius.circular(ZetraxRadius.button),
              ),
              child: Icon(icon, size: 22, color: zc.primaryText),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: zc.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceTrendCard extends StatelessWidget {
  const _BalanceTrendCard({
    required this.currentBalance,
    required this.hidden,
  });

  final int currentBalance;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final spots = [
      const FlSpot(0, 14.2),
      const FlSpot(1, 13.5),
      const FlSpot(2, 12.1),
      const FlSpot(3, 11.4),
      const FlSpot(4, 10.9),
      FlSpot(5, (currentBalance / 1000000).clamp(1.0, 22.0)),
    ];

    return ZetraxCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tren saldo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: zc.text,
                ),
              ),
              Text(
                'Nov 2026',
                style: TextStyle(fontSize: 13, color: zc.muted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 156,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 20,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 10,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: zc.border,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: 10,
                      getTitlesWidget: (v, _) => Text(
                        v == 0 ? '0' : '${v.toInt()} jt',
                        style: TextStyle(fontSize: 12, color: zc.muted),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 2.5,
                      getTitlesWidget: (v, _) {
                        final label = switch (v.round()) {
                          0 => '1 Nov',
                          3 => '9 Nov',
                          5 => '17 Nov',
                          _ => '',
                        };
                        if (label.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            label,
                            style: TextStyle(fontSize: 12, color: zc.muted),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.25,
                    color: zc.primary,
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          zc.primary.withValues(alpha: 0.22),
                          zc.primary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hidden
                ? 'Saldo akhir Rp ••••••••'
                : 'Saldo akhir ${ZetraxFormat.rupiah(currentBalance)}',
            style: TextStyle(fontSize: 13, color: zc.muted),
          ),
        ],
      ),
    );
  }
}

class _CategoryDonutCard extends StatelessWidget {
  const _CategoryDonutCard({
    required this.topCats,
    required this.categories,
    required this.totalExpense,
    required this.hidden,
  });

  final List<MapEntry<String, int>> topCats;
  final List<CategoryItem> categories;
  final int totalExpense;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final palette = [
      zc.primary,
      const Color(0xFF4ADE80),
      zc.warning,
      const Color(0xFF0D9488),
    ];

    return ZetraxCard(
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
          const SizedBox(height: 6),
          Text(
            hidden
                ? 'Total Rp •••••• · November'
                : 'Total ${ZetraxFormat.rupiah(totalExpense)} · November',
            style: TextStyle(fontSize: 13, color: zc.muted),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 132,
                height: 132,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 42,
                        sectionsSpace: 3,
                        sections: List.generate(topCats.length, (i) {
                          return PieChartSectionData(
                            value: topCats[i].value.toDouble(),
                            color: palette[i % palette.length],
                            radius: 18,
                            showTitle: false,
                          );
                        }),
                      ),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                    ),
                    Text(
                      'November',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: zc.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(topCats.length, (i) {
                    final entry = topCats[i];
                    final cat = categories.firstWhere(
                      (c) => c.id == entry.key,
                      orElse: () => categories.first,
                    );
                    final pct = ((entry.value / totalExpense) * 100).round();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: palette[i % palette.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${cat.name} · $pct%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: zc.text,
                                  ),
                                ),
                                Text(
                                  hidden
                                      ? 'Rp ••••••'
                                      : ZetraxFormat.rupiah(entry.value),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: zc.muted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              actionLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: zc.primaryText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

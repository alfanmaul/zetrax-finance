import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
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
import '../../core/widgets/transaction_row.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

class PlanHubScreen extends ConsumerStatefulWidget {
  const PlanHubScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<PlanHubScreen> createState() => _PlanHubScreenState();
}

class _PlanHubScreenState extends ConsumerState<PlanHubScreen> {
  late int _tab;
  InstallmentStatus? _installmentFilter;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 2);
  }

  @override
  void didUpdateWidget(covariant PlanHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() => _tab = widget.initialTab.clamp(0, 2));
    }
  }

  void _openAddWalletSheet() {
    final nameCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final balCtrl = TextEditingController(text: '0');
    WalletType type = WalletType.ewallet;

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
                  'Tambah dompet',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 16),
                ZetraxInput(
                  label: 'Nama dompet',
                  controller: nameCtrl,
                  hintText: 'Contoh: Mandiri / OVO / Tabungan',
                ),
                const SizedBox(height: 12),
                ZetraxInput(
                  label: 'Nomor / keterangan singkat',
                  controller: subCtrl,
                  hintText: 'Contoh: Rekening gaji',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: WalletType.values
                      .map((t) => ZetraxChip(
                            label: t.label,
                            selected: type == t,
                            onTap: () => setModal(() => type = t),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                ZetraxInput(
                  label: 'Saldo awal',
                  controller: balCtrl,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 20),
                ZetraxButton(
                  label: 'Simpan dompet',
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    final bal = int.tryParse(
                          balCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    ref.read(walletsProvider.notifier).addWallet(
                          Wallet(
                            id: SupabaseService.newUuid(),
                            name: name,
                            type: type,
                            subtitle: subCtrl.text.trim().isEmpty
                                ? type.label
                                : subCtrl.text.trim(),
                            balance: bal,
                            colorValue: 0xFF16A34A,
                            iconCodePoint:
                                Icons.account_balance_wallet_rounded.codePoint,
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

  void _openCreateGoalSheet(List<Wallet> wallets) {
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan dompet terlebih dahulu.')),
      );
      return;
    }
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '5000000');
    String walletId = wallets.first.id;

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
                  'Buat tujuan tabungan',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 16),
                ZetraxInput(
                  label: 'Nama tujuan',
                  controller: nameCtrl,
                  hintText: 'Contoh: Laptop baru / Dana darurat',
                ),
                const SizedBox(height: 12),
                ZetraxInput(
                  label: 'Target nominal (Rp)',
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                Text(
                  'Dompet sumber',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: wallets
                      .where((w) => !w.archived)
                      .map((w) => ZetraxChip(
                            label: w.name,
                            selected: walletId == w.id,
                            onTap: () => setModal(() => walletId = w.id),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 20),
                ZetraxButton(
                  label: 'Buat tujuan',
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final target = int.tryParse(
                          targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    if (name.isEmpty || target <= 0) return;
                    ref.read(savingGoalsProvider.notifier).addGoal(
                          SavingGoal(
                            id: SupabaseService.newUuid(),
                            name: name,
                            targetAmount: target,
                            savedAmount: 0,
                            sourceWalletId: walletId,
                            deadline:
                                DateTime.now().add(const Duration(days: 180)),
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

  void _openAddInstallmentSheet(List<Wallet> wallets) {
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan dompet terlebih dahulu.')),
      );
      return;
    }
    final nameCtrl = TextEditingController();
    final monthlyCtrl = TextEditingController(text: '500000');
    final tenorCtrl = TextEditingController(text: '12');
    String walletId = wallets.first.id;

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
                  'Tambah cicilan',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 16),
                ZetraxInput(
                  label: 'Nama cicilan',
                  controller: nameCtrl,
                  hintText: 'Contoh: HP baru / Pendidikan',
                ),
                const SizedBox(height: 12),
                ZetraxInput(
                  label: 'Nominal per bulan (Rp)',
                  controller: monthlyCtrl,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                ZetraxInput(
                  label: 'Jumlah tenor (bulan)',
                  controller: tenorCtrl,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: wallets
                      .where((w) => !w.archived)
                      .map((w) => ZetraxChip(
                            label: w.name,
                            selected: walletId == w.id,
                            onTap: () => setModal(() => walletId = w.id),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 20),
                ZetraxButton(
                  label: 'Simpan cicilan',
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final monthly = int.tryParse(
                          monthlyCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    final tenor = int.tryParse(tenorCtrl.text.trim()) ?? 12;
                    if (name.isEmpty || monthly <= 0 || tenor <= 0) return;
                    ref.read(installmentsProvider.notifier).addInstallment(
                          InstallmentItem(
                            id: SupabaseService.newUuid(),
                            name: name,
                            totalLoan: monthly * tenor,
                            totalTerms: tenor,
                            paidTerms: 0,
                            monthlyAmount: monthly,
                            dueDate: DateTime(2026, 11, 25),
                            walletId: walletId,
                            status: InstallmentStatus.active,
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

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final wallets = ref.watch(walletsProvider);
    final totalBalance = ref.watch(totalBalanceProvider);
    final budgets = ref.watch(budgetsProvider);
    final transactions = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final goals = ref.watch(savingGoalsProvider);
    final installments = ref.watch(installmentsProvider);
    final settings = ref.watch(settingsProvider);

    final activeWallets = wallets.where((w) => !w.archived).toList();
    final allocatedTotal = goals.fold<int>(0, (s, g) => s + g.savedAmount);
    final dueThisMonth = installments
        .where((i) => i.status != InstallmentStatus.paidOff)
        .fold<int>(0, (s, i) => s + i.monthlyAmount);

    final filteredInstallments = _installmentFilter == null
        ? installments
        : installments
            .where((i) => i.status == _installmentFilter)
            .toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                ZetraxSpace.s24,
                ZetraxSpace.s16,
                ZetraxSpace.s24,
                ZetraxSpace.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dompet & Target',
                    style: TextStyle(
                      fontSize: 32,
                      height: 40 / 32,
                      fontWeight: FontWeight.w600,
                      color: zc.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Semua uangmu, di tempatnya.',
                    style: TextStyle(fontSize: 13, color: zc.muted),
                  ),
                  const SizedBox(height: 16),
                  AdaptiveSegmentedControl(
                    labels: const ['Dompet', 'Tujuan', 'Cicilan'],
                    selectedIndex: _tab,
                    onValueChanged: (i) => setState(() => _tab = i),
                    color: zc.surface,
                    textColor: zc.muted,
                    selectedTextColor: zc.text,
                    showSelectedIcon: false,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              ZetraxSpace.s24,
              0,
              ZetraxSpace.s24,
              MediaQuery.paddingOf(context).bottom + 148,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                _tab == 0
                    ? [
                        // Combined Wallet Balance Glass Card
                        ZetraxGlassSurface(
                          padding: const EdgeInsets.all(ZetraxSpace.s24),
                          reduceTransparency: settings.reduceTransparency,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total saldo di semua dompet',
                                style: TextStyle(fontSize: 13, color: zc.muted),
                              ),
                              const SizedBox(height: 10),
                              CountUpRupiahText(
                                amount: totalBalance,
                                hidden: settings.hideBalance,
                                style: TextStyle(
                                  fontSize: 32,
                                  height: 40 / 32,
                                  fontWeight: FontWeight.w600,
                                  color: zc.text,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '✓  ${activeWallets.length} dompet terhubung',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: zc.incomeText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Horizontal Wallet Carousel matching Figma
                        SizedBox(
                          height: 180,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: activeWallets.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final w = activeWallets[index];
                              return SizedBox(
                                width: 280,
                                child: ZetraxCard(
                                  onTap: () => context.push('/wallet/${w.id}'),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            w.name,
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              color: zc.text,
                                            ),
                                          ),
                                          if (w.isPrimary)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: zc.tint,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        ZetraxRadius.pill),
                                              ),
                                              child: Text(
                                                'Utama',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: zc.primaryText,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        w.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: zc.muted,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        settings.hideBalance
                                            ? 'Rp ••••••••'
                                            : ZetraxFormat.rupiah(w.balance),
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
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ZetraxButton(
                                label: 'Transfer',
                                icon: Icons.swap_horiz_rounded,
                                onPressed: () => context.push('/transfer'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ZetraxButton(
                                label: 'Tambah dompet',
                                emphasis: ZetraxButtonEmphasis.secondary,
                                onPressed: _openAddWalletSheet,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Category Budgets with 80% / 100% alerts (PRD 6.4 P1)
                        Text(
                          'Anggaran kategori',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...budgets.map((b) {
                          final cat = categories.firstWhere(
                            (c) => c.id == b.categoryId,
                            orElse: () => categories.first,
                          );
                          final spent = transactions
                              .where((t) =>
                                  t.type == TransactionType.expense &&
                                  t.categoryId == b.categoryId)
                              .fold<int>(0, (s, t) => s + t.amount);
                          final ratio = (spent / b.limitAmount).clamp(0.0, 1.5);
                          final isOver = ratio >= 1.0;
                          final isWarn = ratio >= 0.8 && !isOver;
                          final barColor = isOver
                              ? zc.expense
                              : isWarn
                                  ? zc.warning
                                  : zc.primary;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ZetraxCard(
                              padding: const EdgeInsets.all(ZetraxSpace.s16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        cat.name,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                        ),
                                      ),
                                      Text(
                                        '${(ratio * 100).round()}%',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: isOver
                                              ? zc.expenseText
                                              : isWarn
                                                  ? zc.warningText
                                                  : zc.primaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                        ZetraxRadius.pill),
                                    child: LinearProgressIndicator(
                                      value: ratio.clamp(0.0, 1.0),
                                      minHeight: 8,
                                      backgroundColor: zc.raised,
                                      valueColor:
                                          AlwaysStoppedAnimation(barColor),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${ZetraxFormat.rupiah(spent)} / ${ZetraxFormat.rupiah(b.limitAmount)}',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ]
                    : _tab == 1
                        ? [
                            ZetraxCard(
                              padding: const EdgeInsets.all(ZetraxSpace.s16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Dana yang sudah dialokasikan',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    settings.hideBalance
                                        ? 'Rp ••••••••'
                                        : ZetraxFormat.rupiah(allocatedTotal),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                      color: zc.text,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${goals.length} tujuan aktif · Selangkah demi selangkah',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...goals.map((g) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: ZetraxCard(
                                    padding:
                                        const EdgeInsets.all(ZetraxSpace.s16),
                                    onTap: () => context.push('/goal/${g.id}'),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              g.name,
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w600,
                                                color: zc.text,
                                              ),
                                            ),
                                            Text(
                                              '${g.percent}%',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: zc.primaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          settings.hideBalance
                                              ? 'Rp ••••••'
                                              : ZetraxFormat.rupiah(
                                                  g.savedAmount),
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: zc.text,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                              ZetraxRadius.pill),
                                          child: LinearProgressIndicator(
                                            value: g.progress,
                                            minHeight: 8,
                                            backgroundColor: zc.raised,
                                            valueColor: AlwaysStoppedAnimation(
                                                zc.primary),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'dari ${ZetraxFormat.rupiah(g.targetAmount)}',
                                          style: TextStyle(
                                              fontSize: 13, color: zc.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                )),
                            const SizedBox(height: 8),
                            ZetraxButton(
                              label: 'Buat tujuan baru',
                              onPressed: () =>
                                  _openCreateGoalSheet(activeWallets),
                            ),
                          ]
                        : [
                            ZetraxCard(
                              padding: const EdgeInsets.all(ZetraxSpace.s16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Perlu dibayar bulan ini',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    settings.hideBalance
                                        ? 'Rp ••••••••'
                                        : ZetraxFormat.rupiah(dueThisMonth),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                      color: zc.text,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${installments.length} tagihan · pengingat aktif H-3 & Hari-H',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ZetraxChip(
                                    label: 'Semua',
                                    selected: _installmentFilter == null,
                                    onTap: () => setState(
                                        () => _installmentFilter = null),
                                  ),
                                  const SizedBox(width: 8),
                                  ...InstallmentStatus.values.map(
                                    (s) => Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ZetraxChip(
                                        label: s.label,
                                        selected: _installmentFilter == s,
                                        onTap: () => setState(
                                            () => _installmentFilter = s),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...filteredInstallments.map((item) {
                              final pillColor = switch (item.status) {
                                InstallmentStatus.active => zc.primaryText,
                                InstallmentStatus.dueToday => zc.warningText,
                                InstallmentStatus.overdue => zc.expenseText,
                                InstallmentStatus.paidOff => zc.incomeText,
                              };
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ZetraxCard(
                                  onTap: () =>
                                      context.push('/installment/${item.id}'),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.name,
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w600,
                                                color: zc.text,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: zc.raised,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      ZetraxRadius.pill),
                                            ),
                                            child: Text(
                                              item.status.label,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: pillColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${ZetraxFormat.shortDate(item.dueDate)} · Angsuran ${item.paidTerms + 1}/${item.totalTerms}',
                                        style: TextStyle(
                                            fontSize: 13, color: zc.muted),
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
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                            ZetraxButton(
                              label: 'Tambah cicilan',
                              onPressed: () =>
                                  _openAddInstallmentSheet(activeWallets),
                            ),
                          ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WalletDetailScreen extends ConsumerWidget {
  const WalletDetailScreen({super.key, required this.walletId});
  final String walletId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final wallets = ref.watch(walletsProvider);
    final transactions = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final settings = ref.watch(settingsProvider);

    final wallet = wallets.where((w) => w.id == walletId).firstOrNull;
    if (wallet == null) {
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

    final walletTx = transactions
        .where((t) => t.walletId == wallet.id || t.toWalletId == wallet.id)
        .toList();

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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.chevron_left_rounded,
                            size: 28, color: zc.text),
                      ),
                      Text(
                        wallet.name,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          ref
                              .read(walletsProvider.notifier)
                              .archiveWallet(wallet.id);
                          context.pop();
                        },
                        icon: Icon(Icons.archive_outlined, color: zc.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ZetraxGlassSurface(
                    padding: const EdgeInsets.all(ZetraxSpace.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(wallet.subtitle,
                            style: TextStyle(fontSize: 13, color: zc.muted)),
                        const SizedBox(height: 10),
                        CountUpRupiahText(
                          amount: wallet.balance,
                          hidden: settings.hideBalance,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ZetraxButton(
                    label: 'Transfer dari ${wallet.name}',
                    onPressed: () => context.push('/transfer'),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Mutasi dompet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: zc.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...walletTx.map((tx) {
                    final cat = categories.firstWhere(
                      (c) => c.id == tx.categoryId,
                      orElse: () => categories.first,
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TransactionRow(
                        tx: tx,
                        metadata:
                            '${ZetraxFormat.dayMonth(tx.date)} · ${cat.name}',
                        hideAmount: settings.hideBalance,
                        onTap: () => context.push('/transaction/${tx.id}'),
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

class WalletTransferScreen extends ConsumerStatefulWidget {
  const WalletTransferScreen({super.key});

  @override
  ConsumerState<WalletTransferScreen> createState() =>
      _WalletTransferScreenState();
}

class _WalletTransferScreenState extends ConsumerState<WalletTransferScreen> {
  final _amountCtrl = TextEditingController(text: '500000');
  final _feeCtrl = TextEditingController(text: '0');
  String? _fromId;
  String? _toId;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final wallets =
        ref.watch(walletsProvider).where((w) => !w.archived).toList();
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;

    if (wallets.isEmpty) {
      return Scaffold(
        backgroundColor: zc.background,
        body: AnimatedMintBackdrop(
          reduceMotion: reduceMotion,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                child: ZetraxEmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Belum ada dompet',
                  subtitle:
                      'Tambahkan minimal dua dompet terlebih dahulu untuk melakukan transfer.',
                  actionLabel: 'Kembali',
                  onAction: () => context.pop(),
                ),
              ),
            ),
          ),
        ),
      );
    }

    _fromId ??= wallets.first.id;
    _toId ??= wallets.length > 1 ? wallets[1].id : wallets.first.id;

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.chevron_left_rounded,
                            size: 28, color: zc.text),
                      ),
                      Text(
                        'Transfer antar dompet',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Dari dompet',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: wallets
                        .map((w) => ZetraxChip(
                              label: w.name,
                              selected: _fromId == w.id,
                              onTap: () => setState(() => _fromId = w.id),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Ke dompet',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: zc.text)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: wallets
                        .map((w) => ZetraxChip(
                              label: w.name,
                              selected: _toId == w.id,
                              onTap: () => setState(() => _toId = w.id),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  ZetraxInput(
                    label: 'Nominal transfer (Rp)',
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  ZetraxInput(
                    label: 'Biaya admin (opsional)',
                    controller: _feeCtrl,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 24),
                  ZetraxButton(
                    label: 'Kirim transfer',
                    onPressed: _fromId != _toId
                        ? () {
                            final amt = int.tryParse(_amountCtrl.text
                                    .replaceAll(RegExp(r'[^0-9]'), '')) ??
                                0;
                            final fee = int.tryParse(_feeCtrl.text
                                    .replaceAll(RegExp(r'[^0-9]'), '')) ??
                                0;
                            if (amt <= 0) return;
                            final fromW =
                                wallets.firstWhere((w) => w.id == _fromId);
                            final toW =
                                wallets.firstWhere((w) => w.id == _toId);
                            ref
                                .read(transactionsProvider.notifier)
                                .addTransaction(
                                  TransactionItem(
                                    id: 'tx_trf_${DateTime.now().millisecondsSinceEpoch}',
                                    title:
                                        'Transfer ${fromW.name} → ${toW.name}',
                                    amount: amt,
                                    type: TransactionType.transfer,
                                    categoryId: 'c_tagihan',
                                    walletId: fromW.id,
                                    toWalletId: toW.id,
                                    adminFee: fee,
                                    date: zetraxReferenceNow,
                                  ),
                                );
                            HapticFeedback.mediumImpact();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Transfer ${ZetraxFormat.rupiah(amt)} ke ${toW.name} berhasil',
                                ),
                              ),
                            );
                            context.pop();
                          }
                        : null,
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

class GoalDetailScreen extends ConsumerStatefulWidget {
  const GoalDetailScreen({super.key, required this.goalId});
  final String goalId;

  @override
  ConsumerState<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends ConsumerState<GoalDetailScreen> {
  bool _celebrate = false;

  void _openDepositSheet(SavingGoal goal, List<Wallet> wallets,
      {bool withdraw = false}) {
    final ctrl = TextEditingController(text: '500000');
    String walletId = goal.sourceWalletId;

    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium],
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  withdraw ? 'Tarik dana tujuan' : 'Setor dana ke tujuan',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: ctx.zc.text,
                  ),
                ),
                const SizedBox(height: 16),
                ZetraxInput(
                  label: 'Nominal (Rp)',
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: wallets
                      .where((w) => !w.archived)
                      .map((w) => ZetraxChip(
                            label: w.name,
                            selected: walletId == w.id,
                            onTap: () => setModal(() => walletId = w.id),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 20),
                ZetraxButton(
                  label: withdraw ? 'Tarik dana' : 'Setor sekarang',
                  onPressed: () {
                    final amt = int.tryParse(
                          ctrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    if (amt <= 0) return;
                    final hit = ref
                        .read(savingGoalsProvider.notifier)
                        .depositOrWithdraw(
                          goalId: goal.id,
                          amount: amt,
                          walletId: walletId,
                          withdraw: withdraw,
                        );
                    Navigator.of(ctx).pop();
                    if (hit) {
                      HapticFeedback.heavyImpact();
                      setState(() => _celebrate = true);
                    }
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
    final goals = ref.watch(savingGoalsProvider);
    final wallets = ref.watch(walletsProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    final goal = goals.where((g) => g.id == widget.goalId).firstOrNull;
    if (goal == null) {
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

    final diffRemaining = goal.targetAmount - goal.savedAmount;
    final remaining = diffRemaining < 0 ? 0 : diffRemaining;
    final suggestedMonthly = (remaining / 6).ceil();

    return Scaffold(
      backgroundColor: zc.background,
      body: Stack(
        children: [
          AnimatedMintBackdrop(
            reduceMotion: reduceMotion,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: ListView(
                    padding: const EdgeInsets.all(ZetraxSpace.s24),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => context.pop(),
                            icon: Icon(Icons.chevron_left_rounded,
                                size: 28, color: zc.text),
                          ),
                          Text(
                            goal.name,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ZetraxGlassSurface(
                        padding: const EdgeInsets.all(ZetraxSpace.s24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Terkumpul',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted)),
                                Text('${goal.percent}%',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: zc.primaryText)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            CountUpRupiahText(
                              amount: goal.savedAmount,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w600,
                                color: zc.text,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(ZetraxRadius.pill),
                              child: LinearProgressIndicator(
                                value: goal.progress,
                                minHeight: 10,
                                backgroundColor: zc.raised,
                                valueColor: AlwaysStoppedAnimation(zc.primary),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Target ${ZetraxFormat.rupiah(goal.targetAmount)} · Sisa ${ZetraxFormat.rupiah(remaining)}',
                              style: TextStyle(fontSize: 13, color: zc.muted),
                            ),
                            if (remaining > 0) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Saran setoran: ${ZetraxFormat.rupiah(suggestedMonthly)}/bulan',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: zc.primaryText,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 6),
                              Text(
                                '🎉 Target tabungan tercapai!',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: zc.incomeText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ZetraxButton(
                              label: 'Setor dana',
                              onPressed: () =>
                                  _openDepositSheet(goal, wallets),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ZetraxButton(
                              label: 'Tarik dana',
                              emphasis: ZetraxButtonEmphasis.secondary,
                              onPressed: () => _openDepositSheet(goal, wallets,
                                  withdraw: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Riwayat setoran',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...goal.deposits.map((d) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ZetraxCard(
                              padding: const EdgeInsets.all(ZetraxSpace.s16),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.isWithdrawal
                                            ? 'Penarikan dana'
                                            : 'Setoran rutin',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                        ),
                                      ),
                                      Text(
                                        ZetraxFormat.shortDate(d.date),
                                        style: TextStyle(
                                            fontSize: 13, color: zc.muted),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    ZetraxFormat.signedRupiah(
                                        d.isWithdrawal ? -d.amount : d.amount),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: d.isWithdrawal
                                          ? zc.expenseText
                                          : zc.incomeText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ZetraxConfettiOverlay(active: _celebrate),
        ],
      ),
    );
  }
}

class InstallmentDetailScreen extends ConsumerWidget {
  const InstallmentDetailScreen({super.key, required this.installmentId});
  final String installmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final items = ref.watch(installmentsProvider);
    final wallets = ref.watch(walletsProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    final item = items.where((i) => i.id == installmentId).firstOrNull;
    if (item == null) {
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

    void openPayDialog() {
      String selectedWalletId = item.walletId;
      AdaptiveBottomSheet.show<void>(
        context: context,
        detents: const [AdaptiveSheetDetent.medium],
        showDragHandle: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModal) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ZetraxSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tandai angsuran dibayar',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: ctx.zc.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Otomatis mencatat pengeluaran ${ZetraxFormat.rupiah(item.monthlyAmount)} dan memajukan tenor.',
                    style: TextStyle(fontSize: 14, color: ctx.zc.muted),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: wallets
                        .where((w) => !w.archived)
                        .map((w) => ZetraxChip(
                              label: w.name,
                              selected: selectedWalletId == w.id,
                              onTap: () =>
                                  setModal(() => selectedWalletId = w.id),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 20),
                  ZetraxButton(
                    label: 'Konfirmasi bayar',
                    onPressed: () {
                      ref
                          .read(installmentsProvider.notifier)
                          .markPaid(item.id, selectedWalletId);
                      HapticFeedback.mediumImpact();
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Pembayaran cicilan tercatat & transaksi dibuat'),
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

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.chevron_left_rounded,
                            size: 28, color: zc.text),
                      ),
                      Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ZetraxCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cicilan per bulan',
                            style: TextStyle(fontSize: 13, color: zc.muted)),
                        const SizedBox(height: 8),
                        Text(
                          ZetraxFormat.rupiah(item.monthlyAmount),
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Terbayar ${item.paidTerms} dari ${item.totalTerms} tenor · Sisa ${ZetraxFormat.rupiah(item.remainingAmount)}',
                          style: TextStyle(fontSize: 13, color: zc.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (item.status != InstallmentStatus.paidOff)
                    ZetraxButton(
                      label: 'Tandai dibayar',
                      onPressed: openPayDialog,
                    ),
                  const SizedBox(height: 20),
                  ZetraxCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengingat lokal (offline-ready)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: item.reminders
                              .map((r) => ZetraxChip(
                                    label: r,
                                    selected: true,
                                    onTap: () {},
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Riwayat pembayaran',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: zc.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...item.payments.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ZetraxCard(
                          padding: const EdgeInsets.all(ZetraxSpace.s16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Angsuran ${p.termNumber}/${item.totalTerms}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: zc.text,
                                    ),
                                  ),
                                  Text(
                                    ZetraxFormat.shortDate(p.date),
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted),
                                  ),
                                ],
                              ),
                              Text(
                                ZetraxFormat.rupiah(p.amount),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: zc.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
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
import 'transaction_detail_screen.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  TransactionType? _typeFilter;
  String? _walletFilterId;
  String? _categoryFilterId;
  bool _sortNewestFirst = true;
  String? _selectedTxId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet(
    List<Wallet> wallets,
    List<CategoryItem> categories,
  ) {
    AdaptiveBottomSheet.show<void>(
      context: context,
      detents: const [AdaptiveSheetDetent.medium, AdaptiveSheetDetent.large],
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final zc = ctx.zc;
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filter transaksi',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: zc.text,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _typeFilter = null;
                              _walletFilterId = null;
                              _categoryFilterId = null;
                              _sortNewestFirst = true;
                            });
                            Navigator.of(ctx).pop();
                          },
                          child: Text(
                            'Reset',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: zc.primaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Urutkan',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: zc.muted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ZetraxChip(
                          label: 'Terbaru',
                          selected: _sortNewestFirst,
                          onTap: () {
                            setState(() => _sortNewestFirst = true);
                            setModalState(() {});
                          },
                        ),
                        ZetraxChip(
                          label: 'Terlama',
                          selected: !_sortNewestFirst,
                          onTap: () {
                            setState(() => _sortNewestFirst = false);
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Dompet',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: zc.muted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ZetraxChip(
                          label: 'Semua dompet',
                          selected: _walletFilterId == null,
                          onTap: () {
                            setState(() => _walletFilterId = null);
                            setModalState(() {});
                          },
                        ),
                        ...wallets.map(
                          (w) => ZetraxChip(
                            label: w.name,
                            selected: _walletFilterId == w.id,
                            onTap: () {
                              setState(() => _walletFilterId = w.id);
                              setModalState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Kategori',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: zc.muted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ZetraxChip(
                          label: 'Semua kategori',
                          selected: _categoryFilterId == null,
                          onTap: () {
                            setState(() => _categoryFilterId = null);
                            setModalState(() {});
                          },
                        ),
                        ...categories.map(
                          (c) => ZetraxChip(
                            label: c.name,
                            selected: _categoryFilterId == c.id,
                            onTap: () {
                              setState(() => _categoryFilterId = c.id);
                              setModalState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ZetraxButton(
                      label: 'Terapkan filter',
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final allTx = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final wallets = ref.watch(walletsProvider);
    final settings = ref.watch(settingsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isTwoPane = width >= 840;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = allTx.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_walletFilterId != null &&
          tx.walletId != _walletFilterId &&
          tx.toWalletId != _walletFilterId) {
        return false;
      }
      if (_categoryFilterId != null && tx.categoryId != _categoryFilterId) {
        return false;
      }
      if (query.isNotEmpty) {
        final catName = categories
            .firstWhere((c) => c.id == tx.categoryId,
                orElse: () => categories.first)
            .name
            .toLowerCase();
        final matchTitle = tx.title.toLowerCase().contains(query);
        final matchCat = catName.contains(query);
        final matchAmount = tx.amount.toString().contains(query);
        if (!matchTitle && !matchCat && !matchAmount) return false;
      }
      return true;
    }).toList();

    if (!_sortNewestFirst) {
      filtered.sort((a, b) => a.date.compareTo(b.date));
    }

    // Group by calendar day
    final grouped = <String, List<TransactionItem>>{};
    for (final tx in filtered) {
      final key = ZetraxFormat.dayGroupLabel(tx.date, zetraxReferenceNow);
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    final hasExtraFilters =
        _walletFilterId != null || _categoryFilterId != null || !_sortNewestFirst;

    final listContent = SafeArea(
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
                    'Transaksi',
                    style: TextStyle(
                      fontSize: 32,
                      height: 40 / 32,
                      fontWeight: FontWeight.w600,
                      color: zc.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${filtered.length} transaksi tercatat · November 2026',
                    style: TextStyle(fontSize: 13, color: zc.muted),
                  ),
                  const SizedBox(height: 16),
                  ZetraxInput(
                    label: 'Cari transaksi',
                    controller: _searchCtrl,
                    hintText: 'Cari nama, kategori, atau nominal',
                    onChanged: (_) => setState(() {}),
                    prefix: Icon(Icons.search_rounded, color: zc.muted),
                    suffix: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            icon: Icon(Icons.close_rounded, color: zc.muted),
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ZetraxChip(
                                label: 'Semua',
                                selected: _typeFilter == null,
                                onTap: () => setState(() => _typeFilter = null),
                              ),
                              const SizedBox(width: 8),
                              ZetraxChip(
                                label: 'Keluar',
                                selected: _typeFilter == TransactionType.expense,
                                onTap: () => setState(
                                  () => _typeFilter = TransactionType.expense,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ZetraxChip(
                                label: 'Masuk',
                                selected: _typeFilter == TransactionType.income,
                                onTap: () => setState(
                                  () => _typeFilter = TransactionType.income,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 108,
                        child: ZetraxButton(
                          label: hasExtraFilters ? 'Filter •' : 'Filter',
                          emphasis: ZetraxButtonEmphasis.secondary,
                          onPressed: () =>
                              _openFilterSheet(wallets, categories),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: ZetraxSpace.s24),
              sliver: SliverToBoxAdapter(
                child: ZetraxEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Tidak ada transaksi cocok',
                  subtitle:
                      'Coba ubah kata kunci pencarian atau hapus filter aktif.',
                  actionLabel: 'Tampilkan semua',
                  onAction: () {
                    _searchCtrl.clear();
                    setState(() {
                      _typeFilter = null;
                      _walletFilterId = null;
                      _categoryFilterId = null;
                    });
                  },
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ZetraxSpace.s24,
                0,
                ZetraxSpace.s24,
                MediaQuery.paddingOf(context).bottom + 148,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final entry = grouped.entries.elementAt(index);
                    final dayTotal = entry.value.fold<int>(0, (sum, tx) {
                      if (tx.type == TransactionType.income) return sum + tx.amount;
                      if (tx.type == TransactionType.expense) {
                        return sum - tx.amount;
                      }
                      return sum;
                    });

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: zc.muted,
                                ),
                              ),
                              Text(
                                settings.hideBalance
                                    ? 'Rp ••••••'
                                    : ZetraxFormat.signedRupiah(dayTotal),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: dayTotal >= 0
                                      ? zc.incomeText
                                      : zc.muted,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...entry.value.map((tx) {
                            final cat = categories.firstWhere(
                              (c) => c.id == tx.categoryId,
                              orElse: () => categories.first,
                            );
                            final meta =
                                '${ZetraxFormat.timeHm(tx.date)} · ${cat.name}';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Dismissible(
                                key: ValueKey(tx.id),
                                background: Container(
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.only(left: 20),
                                  decoration: BoxDecoration(
                                    color: zc.tint,
                                    borderRadius: BorderRadius.circular(
                                        ZetraxRadius.card),
                                  ),
                                  child: Icon(Icons.copy_rounded,
                                      color: zc.primaryText),
                                ),
                                secondaryBackground: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: zc.expense.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(
                                        ZetraxRadius.card),
                                  ),
                                  child: Icon(Icons.delete_outline_rounded,
                                      color: zc.expenseText),
                                ),
                                confirmDismiss: (dir) async {
                                  HapticFeedback.lightImpact();
                                  if (dir == DismissDirection.startToEnd) {
                                    // Swipe right -> duplicate transaction
                                    final copy = TransactionItem(
                                      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
                                      title: '${tx.title} (Salinan)',
                                      amount: tx.amount,
                                      type: tx.type,
                                      categoryId: tx.categoryId,
                                      walletId: tx.walletId,
                                      date: zetraxReferenceNow,
                                      note: tx.note,
                                    );
                                    ref
                                        .read(transactionsProvider.notifier)
                                        .addTransaction(copy);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Transaksi diduplikasi')),
                                    );
                                    return false;
                                  }
                                  return true;
                                },
                                onDismissed: (_) {
                                  ref
                                      .read(transactionsProvider.notifier)
                                      .deleteTransaction(tx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text('“${tx.title}” dihapus'),
                                      action: SnackBarAction(
                                        label: 'Urungkan',
                                        onPressed: () {
                                          ref
                                              .read(transactionsProvider.notifier)
                                              .restoreTransaction(tx);
                                        },
                                      ),
                                    ),
                                  );
                                },
                                child: TransactionRow(
                                  tx: tx,
                                  metadata: meta,
                                  hideAmount: settings.hideBalance,
                                  onTap: () {
                                    if (isTwoPane) {
                                      setState(() => _selectedTxId = tx.id);
                                    } else {
                                      context.push('/transaction/${tx.id}');
                                    }
                                  },
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  },
                  childCount: grouped.length,
                ),
              ),
            ),
        ],
      ),
    );

    if (!isTwoPane) return listContent;

    final activeDetailId =
        _selectedTxId ?? (filtered.isNotEmpty ? filtered.first.id : null);

    return Row(
      children: [
        Expanded(flex: 5, child: listContent),
        Container(width: 1, color: zc.border),
        Expanded(
          flex: 5,
          child: activeDetailId == null
              ? const Center(child: Text('Pilih transaksi untuk melihat detail'))
              : TransactionDetailScreen(
                  transactionId: activeDetailId,
                  embedded: true,
                ),
        ),
      ],
    );
  }
}

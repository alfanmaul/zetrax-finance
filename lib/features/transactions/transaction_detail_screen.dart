import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.embedded = false,
  });

  final String transactionId;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final txs = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final wallets = ref.watch(walletsProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;

    final tx = txs.where((t) => t.id == transactionId).firstOrNull;
    if (tx == null) {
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

    final cat = categories.firstWhere(
      (c) => c.id == tx.categoryId,
      orElse: () => categories.first,
    );
    final wallet = wallets.firstWhere(
      (w) => w.id == tx.walletId,
      orElse: () => wallets.first,
    );
    final isIncome = tx.type == TransactionType.income;
    final accentColor = isIncome ? zc.incomeText : zc.expenseText;

    final body = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ZetraxSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!embedded) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.chevron_left_rounded,
                            size: 28, color: zc.text),
                      ),
                      Text(
                        'Detail transaksi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            context.push('/edit-transaction/${tx.id}'),
                        icon: Icon(Icons.edit_outlined, color: zc.primaryText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                ZetraxCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isIncome
                              ? zc.tint
                              : zc.expense.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(ZetraxRadius.pill),
                        ),
                        child: Text(
                          isIncome ? '↙ Pemasukan' : '↗ Pengeluaran',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ZetraxFormat.signedRupiah(
                            isIncome ? tx.amount : -tx.amount),
                        style: TextStyle(
                          fontSize: 32,
                          height: 40 / 32,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tx.title,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: zc.text,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ZetraxCard(
                  child: Column(
                    children: [
                      _DetailRow(label: 'Kategori', value: cat.name),
                      Divider(color: zc.border, height: 24),
                      _DetailRow(label: 'Dompet', value: wallet.name),
                      Divider(color: zc.border, height: 24),
                      _DetailRow(
                        label: 'Tanggal & waktu',
                        value:
                            '${ZetraxFormat.shortDate(tx.date)} · ${ZetraxFormat.timeHm(tx.date)}',
                      ),
                      if (tx.recurringPeriod != null) ...[
                        Divider(color: zc.border, height: 24),
                        _DetailRow(
                          label: 'Berulang',
                          value: tx.recurringPeriod!,
                        ),
                      ],
                      if (tx.receiptLabel != null) ...[
                        Divider(color: zc.border, height: 24),
                        _DetailRow(
                          label: 'Lampiran struk',
                          value: tx.receiptLabel!,
                        ),
                      ],
                      if (tx.note.isNotEmpty) ...[
                        Divider(color: zc.border, height: 24),
                        _DetailRow(label: 'Catatan', value: tx.note),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ZetraxButton(
                        label: 'Edit',
                        emphasis: ZetraxButtonEmphasis.secondary,
                        onPressed: () =>
                            context.push('/edit-transaction/${tx.id}'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ZetraxButton(
                        label: 'Hapus',
                        emphasis: ZetraxButtonEmphasis.destructive,
                        onPressed: () {
                          AdaptiveAlertDialog.show(
                            context: context,
                            title: 'Hapus transaksi?',
                            message:
                                'Saldo ${wallet.name} akan disesuaikan otomatis.',
                            actions: [
                              AlertAction(
                                title: 'Batal',
                                style: AlertActionStyle.cancel,
                                onPressed: () {},
                              ),
                              AlertAction(
                                title: 'Hapus',
                                style: AlertActionStyle.destructive,
                                onPressed: () {
                                  ref
                                      .read(transactionsProvider.notifier)
                                      .deleteTransaction(tx);
                                  if (!embedded && context.canPop()) {
                                    context.pop();
                                  }
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (embedded) return body;

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(reduceMotion: reduceMotion, child: body),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: zc.muted)),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../state/models.dart';
import '../theme/zetrax_tokens.dart';
import '../utils/formatters.dart';

/// Two-line Rupiah transaction row matching `Zetrax / Transaksi Rupiah` in Figma:
/// 40x40 rounded-8 direction icon (`↙`/`↗`/`⇄`), full-width title, metadata left
/// and tabular Rupiah amount aligned right below.
class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.tx,
    required this.metadata,
    required this.onTap,
    this.hideAmount = false,
  });

  final TransactionItem tx;
  final String metadata;
  final VoidCallback onTap;
  final bool hideAmount;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;

    final String arrow = isTransfer ? '⇄' : (isIncome ? '↙' : '↗');
    final Color accentColor = isTransfer
        ? zc.primaryText
        : (isIncome ? zc.incomeText : zc.expenseText);

    final String amountStr = hideAmount
        ? 'Rp ••••••'
        : isTransfer
            ? ZetraxFormat.rupiah(tx.amount)
            : ZetraxFormat.signedRupiah(isIncome ? tx.amount : -tx.amount);

    return Material(
      color: zc.surface,
      borderRadius: BorderRadius.circular(ZetraxRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZetraxRadius.card),
        child: Container(
          padding: const EdgeInsets.all(ZetraxSpace.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ZetraxRadius.card),
            border: Border.all(
              color: zc.border.withValues(alpha: 0.45),
              width: 0.75,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: zc.raised,
                  borderRadius: BorderRadius.circular(ZetraxRadius.small),
                ),
                alignment: Alignment.center,
                child: Text(
                  arrow,
                  style: TextStyle(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w600,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        height: 24 / 16,
                        fontWeight: FontWeight.w600,
                        color: zc.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            metadata,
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
                        Text(
                          amountStr,
                          style: TextStyle(
                            fontSize: 13,
                            height: 16 / 13,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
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
}

import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.editTransactionId,
    this.prefillTitle,
    this.prefillAmount,
    this.prefillCategoryId,
    this.prefillWalletId,
    this.prefillReceiptLabel,
    this.source = TransactionSource.manual,
  });

  final String? editTransactionId;
  final String? prefillTitle;
  final int? prefillAmount;
  final String? prefillCategoryId;
  final String? prefillWalletId;
  final String? prefillReceiptLabel;
  final TransactionSource source;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState
    extends ConsumerState<TransactionFormScreen> {
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late TransactionType _type;
  String _digits = '';
  String? _categoryId;
  String? _walletId;
  DateTime _date = zetraxReferenceNow;
  String? _recurring;
  TransactionItem? _existing;

  @override
  void initState() {
    super.initState();
    _type = TransactionType.expense;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final txs = ref.read(transactionsProvider);
      if (widget.editTransactionId != null) {
        final found =
            txs.where((t) => t.id == widget.editTransactionId).firstOrNull;
        if (found != null) {
          setState(() {
            _existing = found;
            _type = found.type == TransactionType.income
                ? TransactionType.income
                : TransactionType.expense;
            _digits = found.amount.toString();
            _titleCtrl.text = found.title;
            _noteCtrl.text = found.note;
            _categoryId = found.categoryId;
            _walletId = found.walletId;
            _date = found.date;
            _recurring = found.recurringPeriod;
          });
          return;
        }
      }
      if (widget.prefillAmount != null) {
        _digits = widget.prefillAmount.toString();
      }
      if (widget.prefillTitle != null) {
        _titleCtrl.text = widget.prefillTitle!;
      }
      _categoryId = widget.prefillCategoryId ?? 'c_makanan';
      _walletId = widget.prefillWalletId ?? 'w_bca';
      setState(() {});
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _amount => int.tryParse(_digits.isEmpty ? '0' : _digits) ?? 0;

  void _appendKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == '⌫') {
        if (_digits.isNotEmpty) {
          _digits = _digits.substring(0, _digits.length - 1);
        }
      } else if (_digits.length < 10) {
        if (_digits.isEmpty && (key == '0' || key == '000')) return;
        _digits = '$_digits$key';
      }
    });
  }

  void _fillSample() {
    setState(() {
      _digits = '45000';
      _titleCtrl.text = 'Sarapan & kopi';
      _categoryId = _type == TransactionType.income ? 'c_gaji' : 'c_makanan';
      _walletId = 'w_gopay';
    });
  }

  void _pickCategory(List<CategoryItem> categories) {
    final relevant = categories.where((c) => c.type == _type).toList();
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
                'Pilih kategori',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: ctx.zc.text,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: relevant.map((c) {
                  return ZetraxChip(
                    label: c.name,
                    selected: _categoryId == c.id,
                    onTap: () {
                      setState(() => _categoryId = c.id);
                      Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _pickWallet(List<Wallet> wallets) {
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
                'Pilih dompet',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: ctx.zc.text,
                ),
              ),
              const SizedBox(height: 16),
              ...wallets.where((w) => !w.archived).map((w) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ZetraxCard(
                    padding: const EdgeInsets.all(ZetraxSpace.s16),
                    onTap: () {
                      setState(() => _walletId = w.id);
                      Navigator.of(ctx).pop();
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          w.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: ctx.zc.text,
                          ),
                        ),
                        Text(
                          ZetraxFormat.rupiah(w.balance),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: ctx.zc.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    if (_amount <= 0) return;
    final categories = ref.read(categoriesProvider);
    final wallets = ref.read(walletsProvider);
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buat dompet terlebih dahulu di tab Dompet.'),
        ),
      );
      return;
    }
    final fallbackCat =
        categories.where((c) => c.type == _type).firstOrNull ??
            categories.firstOrNull;
    final catId = _categoryId ?? fallbackCat?.id ?? '';
    final wId = _walletId ?? wallets.first.id;
    final matchedCat = categories.where((c) => c.id == catId).firstOrNull;
    final title = _titleCtrl.text.trim().isEmpty
        ? (matchedCat?.name ?? 'Transaksi')
        : _titleCtrl.text.trim();

    if (_existing != null) {
      final updated = _existing!.copyWith(
        title: title,
        amount: _amount,
        type: _type,
        categoryId: catId,
        walletId: wId,
        date: _date,
        note: _noteCtrl.text.trim(),
        recurringPeriod: _recurring,
      );
      ref
          .read(transactionsProvider.notifier)
          .updateTransaction(_existing!, updated);
    } else {
      ref.read(transactionsProvider.notifier).addTransaction(
            TransactionItem(
              id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
              title: title,
              amount: _amount,
              type: _type,
              categoryId: catId,
              walletId: wId,
              date: _date,
              note: _noteCtrl.text.trim(),
              receiptLabel: widget.prefillReceiptLabel,
              source: widget.source,
              recurringPeriod: _recurring,
            ),
          );
    }
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _existing != null
              ? 'Transaksi diperbarui'
              : 'Transaksi ${ZetraxFormat.rupiah(_amount)} tersimpan',
        ),
      ),
    );
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final categories = ref.watch(categoriesProvider);
    final wallets = ref.watch(walletsProvider);
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;

    final selectedCat = categories
        .where((c) => c.id == _categoryId && c.type == _type)
        .firstOrNull;
    final selectedWallet =
        wallets.where((w) => w.id == _walletId).firstOrNull;

    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(Icons.chevron_left_rounded,
                              size: 28, color: zc.text),
                        ),
                        Expanded(
                          child: Text(
                            _existing != null
                                ? 'Edit transaksi'
                                : 'Tambah transaksi',
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(Icons.close_rounded, color: zc.muted),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: ZetraxSpace.s24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdaptiveSegmentedControl(
                            labels: const ['Pengeluaran', 'Pemasukan'],
                            selectedIndex:
                                _type == TransactionType.expense ? 0 : 1,
                            onValueChanged: (i) {
                              setState(() {
                                _type = i == 0
                                    ? TransactionType.expense
                                    : TransactionType.income;
                                _categoryId = _type == TransactionType.expense
                                    ? 'c_makanan'
                                    : 'c_gaji';
                              });
                            },
                            color: zc.surface,
                            textColor: zc.muted,
                            selectedTextColor: zc.text,
                            showSelectedIcon: false,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Nominal',
                                        style: TextStyle(
                                            fontSize: 13, color: zc.muted)),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        ZetraxFormat.rupiah(_amount),
                                        style: TextStyle(
                                          fontSize: 32,
                                          height: 40 / 32,
                                          fontWeight: FontWeight.w600,
                                          color: _amount == 0 ? zc.muted : zc.text,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              ActionChip(
                                label: Text(
                                  'Isi contoh',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: zc.primaryText,
                                  ),
                                ),
                                backgroundColor: zc.tint,
                                side: BorderSide.none,
                                onPressed: _fillSample,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ZetraxInput(
                            label: 'Nama transaksi',
                            controller: _titleCtrl,
                            hintText: 'Contoh: belanja bulanan',
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ZetraxCard(
                                  padding: const EdgeInsets.all(14),
                                  onTap: () => _pickCategory(categories),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Kategori',
                                          style: TextStyle(
                                              fontSize: 12, color: zc.muted)),
                                      const SizedBox(height: 4),
                                      Text(
                                        selectedCat?.name ?? 'Pilih kategori',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ZetraxCard(
                                  padding: const EdgeInsets.all(14),
                                  onTap: () => _pickWallet(wallets),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Akun',
                                          style: TextStyle(
                                              fontSize: 12, color: zc.muted)),
                                      const SizedBox(height: 4),
                                      Text(
                                        selectedWallet?.name ?? 'Pilih akun',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: zc.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ZetraxCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _date,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setState(() => _date = picked);
                              }
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Tanggal',
                                    style: TextStyle(
                                        fontSize: 13, color: zc.muted)),
                                Text(
                                  ZetraxFormat.shortDate(_date),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: zc.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          ZetraxInput(
                            label: 'Catatan (opsional)',
                            controller: _noteCtrl,
                            hintText: 'Tambahkan keterangan singkat',
                          ),
                          const SizedBox(height: 16),
                          ZetraxButton(
                            label: _existing != null
                                ? 'Simpan perubahan'
                                : 'Simpan transaksi',
                            onPressed: _amount > 0 ? _save : null,
                          ),
                          const SizedBox(height: 16),
                          // Custom numeric keypad with '000' matching Figma
                          _NumericKeypad(onKey: _appendKey),
                          const SizedBox(height: 16),
                        ],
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
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({required this.onKey});
  final ValueChanged<String> onKey;

  static const _keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['000', '0', '⌫'],
  ];

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Column(
      children: _keys.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: row.map((key) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Material(
                    color: zc.surface,
                    borderRadius: BorderRadius.circular(ZetraxRadius.button),
                    child: InkWell(
                      onTap: () => onKey(key),
                      borderRadius: BorderRadius.circular(ZetraxRadius.button),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        child: key == '⌫'
                            ? Icon(Icons.backspace_outlined,
                                size: 20, color: zc.text)
                            : Text(
                                key,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: zc.text,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

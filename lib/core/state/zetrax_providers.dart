import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase_service.dart';
import '../theme/zetrax_tokens.dart';
import 'models.dart';

/// Auth & onboarding lifecycle state.
@immutable
class AuthState {
  const AuthState({
    this.hasCompletedOnboarding = false,
    this.isLoggedIn = false,
    this.needsInitialSetup = false,
    this.isBiometricUnlocked = true,
    this.isSupabaseSession = false,
  });

  final bool hasCompletedOnboarding;
  final bool isLoggedIn;
  final bool needsInitialSetup;
  final bool isBiometricUnlocked;
  final bool isSupabaseSession;

  AuthState copyWith({
    bool? hasCompletedOnboarding,
    bool? isLoggedIn,
    bool? needsInitialSetup,
    bool? isBiometricUnlocked,
    bool? isSupabaseSession,
  }) {
    return AuthState(
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      needsInitialSetup: needsInitialSetup ?? this.needsInitialSetup,
      isBiometricUnlocked: isBiometricUnlocked ?? this.isBiometricUnlocked,
      isSupabaseSession: isSupabaseSession ?? this.isSupabaseSession,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  void completeOnboarding() {
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  void loginSuccess({bool requireSetup = false, bool isSupabase = false}) {
    state = state.copyWith(
      hasCompletedOnboarding: true,
      isLoggedIn: true,
      needsInitialSetup: requireSetup,
      isBiometricUnlocked: true,
      isSupabaseSession: isSupabase,
    );
  }

  void completeInitialSetup() {
    state = state.copyWith(needsInitialSetup: false);
  }

  void lockBiometric() {
    state = state.copyWith(isBiometricUnlocked: false);
  }

  void unlockBiometric() {
    state = state.copyWith(isBiometricUnlocked: true);
  }

  void logout() {
    SupabaseService.signOut();
    state = const AuthState(
      hasCompletedOnboarding: true,
      isLoggedIn: false,
      needsInitialSetup: false,
      isBiometricUnlocked: true,
      isSupabaseSession: false,
    );
    ref.invalidate(profileProvider);
    ref.invalidate(walletsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(budgetsProvider);
    ref.invalidate(savingGoalsProvider);
    ref.invalidate(installmentsProvider);
    ref.invalidate(notificationsProvider);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void replaceFromSupabase(AppSettings settings) {
    state = settings.copyWith(
      reduceTransparency: state.reduceTransparency,
      textScale: state.textScale,
      biometricEnabled: state.biometricEnabled,
      pinEnabled: state.pinEnabled,
      hideInAppSwitcher: state.hideInAppSwitcher,
    );
  }

  void update(AppSettings Function(AppSettings current) transform) {
    state = transform(state);
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.updateSettings(state);
    }
  }

  void toggleHideBalance() {
    state = state.copyWith(hideBalance: !state.hideBalance);
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.updateSettings(state);
    }
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class ProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() => const UserProfile(
        displayName: 'Alya',
        username: '@alya.design',
        email: 'alya@email.com',
        bio: 'Menata uang, satu langkah setiap hari.',
        statusText: 'Fokus menabung dana darurat',
        avatarPresetIndex: 0,
        bannerPresetIndex: 0,
        chatPrivacy: ChatPrivacyOption.everyone,
        showOnlineStatus: true,
        showReadReceipts: true,
        cardStyle: BalanceCardStyle.gradientGlass,
      );

  void update(UserProfile Function(UserProfile current) transform) {
    state = transform(state);
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertProfile(
        state,
        settings: ref.read(settingsProvider),
      );
    }
  }

  void replaceFromSupabase(UserProfile profile) {
    state = profile;
  }
}

final profileProvider =
    NotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);

class WalletsNotifier extends Notifier<List<Wallet>> {
  @override
  List<Wallet> build() => [
        Wallet(
          id: 'w_bca',
          name: 'BCA',
          type: WalletType.bank,
          subtitle: 'Rekening bank · •••• 4821',
          balance: 9850000,
          colorValue: 0xFF16A34A,
          iconCodePoint: Icons.account_balance_rounded.codePoint,
          isPrimary: true,
        ),
        Wallet(
          id: 'w_gopay',
          name: 'GoPay',
          type: WalletType.ewallet,
          subtitle: 'E-wallet · 0812-••••-9012',
          balance: 1840500,
          colorValue: 0xFF0D9488,
          iconCodePoint: Icons.account_balance_wallet_rounded.codePoint,
        ),
        Wallet(
          id: 'w_tunai',
          name: 'Tunai',
          type: WalletType.cash,
          subtitle: 'Dompet harian',
          balance: 1150000,
          colorValue: 0xFF15803D,
          iconCodePoint: Icons.payments_rounded.codePoint,
        ),
      ];

  void replaceFromSupabase(List<Wallet> wallets) {
    state = wallets;
  }

  void adjustBalance(String walletId, int delta) {
    int? updatedBalance;
    state = [
      for (final w in state)
        if (w.id == walletId)
          () {
            updatedBalance = w.balance + delta;
            return w.copyWith(
              balance: updatedBalance,
              initialBalance: w.initialBalance ?? w.balance,
            );
          }()
        else
          w,
    ];
    if (updatedBalance != null && ref.read(authProvider).isSupabaseSession) {
      SupabaseService.updateWalletBalance(walletId, updatedBalance!);
    }
  }

  void addWallet(Wallet wallet) {
    final next = wallet.isPrimary
        ? [for (final w in state) w.copyWith(isPrimary: false), wallet]
        : [...state, wallet];
    state = next;
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertWallet(wallet);
    }
  }

  void updateWallet(Wallet updated) {
    state = [
      for (final w in state)
        if (w.id == updated.id)
          updated
        else
          updated.isPrimary ? w.copyWith(isPrimary: false) : w,
    ];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertWallet(updated);
    }
  }

  void archiveWallet(String walletId) {
    Wallet? updatedWallet;
    state = [
      for (final w in state)
        if (w.id == walletId)
          () {
            updatedWallet = w.copyWith(archived: !w.archived);
            return updatedWallet!;
          }()
        else
          w,
    ];
    if (updatedWallet != null && ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertWallet(updatedWallet!);
    }
  }
}

final walletsProvider =
    NotifierProvider<WalletsNotifier, List<Wallet>>(WalletsNotifier.new);

class CategoriesNotifier extends Notifier<List<CategoryItem>> {
  @override
  List<CategoryItem> build() => [
        CategoryItem(
          id: 'c_makanan',
          name: 'Makanan',
          type: TransactionType.expense,
          colorValue: 0xFF16A34A,
          iconCodePoint: Icons.restaurant_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_belanja',
          name: 'Belanja',
          type: TransactionType.expense,
          colorValue: 0xFF22C55E,
          iconCodePoint: Icons.shopping_bag_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_tagihan',
          name: 'Tagihan',
          type: TransactionType.expense,
          colorValue: 0xFFF59E0B,
          iconCodePoint: Icons.receipt_long_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_transport',
          name: 'Transportasi',
          type: TransactionType.expense,
          colorValue: 0xFF0D9488,
          iconCodePoint: Icons.directions_car_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_hiburan',
          name: 'Hiburan',
          type: TransactionType.expense,
          colorValue: 0xFF8B5CF6,
          iconCodePoint: Icons.movie_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_kesehatan',
          name: 'Kesehatan',
          type: TransactionType.expense,
          colorValue: 0xFFEF4444,
          iconCodePoint: Icons.favorite_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_pendidikan',
          name: 'Pendidikan',
          type: TransactionType.expense,
          colorValue: 0xFF3B82F6,
          iconCodePoint: Icons.school_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_gaji',
          name: 'Pemasukan',
          type: TransactionType.income,
          colorValue: 0xFF16A34A,
          iconCodePoint: Icons.work_rounded.codePoint,
        ),
        CategoryItem(
          id: 'c_bonus',
          name: 'Bonus',
          type: TransactionType.income,
          colorValue: 0xFF4ADE80,
          iconCodePoint: Icons.card_giftcard_rounded.codePoint,
        ),
      ];

  void replaceFromSupabase(List<CategoryItem> items) {
    if (items.isNotEmpty) {
      state = items;
    }
  }

  void addCustom(CategoryItem item) {
    state = [...state, item];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.insertCategory(item);
    }
  }
}

final categoriesProvider =
    NotifierProvider<CategoriesNotifier, List<CategoryItem>>(
  CategoriesNotifier.new,
);

/// Reference "today" matching Figma screenshots (17 November 2026) so dates
/// read naturally and consistently across Dashboard, Transactions & Installments.
final zetraxReferenceNow = DateTime(2026, 11, 17, 9, 41);

class TransactionsNotifier extends Notifier<List<TransactionItem>> {
  @override
  List<TransactionItem> build() => [
        TransactionItem(
          id: 'tx_1',
          title: 'Kopi Kenangan',
          amount: 28000,
          type: TransactionType.expense,
          categoryId: 'c_makanan',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 17, 8, 42),
          note: 'Kopi susu gula aren sebelum mulai kerja.',
          tags: const ['harian', 'kopi'],
        ),
        TransactionItem(
          id: 'tx_2',
          title: 'GrabCar',
          amount: 42000,
          type: TransactionType.expense,
          categoryId: 'c_transport',
          walletId: 'w_gopay',
          date: DateTime(2026, 11, 17, 7, 55),
          note: 'Berangkat ke studio.',
          tags: const ['transport'],
        ),
        TransactionItem(
          id: 'tx_3',
          title: 'Belanja mingguan',
          amount: 325000,
          type: TransactionType.expense,
          categoryId: 'c_belanja',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 16, 18, 10),
          note: 'Sayur segar, roti gandum, buah, dan kebutuhan dapur.',
          tags: const ['dapur', 'mingguan'],
          receiptLabel: 'TOKO HARIAN · 16 Nov',
        ),
        TransactionItem(
          id: 'tx_4',
          title: 'Proyek desain',
          amount: 1250000,
          type: TransactionType.income,
          categoryId: 'c_gaji',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 16, 16, 30),
          note: 'Termin kedua desain antarmuka klien.',
          tags: const ['freelance'],
        ),
        TransactionItem(
          id: 'tx_5',
          title: 'Tagihan internet',
          amount: 350000,
          type: TransactionType.expense,
          categoryId: 'c_tagihan',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 15, 9, 0),
          note: 'Paket fiber rumah bulanan.',
          recurringPeriod: 'Bulanan',
        ),
        TransactionItem(
          id: 'tx_6',
          title: 'Gaji bulanan',
          amount: 14250000,
          type: TransactionType.income,
          categoryId: 'c_gaji',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 1, 9, 0),
          note: 'Gaji utama bulan November.',
          recurringPeriod: 'Bulanan',
        ),
        TransactionItem(
          id: 'tx_7',
          title: 'Makan siang tim',
          amount: 2222000,
          type: TransactionType.expense,
          categoryId: 'c_makanan',
          walletId: 'w_gopay',
          date: DateTime(2026, 11, 10, 12, 30),
          note: 'Makan siang dan kebutuhan konsumsi bulan ini.',
        ),
        TransactionItem(
          id: 'tx_8',
          title: 'Kebutuhan rumah & kerja',
          amount: 1425000,
          type: TransactionType.expense,
          categoryId: 'c_belanja',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 8, 15, 15),
        ),
        TransactionItem(
          id: 'tx_9',
          title: 'Listrik & air',
          amount: 1150000,
          type: TransactionType.expense,
          categoryId: 'c_tagihan',
          walletId: 'w_bca',
          date: DateTime(2026, 11, 5, 10, 20),
        ),
        TransactionItem(
          id: 'tx_10',
          title: 'Commute & tol',
          amount: 708000,
          type: TransactionType.expense,
          categoryId: 'c_transport',
          walletId: 'w_tunai',
          date: DateTime(2026, 11, 3, 18, 0),
        ),
      ];

  void replaceFromSupabase(List<TransactionItem> items) {
    state = [...items]..sort((a, b) => b.date.compareTo(a.date));
  }

  void addTransaction(TransactionItem item) {
    final isSupa = ref.read(authProvider).isSupabaseSession;
    final hasRecurring =
        item.recurringPeriod != null && item.recurringPeriod!.isNotEmpty;
    final effectiveRecurringId =
        isSupa && hasRecurring && item.recurringId == null
            ? SupabaseService.newUuid()
            : item.recurringId;
    final storedItem = effectiveRecurringId != item.recurringId
        ? item.copyWith(recurringId: effectiveRecurringId)
        : item;

    state = [storedItem, ...state]..sort((a, b) => b.date.compareTo(a.date));
    final wallets = ref.read(walletsProvider.notifier);
    if (storedItem.type == TransactionType.income) {
      wallets.adjustBalance(storedItem.walletId, storedItem.amount);
    } else if (storedItem.type == TransactionType.expense) {
      wallets.adjustBalance(storedItem.walletId, -storedItem.amount);
    } else if (storedItem.type == TransactionType.transfer &&
        storedItem.toWalletId != null) {
      wallets.adjustBalance(
        storedItem.walletId,
        -(storedItem.amount + storedItem.adminFee),
      );
      wallets.adjustBalance(storedItem.toWalletId!, storedItem.amount);
    }
    if (isSupa) {
      if (hasRecurring && effectiveRecurringId != null) {
        SupabaseService.upsertRecurringTransaction(
          id: effectiveRecurringId,
          tx: storedItem,
          frequency: storedItem.recurringPeriod!,
        );
      }
      SupabaseService.upsertTransaction(storedItem);
    }
  }

  void updateTransaction(TransactionItem oldItem, TransactionItem updated) {
    // Revert old balance effect then apply new one for strict consistency.
    final wallets = ref.read(walletsProvider.notifier);
    _applyEffect(wallets, oldItem, invert: true);
    _applyEffect(wallets, updated, invert: false);

    state = [
      for (final tx in state)
        if (tx.id == updated.id) updated else tx,
    ]..sort((a, b) => b.date.compareTo(a.date));
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertTransaction(updated);
    }
  }

  void deleteTransaction(TransactionItem item) {
    _applyEffect(ref.read(walletsProvider.notifier), item, invert: true);
    state = state.where((tx) => tx.id != item.id).toList();
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.deleteTransaction(item.id);
    }
  }

  void restoreTransaction(TransactionItem item) {
    addTransaction(item);
  }

  void _applyEffect(
    WalletsNotifier wallets,
    TransactionItem item, {
    required bool invert,
  }) {
    final sign = invert ? -1 : 1;
    if (item.type == TransactionType.income) {
      wallets.adjustBalance(item.walletId, item.amount * sign);
    } else if (item.type == TransactionType.expense) {
      wallets.adjustBalance(item.walletId, -item.amount * sign);
    } else if (item.type == TransactionType.transfer && item.toWalletId != null) {
      wallets.adjustBalance(
          item.walletId, -(item.amount + item.adminFee) * sign);
      wallets.adjustBalance(item.toWalletId!, item.amount * sign);
    }
  }
}

final transactionsProvider =
    NotifierProvider<TransactionsNotifier, List<TransactionItem>>(
  TransactionsNotifier.new,
);

class BudgetsNotifier extends Notifier<List<BudgetItem>> {
  @override
  List<BudgetItem> build() => const [
        BudgetItem(id: 'b_1', categoryId: 'c_makanan', limitAmount: 2500000),
        BudgetItem(id: 'b_2', categoryId: 'c_belanja', limitAmount: 2000000),
        BudgetItem(id: 'b_3', categoryId: 'c_tagihan', limitAmount: 1800000),
        BudgetItem(id: 'b_4', categoryId: 'c_transport', limitAmount: 1000000),
      ];

  void replaceFromSupabase(List<BudgetItem> items) {
    state = items;
  }

  void setLimit(String categoryId, int limitAmount) {
    final exists = state.any((b) => b.categoryId == categoryId);
    late final BudgetItem target;
    if (exists) {
      state = [
        for (final b in state)
          if (b.categoryId == categoryId)
            () {
              target = BudgetItem(
                id: b.id,
                categoryId: categoryId,
                limitAmount: limitAmount,
              );
              return target;
            }()
          else
            b,
      ];
    } else {
      target = BudgetItem(
        id: 'b_${DateTime.now().millisecondsSinceEpoch}',
        categoryId: categoryId,
        limitAmount: limitAmount,
      );
      state = [...state, target];
    }
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertBudget(target);
    }
  }
}

final budgetsProvider =
    NotifierProvider<BudgetsNotifier, List<BudgetItem>>(BudgetsNotifier.new);

class SavingGoalsNotifier extends Notifier<List<SavingGoal>> {
  @override
  List<SavingGoal> build() => [
        SavingGoal(
          id: 'g_darurat',
          name: 'Dana darurat',
          targetAmount: 15000000,
          savedAmount: 7500000,
          sourceWalletId: 'w_bca',
          deadline: DateTime(2027, 6, 1),
          deposits: [
            GoalDeposit(
              id: 'gd_1',
              amount: 1500000,
              date: DateTime(2026, 11, 2),
              walletId: 'w_bca',
            ),
            GoalDeposit(
              id: 'gd_2',
              amount: 1000000,
              date: DateTime(2026, 10, 5),
              walletId: 'w_bca',
            ),
          ],
        ),
        SavingGoal(
          id: 'g_bali',
          name: 'Liburan ke Bali',
          targetAmount: 6000000,
          savedAmount: 2100000,
          sourceWalletId: 'w_gopay',
          deadline: DateTime(2027, 3, 15),
          deposits: [
            GoalDeposit(
              id: 'gd_3',
              amount: 600000,
              date: DateTime(2026, 11, 10),
              walletId: 'w_gopay',
            ),
          ],
        ),
        SavingGoal(
          id: 'g_kursus',
          name: 'Kursus desain',
          targetAmount: 1250000,
          savedAmount: 500000,
          sourceWalletId: 'w_bca',
          deadline: DateTime(2026, 12, 20),
          deposits: [
            GoalDeposit(
              id: 'gd_4',
              amount: 500000,
              date: DateTime(2026, 11, 12),
              walletId: 'w_bca',
            ),
          ],
        ),
      ];

  void replaceFromSupabase(List<SavingGoal> items) {
    state = items;
  }

  void addGoal(SavingGoal goal) {
    state = [goal, ...state];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertGoal(goal);
    }
  }

  /// Returns true if this deposit caused the goal to reach 100%.
  bool depositOrWithdraw({
    required String goalId,
    required int amount,
    required String walletId,
    bool withdraw = false,
  }) {
    bool reachedTarget = false;
    GoalDeposit? createdDeposit;
    int? nextSavedTotal;
    bool nextCompleted = false;
    state = [
      for (final g in state)
        if (g.id == goalId)
          () {
            final nextSaved = withdraw
                ? (g.savedAmount - amount).clamp(0, g.targetAmount * 10)
                : g.savedAmount + amount;
            if (!withdraw &&
                g.savedAmount < g.targetAmount &&
                nextSaved >= g.targetAmount) {
              reachedTarget = true;
            }
            nextCompleted = g.targetAmount > 0 && nextSaved >= g.targetAmount;
            createdDeposit = GoalDeposit(
              id: ref.read(authProvider).isSupabaseSession
                  ? SupabaseService.newUuid()
                  : 'gd_${DateTime.now().millisecondsSinceEpoch}',
              amount: amount,
              date: ref.read(authProvider).isSupabaseSession
                  ? DateTime.now()
                  : zetraxReferenceNow,
              walletId: walletId,
              isWithdrawal: withdraw,
            );
            nextSavedTotal = nextSaved;
            return g.copyWith(
              savedAmount: nextSaved,
              isCompleted: nextCompleted,
              completedAt: nextCompleted ? DateTime.now() : g.completedAt,
              deposits: [createdDeposit!, ...g.deposits],
            );
          }()
        else
          g,
    ];
    ref
        .read(walletsProvider.notifier)
        .adjustBalance(walletId, withdraw ? amount : -amount);
    if (createdDeposit != null &&
        nextSavedTotal != null &&
        ref.read(authProvider).isSupabaseSession) {
      SupabaseService.insertGoalDeposit(
        goalId: goalId,
        deposit: createdDeposit!,
        nextSavedAmount: nextSavedTotal!,
        isCompleted: nextCompleted,
      );
    }
    return reachedTarget;
  }
}

final savingGoalsProvider =
    NotifierProvider<SavingGoalsNotifier, List<SavingGoal>>(
  SavingGoalsNotifier.new,
);

class InstallmentsNotifier extends Notifier<List<InstallmentItem>> {
  @override
  List<InstallmentItem> build() => [
        InstallmentItem(
          id: 'i_laptop',
          name: 'Laptop kerja',
          totalLoan: 15000000,
          totalTerms: 12,
          paidTerms: 3,
          monthlyAmount: 1250000,
          dueDate: DateTime(2026, 11, 20),
          walletId: 'w_bca',
          status: InstallmentStatus.active,
          payments: [
            InstallmentPayment(
              id: 'ip_1',
              termNumber: 3,
              amount: 1250000,
              date: DateTime(2026, 10, 20),
              walletId: 'w_bca',
            ),
            InstallmentPayment(
              id: 'ip_2',
              termNumber: 2,
              amount: 1250000,
              date: DateTime(2026, 9, 20),
              walletId: 'w_bca',
            ),
          ],
        ),
        InstallmentItem(
          id: 'i_kamera',
          name: 'Kamera kerja',
          totalLoan: 4500000,
          totalTerms: 10,
          paidTerms: 5,
          monthlyAmount: 450000,
          dueDate: DateTime(2026, 11, 17),
          walletId: 'w_gopay',
          status: InstallmentStatus.dueToday,
        ),
        InstallmentItem(
          id: 'i_motor',
          name: 'Motor harian',
          totalLoan: 17500000,
          totalTerms: 20,
          paidTerms: 8,
          monthlyAmount: 875000,
          dueDate: DateTime(2026, 11, 15),
          walletId: 'w_bca',
          status: InstallmentStatus.overdue,
        ),
      ];

  void replaceFromSupabase(List<InstallmentItem> items) {
    state = items;
  }

  void addInstallment(InstallmentItem item) {
    state = [item, ...state];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.upsertInstallment(item);
    }
  }

  void updateReminders(String id, List<String> reminders) {
    state = [
      for (final item in state)
        if (item.id == id) item.copyWith(reminders: reminders) else item,
    ];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.updateInstallmentReminders(
        installmentId: id,
        reminders: reminders,
      );
    }
  }

  void markPaid(String id, String walletId) {
    InstallmentItem? paidTarget;
    InstallmentPayment? createdPayment;
    int? nextPaidCount;
    DateTime? nextDue;
    InstallmentStatus? nextStatus;
    final isSupa = ref.read(authProvider).isSupabaseSession;
    final nowDate = isSupa ? DateTime.now() : zetraxReferenceNow;
    final txId = isSupa
        ? SupabaseService.newUuid()
        : 'tx_inst_${DateTime.now().millisecondsSinceEpoch}';

    state = [
      for (final item in state)
        if (item.id == id && item.paidTerms < item.totalTerms)
          () {
            final nextPaid = item.paidTerms + 1;
            final isLunas = nextPaid >= item.totalTerms;
            final computedDue = DateTime(
              item.dueDate.year,
              item.dueDate.month + 1,
              item.dueDate.day,
            );
            final computedStatus =
                isLunas ? InstallmentStatus.paidOff : InstallmentStatus.active;
            final payment = InstallmentPayment(
              id: isSupa
                  ? SupabaseService.newUuid()
                  : 'ip_${DateTime.now().millisecondsSinceEpoch}',
              termNumber: nextPaid,
              amount: item.monthlyAmount,
              date: nowDate,
              walletId: walletId,
              transactionId: txId,
              note: 'Angsuran $nextPaid/${item.totalTerms}',
            );
            paidTarget = item;
            createdPayment = payment;
            nextPaidCount = nextPaid;
            nextDue = computedDue;
            nextStatus = computedStatus;
            return item.copyWith(
              paidTerms: nextPaid,
              dueDate: computedDue,
              walletId: walletId,
              status: computedStatus,
              payments: [payment, ...item.payments],
            );
          }()
        else
          item,
    ];

    if (paidTarget != null) {
      final cats = ref.read(categoriesProvider);
      final instCat = cats
              .where((c) =>
                  c.type == TransactionType.expense &&
                  (c.name.toLowerCase().contains('cicilan') ||
                      c.name.toLowerCase().contains('tagihan')))
              .firstOrNull ??
          cats.where((c) => c.type == TransactionType.expense).firstOrNull;
      ref.read(transactionsProvider.notifier).addTransaction(
            TransactionItem(
              id: txId,
              title: 'Cicilan ${paidTarget!.name}',
              amount: paidTarget!.monthlyAmount,
              type: TransactionType.expense,
              categoryId: instCat?.id ?? '',
              walletId: walletId,
              date: nowDate,
              note:
                  'Angsuran ${paidTarget!.paidTerms + 1}/${paidTarget!.totalTerms}',
              source: TransactionSource.installment,
            ),
          );
      if (isSupa &&
          createdPayment != null &&
          nextPaidCount != null &&
          nextDue != null &&
          nextStatus != null) {
        SupabaseService.insertInstallmentPayment(
          installmentId: id,
          payment: createdPayment!,
          nextPaidTerms: nextPaidCount!,
          nextDueDate: nextDue!,
          nextStatus: nextStatus!,
          transactionId: txId,
        );
      }
    }
  }
}

final installmentsProvider =
    NotifierProvider<InstallmentsNotifier, List<InstallmentItem>>(
  InstallmentsNotifier.new,
);

class NotificationsNotifier extends Notifier<List<AppNotification>> {
  @override
  List<AppNotification> build() => const [
        AppNotification(
          id: 'n_1',
          title: 'Raka Pratama',
          body: 'Belanja tadi sudah dicatat?',
          timeLabel: '09.41 · Pesan',
          groupLabel: 'HARI INI · 17 NOVEMBER',
          kind: NotificationKind.chat,
          unread: true,
          route: '/chat/thread_raka',
          avatarInitials: 'RP',
        ),
        AppNotification(
          id: 'n_2',
          title: 'Cicilan laptop segera jatuh tempo',
          body: 'Rp 1.250.000 · BCA · 3 hari lagi',
          timeLabel: '09.00 · Cicilan',
          groupLabel: 'HARI INI · 17 NOVEMBER',
          kind: NotificationKind.installment,
          unread: true,
          route: '/plan?tab=2',
        ),
        AppNotification(
          id: 'n_3',
          title: 'Kamera kerja jatuh tempo hari ini',
          body: 'Rp 450.000 · GoPay · Angsuran 6/10',
          timeLabel: '08.30 · Cicilan',
          groupLabel: 'HARI INI · 17 NOVEMBER',
          kind: NotificationKind.installment,
          unread: true,
          route: '/plan?tab=2',
        ),
        AppNotification(
          id: 'n_4',
          title: 'Maya Rahma',
          body: 'Sudah aku terima, ya.',
          timeLabel: '16.20 · Pesan',
          groupLabel: 'KEMARIN · 16 NOVEMBER',
          kind: NotificationKind.chat,
          unread: false,
          route: '/chat/thread_maya',
          avatarInitials: 'MR',
        ),
        AppNotification(
          id: 'n_5',
          title: 'Pengingat tujuan tabungan',
          body: 'Setor rutin ke Dana darurat minggu ini.',
          timeLabel: '09.00 · Tujuan',
          groupLabel: 'KEMARIN · 16 NOVEMBER',
          kind: NotificationKind.goal,
          unread: false,
          route: '/plan?tab=1',
        ),
      ];

  void replaceFromSupabase(List<AppNotification> items) {
    state = items;
  }

  void markRead(String id) {
    state = [
      for (final n in state)
        if (n.id == id) n.copyWith(unread: false, readAt: DateTime.now()) else n,
    ];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.markNotificationRead(id);
    }
  }

  void markAllRead() {
    final now = DateTime.now();
    state = [for (final n in state) n.copyWith(unread: false, readAt: now)];
    if (ref.read(authProvider).isSupabaseSession) {
      SupabaseService.markAllNotificationsRead();
    }
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<AppNotification>>(
  NotificationsNotifier.new,
);

class ChatThreadsNotifier extends Notifier<List<ChatThread>> {
  @override
  List<ChatThread> build() => const [
        ChatThread(
          id: 'thread_raka',
          name: 'Raka Pratama',
          username: '@raka.pratama',
          initials: 'RP',
          avatarColor: 0xFF16A34A,
          online: true,
          lastSeenLabel: 'Online',
          unreadCount: 1,
          muted: false,
          blocked: false,
          messages: [
            ChatMessage(
              id: 'm1',
              senderMe: false,
              text: 'Belanja tadi sudah dicatat?',
              timeLabel: '09.36',
            ),
            ChatMessage(
              id: 'm2',
              senderMe: true,
              text: 'Sudah kucatat, ya.',
              timeLabel: '09.37',
              status: MessageDeliveryStatus.read,
            ),
            ChatMessage(
              id: 'm3',
              senderMe: false,
              text: 'Ini catatan belanja mingguan dari struk tadi.',
              timeLabel: '09.38',
              sharedSummaryTitle: 'Belanja mingguan · Toko Harian',
              sharedSummaryAmount: 'Rp 325.000',
            ),
            ChatMessage(
              id: 'm4',
              senderMe: true,
              text: 'Terima kasih sudah belanja.',
              timeLabel: '09.39',
              status: MessageDeliveryStatus.delivered,
            ),
            ChatMessage(
              id: 'm5',
              senderMe: true,
              text: 'Nanti kita cek anggarannya.',
              timeLabel: '09.40',
              status: MessageDeliveryStatus.sent,
            ),
          ],
        ),
        ChatThread(
          id: 'thread_maya',
          name: 'Maya Rahma',
          username: '@maya.rahma',
          initials: 'MR',
          avatarColor: 0xFF0D9488,
          online: false,
          lastSeenLabel: 'Terakhir dilihat 16.20',
          unreadCount: 0,
          muted: false,
          blocked: false,
          messages: [
            ChatMessage(
              id: 'm10',
              senderMe: true,
              text: 'Sudah kutransfer patungan makan malam ya.',
              timeLabel: '16.18',
              status: MessageDeliveryStatus.read,
            ),
            ChatMessage(
              id: 'm11',
              senderMe: false,
              text: 'Sudah aku terima, ya.',
              timeLabel: '16.20',
            ),
          ],
        ),
      ];

  void sendMessage(
    String threadId,
    String text, {
    String? replyTo,
    String? sharedTitle,
    String? sharedAmount,
  }) {
    final msg = ChatMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      senderMe: true,
      text: text,
      timeLabel: '09.42',
      status: MessageDeliveryStatus.sent,
      replyToText: replyTo,
      sharedSummaryTitle: sharedTitle,
      sharedSummaryAmount: sharedAmount,
    );
    state = [
      for (final t in state)
        if (t.id == threadId)
          t.copyWith(unreadCount: 0, messages: [...t.messages, msg])
        else
          t,
    ];
  }

  void markThreadRead(String threadId) {
    state = [
      for (final t in state)
        if (t.id == threadId) t.copyWith(unreadCount: 0) else t,
    ];
  }

  void toggleMute(String threadId) {
    state = [
      for (final t in state)
        if (t.id == threadId) t.copyWith(muted: !t.muted) else t,
    ];
  }

  void toggleBlock(String threadId) {
    state = [
      for (final t in state)
        if (t.id == threadId) t.copyWith(blocked: !t.blocked) else t,
    ];
  }

  void startNewConversation(String name, String username) {
    final existing = state.any((t) => t.username == username);
    if (existing) return;
    final initials = name
        .trim()
        .split(' ')
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join();
    state = [
      ChatThread(
        id: 'thread_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        username: username,
        initials: initials.isEmpty ? 'ZX' : initials,
        avatarColor: 0xFF15803D,
        online: true,
        lastSeenLabel: 'Online',
        unreadCount: 0,
        muted: false,
        blocked: false,
        messages: const [],
      ),
      ...state,
    ];
  }
}

final chatThreadsProvider =
    NotifierProvider<ChatThreadsNotifier, List<ChatThread>>(
  ChatThreadsNotifier.new,
);

/// Computed financial summary providers.
final totalBalanceProvider = Provider<int>((ref) {
  final wallets = ref.watch(walletsProvider);
  return wallets
      .where((w) => !w.archived)
      .fold<int>(0, (sum, w) => sum + w.balance);
});

final monthlyIncomeProvider = Provider<int>((ref) {
  final txs = ref.watch(transactionsProvider);
  final isSupa = ref.watch(authProvider).isSupabaseSession;
  final refDate = isSupa ? DateTime.now() : zetraxReferenceNow;
  return txs
      .where((t) =>
          t.type == TransactionType.income &&
          t.date.year == refDate.year &&
          t.date.month == refDate.month)
      .fold<int>(0, (sum, t) => sum + t.amount);
});

final monthlyExpenseProvider = Provider<int>((ref) {
  final txs = ref.watch(transactionsProvider);
  final isSupa = ref.watch(authProvider).isSupabaseSession;
  final refDate = isSupa ? DateTime.now() : zetraxReferenceNow;
  return txs
      .where((t) =>
          t.type == TransactionType.expense &&
          t.date.year == refDate.year &&
          t.date.month == refDate.month)
      .fold<int>(0, (sum, t) => sum + t.amount);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).where((n) => n.unread).length;
});

/// Controller sinkronisasi data user antara Supabase dan state Riverpod.
class SupabaseSyncController {
  SupabaseSyncController(this.ref);
  final Ref ref;

  Future<bool> syncFromCloud() async {
    final snapshot = await SupabaseService.fetchUserData();
    if (snapshot == null) return false;
    if (snapshot.profile != null) {
      ref.read(profileProvider.notifier).replaceFromSupabase(snapshot.profile!);
    }
    if (snapshot.settings != null) {
      ref
          .read(settingsProvider.notifier)
          .replaceFromSupabase(snapshot.settings!);
    }
    ref.read(walletsProvider.notifier).replaceFromSupabase(snapshot.wallets);
    ref
        .read(categoriesProvider.notifier)
        .replaceFromSupabase(snapshot.categories);
    ref
        .read(transactionsProvider.notifier)
        .replaceFromSupabase(snapshot.transactions);
    ref.read(budgetsProvider.notifier).replaceFromSupabase(snapshot.budgets);
    ref.read(savingGoalsProvider.notifier).replaceFromSupabase(snapshot.goals);
    ref
        .read(installmentsProvider.notifier)
        .replaceFromSupabase(snapshot.installments);
    ref
        .read(notificationsProvider.notifier)
        .replaceFromSupabase(snapshot.notifications);
    return true;
  }
}

final supabaseSyncProvider = Provider<SupabaseSyncController>(
  (ref) => SupabaseSyncController(ref),
);

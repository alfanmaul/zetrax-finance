import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../state/models.dart';
import '../theme/zetrax_tokens.dart';

/// Snapshot data pengguna hasil sinkronisasi dari Supabase.
class SupabaseUserSnapshot {
  const SupabaseUserSnapshot({
    this.profile,
    this.wallets = const [],
    this.categories = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.goals = const [],
    this.installments = const [],
    this.notifications = const [],
  });

  final UserProfile? profile;
  final List<Wallet> wallets;
  final List<CategoryItem> categories;
  final List<TransactionItem> transactions;
  final List<BudgetItem> budgets;
  final List<SavingGoal> goals;
  final List<InstallmentItem> installments;
  final List<AppNotification> notifications;
}

/// Hasil pengecekan konektivitas langsung ke Supabase.
class SupabaseConnectionCheckResult {
  const SupabaseConnectionCheckResult({
    required this.ok,
    required this.message,
    this.authenticatedEmail,
  });

  final bool ok;
  final String message;
  final String? authenticatedEmail;
}

/// Layanan pusat untuk inisialisasi, autentikasi, dan sinkronisasi data Supabase.
abstract final class SupabaseService {
  static bool _initialized = false;
  static String? _initError;
  static final Random _rng = Random.secure();

  static bool get isInitialized => _initialized;
  static String? get initError => _initError;

  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;

  static User? get currentUser => clientOrNull?.auth.currentUser;

  static Session? get currentSession => clientOrNull?.auth.currentSession;

  /// Menginisialisasi Supabase SDK secara aman saat startup aplikasi.
  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      _initialized = true;
      _initError = null;
    } catch (e) {
      _initialized = false;
      _initError = e.toString();
    }
  }

  /// Menghasilkan UUID v4 valid agar kompatibel dengan kolom `uuid` PostgreSQL.
  static String newUuid() {
    final bytes = List<int>.generate(16, (_) => _rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-'
        '${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-'
        '${h.substring(20, 32)}';
  }

  static final RegExp _uuidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Memastikan ID non-UUID (misal ID lokal `w_...`/`tx_...`) dipetakan
  /// deterministik ke format UUID valid agar foreign key Postgres tetap konsisten.
  static String ensureUuid(String id) {
    if (_uuidRe.hasMatch(id)) return id;
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final code in id.codeUnits) {
      h1 = ((h1 ^ code) * 0x01000193) & 0xffffffff;
      h2 = ((h2 + code) * 0x85ebca6b) & 0xffffffff;
    }
    final hex = [
      h1.toRadixString(16).padLeft(8, '0'),
      h2.toRadixString(16).padLeft(8, '0'),
      (h1 ^ h2).toRadixString(16).padLeft(8, '0'),
      ((h1 + h2) & 0xffffffff).toRadixString(16).padLeft(8, '0'),
    ].join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '4${hex.substring(13, 16)}-'
        'a${hex.substring(17, 20)}-'
        '${hex.substring(20, 32)}';
  }

  /// Menguji koneksi ke Supabase REST API menggunakan client aktif.
  static Future<SupabaseConnectionCheckResult> testConnection() async {
    final client = clientOrNull;
    if (client == null) {
      return SupabaseConnectionCheckResult(
        ok: false,
        message: _initError ?? 'Supabase SDK belum diinisialisasi.',
      );
    }
    try {
      await client.from('categories').select('id').limit(1);
      final user = client.auth.currentUser;
      return SupabaseConnectionCheckResult(
        ok: true,
        authenticatedEmail: user?.email,
        message: user != null
            ? 'Terhubung & login sebagai ${user.email ?? user.id}.'
            : 'Terhubung ke ${SupabaseConfig.projectHost} (belum login akun).',
      );
    } catch (e) {
      return SupabaseConnectionCheckResult(
        ok: false,
        authenticatedEmail: client.auth.currentUser?.email,
        message: friendlyError(e),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // AUTH
  // ---------------------------------------------------------------------------

  static Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    return client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final client = _requireClient();
    return client.auth.signUp(
      email: email,
      password: password,
      data: {
        'display_name': displayName,
        'full_name': displayName,
      },
    );
  }

  static Future<AuthResponse> verifyOtp({
    required String email,
    required String token,
    required OtpType type,
  }) async {
    final client = _requireClient();
    return client.auth.verifyOTP(
      email: email,
      token: token,
      type: type,
    );
  }

  static Future<void> resendSignupOtp(String email) async {
    final client = _requireClient();
    await client.auth.resend(type: OtpType.signup, email: email);
  }

  static Future<void> resetPasswordForEmail(String email) async {
    final client = _requireClient();
    await client.auth.resetPasswordForEmail(email);
  }

  static Future<UserResponse> updatePassword(String newPassword) async {
    final client = _requireClient();
    return client.auth.updateUser(UserAttributes(password: newPassword));
  }

  static Future<void> signOut() async {
    final client = clientOrNull;
    if (client == null) return;
    await client.auth.signOut();
  }

  // ---------------------------------------------------------------------------
  // DATA SYNC (READ)
  // ---------------------------------------------------------------------------

  static Future<SupabaseUserSnapshot?> fetchUserData() async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return null;

    final uid = user.id;

    // Jalankan query per tabel dengan fallback aman jika salah satu tabel kosong/RLS.
    final profileRow = await _safeSingle(
      () => client.from('profiles').select().eq('id', uid).maybeSingle(),
    );
    final walletRows = await _safeList(
      () => client
          .from('wallets')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: true),
    );
    final categoryRows = await _safeList(
      () => client
          .from('categories')
          .select()
          .or('user_id.is.null,user_id.eq.$uid'),
    );
    final txRows = await _safeList(
      () => client
          .from('transactions')
          .select()
          .eq('user_id', uid)
          .order('occurred_at', ascending: false),
    );
    final budgetRows = await _safeList(
      () => client.from('budgets').select().eq('user_id', uid),
    );
    final goalRows = await _safeList(
      () => client
          .from('saving_goals')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false),
    );
    final depositRows = await _safeList(
      () => client
          .from('goal_deposits')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false),
    );
    final installmentRows = await _safeList(
      () => client
          .from('installments')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false),
    );
    final notifRows = await _safeList(
      () => client
          .from('notifications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false),
    );

    final profile = _parseProfile(profileRow, user);
    final wallets = walletRows.map(_parseWallet).toList();
    final categories = categoryRows.map(_parseCategory).toList();
    final transactions = txRows.map(_parseTransaction).toList();
    final budgets = budgetRows.map(_parseBudget).toList();

    final depositsByGoal = <String, List<GoalDeposit>>{};
    for (final row in depositRows) {
      final gid = _str(row['goal_id']);
      if (gid.isEmpty) continue;
      depositsByGoal.putIfAbsent(gid, () => []).add(_parseGoalDeposit(row));
    }

    final goals = goalRows
        .map((row) => _parseGoal(row, depositsByGoal[_str(row['id'])] ?? const []))
        .toList();

    final installments = installmentRows.map(_parseInstallment).toList();
    final notifications = notifRows.map(_parseNotification).toList();

    return SupabaseUserSnapshot(
      profile: profile,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      goals: goals,
      installments: installments,
      notifications: notifications,
    );
  }

  // ---------------------------------------------------------------------------
  // DATA SYNC (WRITE - BEST EFFORT)
  // ---------------------------------------------------------------------------

  static Future<void> upsertProfile(UserProfile profile) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('profiles').upsert({
        'id': user.id,
        'display_name': profile.displayName,
        'username': profile.username,
        'bio': profile.bio,
        'status_text': profile.statusText,
      });
    } catch (_) {}
  }

  static Future<void> upsertWallet(Wallet w) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('wallets').upsert({
        'id': ensureUuid(w.id),
        'user_id': user.id,
        'name': w.name,
        'type': w.type.name,
        'icon': w.iconCodePoint.toString(),
        'color': w.colorValue.toRadixString(16),
        'initial_balance': w.balance,
        'current_balance': w.balance,
        'currency': w.currency,
        'is_primary': w.isPrimary,
        'is_archived': w.archived,
      });
    } catch (_) {}
  }

  static Future<void> updateWalletBalance(String walletId, int newBalance) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('wallets')
          .update({'current_balance': newBalance})
          .eq('id', ensureUuid(walletId))
          .eq('user_id', user.id);
    } catch (_) {}
  }

  static Future<void> insertCategory(CategoryItem item) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('categories').upsert({
        'id': ensureUuid(item.id),
        'user_id': user.id,
        'name': item.name,
        'icon': item.iconCodePoint.toString(),
        'color': item.colorValue.toRadixString(16),
        'type': item.type.name,
      });
    } catch (_) {}
  }

  static Future<void> upsertTransaction(TransactionItem tx) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final combinedNote = tx.note.isEmpty
        ? tx.title
        : (tx.title == tx.note ? tx.title : '${tx.title} — ${tx.note}');
    try {
      await client.from('transactions').upsert({
        'id': ensureUuid(tx.id),
        'user_id': user.id,
        'wallet_id': ensureUuid(tx.walletId),
        'to_wallet_id':
            tx.toWalletId != null ? ensureUuid(tx.toWalletId!) : null,
        'category_id':
            tx.categoryId.isNotEmpty ? ensureUuid(tx.categoryId) : null,
        'type': tx.type.name,
        'amount': tx.amount,
        'admin_fee': tx.adminFee,
        'note': combinedNote,
        'tags': tx.tags,
        'attachment_url': tx.receiptLabel,
        'source': tx.source.name,
        'occurred_at': tx.date.toIso8601String(),
      });
    } catch (_) {}
  }

  static Future<void> deleteTransaction(String txId) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('transactions')
          .delete()
          .eq('id', ensureUuid(txId))
          .eq('user_id', user.id);
    } catch (_) {}
  }

  static Future<void> upsertBudget(BudgetItem budget) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('budgets').upsert({
        'id': ensureUuid(budget.id),
        'user_id': user.id,
        'category_id': ensureUuid(budget.categoryId),
        'amount_limit': budget.limitAmount,
        'period': 'monthly',
      });
    } catch (_) {}
  }

  static Future<void> upsertGoal(SavingGoal goal) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('saving_goals').upsert({
        'id': ensureUuid(goal.id),
        'user_id': user.id,
        'name': goal.name,
        'target_amount': goal.targetAmount,
        'current_amount': goal.savedAmount,
        'source_wallet_id': ensureUuid(goal.sourceWalletId),
        'deadline': goal.deadline?.toIso8601String(),
        'reminder_frequency': goal.reminderLabel,
      });
    } catch (_) {}
  }

  static Future<void> insertGoalDeposit({
    required String goalId,
    required GoalDeposit deposit,
    required int nextSavedAmount,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      final gid = ensureUuid(goalId);
      await client.from('goal_deposits').insert({
        'id': ensureUuid(deposit.id),
        'goal_id': gid,
        'user_id': user.id,
        'amount': deposit.amount,
        'wallet_id': ensureUuid(deposit.walletId),
        'type': deposit.isWithdrawal ? 'withdraw' : 'deposit',
      });
      await client
          .from('saving_goals')
          .update({'current_amount': nextSavedAmount})
          .eq('id', gid)
          .eq('user_id', user.id);
    } catch (_) {}
  }

  static Future<void> upsertInstallment(InstallmentItem item) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('installments').upsert({
        'id': ensureUuid(item.id),
        'user_id': user.id,
        'name': item.name,
        'total_amount': item.totalLoan,
        'tenor': item.totalTerms,
        'paid_tenor': item.paidTerms,
        'monthly_amount': item.monthlyAmount,
        'interest_rate': item.interestRate,
        'status': _installmentStatusToDb(item.status),
        'wallet_id': ensureUuid(item.walletId),
        'next_due_date': item.dueDate.toIso8601String(),
        'due_day': item.dueDate.day,
      });
    } catch (_) {}
  }

  static Future<void> insertInstallmentPayment({
    required String installmentId,
    required InstallmentPayment payment,
    required int nextPaidTerms,
    required DateTime nextDueDate,
    required InstallmentStatus nextStatus,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      final iid = ensureUuid(installmentId);
      await client.from('installment_payments').insert({
        'id': ensureUuid(payment.id),
        'installment_id': iid,
        'amount': payment.amount,
        'wallet_id': ensureUuid(payment.walletId),
        'paid_at': payment.date.toIso8601String(),
      });
      await client
          .from('installments')
          .update({
            'paid_tenor': nextPaidTerms,
            'next_due_date': nextDueDate.toIso8601String(),
            'status': _installmentStatusToDb(nextStatus),
          })
          .eq('id', iid)
          .eq('user_id', user.id);
    } catch (_) {}
  }

  static Future<void> markNotificationRead(String id) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', ensureUuid(id))
          .eq('user_id', user.id);
    } catch (_) {}
  }

  static Future<void> markAllNotificationsRead() async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // PARSING & HELPERS
  // ---------------------------------------------------------------------------

  static SupabaseClient _requireClient() {
    final c = clientOrNull;
    if (c == null) {
      throw StateError('Supabase belum terinisialisasi.');
    }
    return c;
  }

  static String friendlyError(Object error) {
    if (error is AuthException) {
      final msg = error.message;
      if (msg.toLowerCase().contains('invalid login credentials')) {
        return 'Email atau kata sandi salah (atau akun belum terdaftar di Supabase).';
      }
      if (msg.toLowerCase().contains('email not confirmed')) {
        return 'Email belum dikonfirmasi. Cek inbox atau masukkan kode OTP.';
      }
      if (msg.toLowerCase().contains('user already registered')) {
        return 'Email ini sudah terdaftar di Supabase.';
      }
      return msg;
    }
    if (error is PostgrestException) {
      return error.message;
    }
    return error.toString();
  }

  static Future<Map<String, dynamic>?> _safeSingle(
    Future<Map<String, dynamic>?> Function() fn,
  ) async {
    try {
      return await fn();
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> _safeList(
    Future<List<Map<String, dynamic>>> Function() fn,
  ) async {
    try {
      return await fn();
    } catch (_) {
      return const [];
    }
  }

  static UserProfile _parseProfile(Map<String, dynamic>? row, User user) {
    final meta = user.userMetadata ?? const {};
    final email = user.email ?? 'pengguna@zetrax.app';
    final fallbackName = _str(
      meta['display_name'] ?? meta['full_name'] ?? email.split('@').first,
    );
    final displayName = _str(row?['display_name']).isNotEmpty
        ? _str(row?['display_name'])
        : (fallbackName.isNotEmpty ? fallbackName : 'Pengguna');
    final rawUsername = _str(row?['username']);
    final username = rawUsername.isNotEmpty
        ? (rawUsername.startsWith('@') ? rawUsername : '@$rawUsername')
        : '@${displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';

    return UserProfile(
      displayName: displayName,
      username: username,
      email: email,
      bio: _str(row?['bio']).isNotEmpty
          ? _str(row?['bio'])
          : 'Menata uang, satu langkah setiap hari.',
      statusText: _str(row?['status_text']).isNotEmpty
          ? _str(row?['status_text'])
          : 'Terhubung dengan Supabase',
      avatarPresetIndex: 0,
      bannerPresetIndex: 0,
      chatPrivacy: ChatPrivacyOption.everyone,
      showOnlineStatus: true,
      showReadReceipts: true,
      cardStyle: BalanceCardStyle.gradientGlass,
    );
  }

  static Wallet _parseWallet(Map<String, dynamic> row) {
    final typeStr = _str(row['type']).toLowerCase();
    final type = switch (typeStr) {
      'bank' => WalletType.bank,
      'ewallet' || 'e_wallet' || 'e-wallet' => WalletType.ewallet,
      'cash' || 'tunai' => WalletType.cash,
      'credit' || 'kredit' => WalletType.credit,
      _ => WalletType.other,
    };
    final bal = _intVal(row['current_balance'] ?? row['initial_balance']);
    final currency = _str(row['currency']).isNotEmpty
        ? _str(row['currency'])
        : 'IDR';
    return Wallet(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Dompet',
      type: type,
      subtitle: '${type.label} · $currency',
      balance: bal,
      colorValue: _colorVal(row['color'], 0xFF16A34A),
      iconCodePoint: _iconCodePoint(
        row['icon'],
        Icons.account_balance_wallet_rounded.codePoint,
      ),
      isPrimary: row['is_primary'] == true,
      archived: row['is_archived'] == true,
      currency: currency,
    );
  }

  static CategoryItem _parseCategory(Map<String, dynamic> row) {
    final typeStr = _str(row['type']).toLowerCase();
    final type = typeStr == 'income'
        ? TransactionType.income
        : TransactionType.expense;
    return CategoryItem(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Lainnya',
      type: type,
      colorValue: _colorVal(row['color'], 0xFF16A34A),
      iconCodePoint: _iconCodePoint(row['icon'], Icons.category_rounded.codePoint),
      isCustom: row['user_id'] != null,
    );
  }

  static TransactionItem _parseTransaction(Map<String, dynamic> row) {
    final typeStr = _str(row['type']).toLowerCase();
    final type = switch (typeStr) {
      'income' => TransactionType.income,
      'transfer' => TransactionType.transfer,
      _ => TransactionType.expense,
    };
    final srcStr = _str(row['source']).toLowerCase();
    final source = switch (srcStr) {
      'voice' => TransactionSource.voice,
      'scan' => TransactionSource.scan,
      'installment' => TransactionSource.installment,
      _ => TransactionSource.manual,
    };
    final rawNote = _str(row['note']);
    final parts = rawNote.split(' — ');
    final title = parts.first.trim().isNotEmpty
        ? parts.first.trim()
        : (type == TransactionType.income
            ? 'Pemasukan'
            : type == TransactionType.transfer
                ? 'Transfer'
                : 'Pengeluaran');
    final note = parts.length > 1 ? parts.sublist(1).join(' — ').trim() : '';
    final rawTags = row['tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList()
        : const <String>[];

    return TransactionItem(
      id: _str(row['id']),
      title: title,
      amount: _intVal(row['amount']),
      type: type,
      categoryId: _str(row['category_id']),
      walletId: _str(row['wallet_id']),
      toWalletId: row['to_wallet_id']?.toString(),
      adminFee: _intVal(row['admin_fee']),
      date: _dateVal(row['occurred_at'] ?? row['created_at']) ?? DateTime.now(),
      note: note,
      tags: tags,
      receiptLabel: row['attachment_url']?.toString(),
      source: source,
    );
  }

  static BudgetItem _parseBudget(Map<String, dynamic> row) {
    return BudgetItem(
      id: _str(row['id']),
      categoryId: _str(row['category_id']),
      limitAmount: _intVal(row['amount_limit']),
    );
  }

  static GoalDeposit _parseGoalDeposit(Map<String, dynamic> row) {
    return GoalDeposit(
      id: _str(row['id']),
      amount: _intVal(row['amount']),
      date: _dateVal(row['created_at']) ?? DateTime.now(),
      walletId: _str(row['wallet_id']),
      isWithdrawal: _str(row['type']).toLowerCase() == 'withdraw',
    );
  }

  static SavingGoal _parseGoal(
    Map<String, dynamic> row,
    List<GoalDeposit> deposits,
  ) {
    return SavingGoal(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Target',
      targetAmount: _intVal(row['target_amount']),
      savedAmount: _intVal(row['current_amount']),
      sourceWalletId: _str(row['source_wallet_id']),
      deadline: _dateVal(row['deadline']),
      reminderLabel: _str(row['reminder_frequency']).isNotEmpty
          ? _str(row['reminder_frequency'])
          : 'Mingguan',
      deposits: deposits,
    );
  }

  static InstallmentItem _parseInstallment(Map<String, dynamic> row) {
    final statusStr = _str(row['status']).toLowerCase();
    final status = switch (statusStr) {
      'paid_off' || 'lunas' || 'completed' => InstallmentStatus.paidOff,
      'overdue' || 'late' || 'terlambat' => InstallmentStatus.overdue,
      'due_today' || 'due' || 'jatuh_tempo' => InstallmentStatus.dueToday,
      _ => InstallmentStatus.active,
    };
    return InstallmentItem(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Cicilan',
      totalLoan: _intVal(row['total_amount']),
      totalTerms: _intVal(row['tenor']).clamp(1, 360),
      paidTerms: _intVal(row['paid_tenor']),
      monthlyAmount: _intVal(row['monthly_amount']),
      dueDate: _dateVal(row['next_due_date'] ?? row['created_at']) ??
          DateTime.now(),
      walletId: _str(row['wallet_id']),
      status: status,
      interestRate: _doubleVal(row['interest_rate']),
    );
  }

  static AppNotification _parseNotification(Map<String, dynamic> row) {
    final typeStr = _str(row['type']).toLowerCase();
    final kind = switch (typeStr) {
      'chat' => NotificationKind.chat,
      'installment' => NotificationKind.installment,
      'goal' => NotificationKind.goal,
      'budget' => NotificationKind.budget,
      _ => NotificationKind.system,
    };
    final created = _dateVal(row['created_at']) ?? DateTime.now();
    final hh = created.hour.toString().padLeft(2, '0');
    final mm = created.minute.toString().padLeft(2, '0');
    return AppNotification(
      id: _str(row['id']),
      title: _str(row['title']).isNotEmpty ? _str(row['title']) : 'Notifikasi',
      body: _str(row['body']),
      timeLabel: '$hh.$mm',
      groupLabel: 'TERBARU',
      kind: kind,
      unread: row['is_read'] != true,
    );
  }

  static String _installmentStatusToDb(InstallmentStatus status) {
    return switch (status) {
      InstallmentStatus.active => 'active',
      InstallmentStatus.dueToday => 'due_today',
      InstallmentStatus.overdue => 'overdue',
      InstallmentStatus.paidOff => 'paid_off',
    };
  }

  static String _str(dynamic v) => v == null ? '' : v.toString();

  static int _intVal(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.round();
    if (v is String) return num.tryParse(v)?.round() ?? 0;
    return 0;
  }

  static double _doubleVal(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }

  static DateTime? _dateVal(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }

  static int _colorVal(dynamic v, int fallback) {
    if (v is int) return v;
    if (v is String) {
      final clean = v.replaceFirst('#', '').replaceFirst('0x', '');
      if (clean.length == 6) {
        return int.tryParse('FF$clean', radix: 16) ?? fallback;
      }
      return int.tryParse(clean, radix: 16) ?? fallback;
    }
    return fallback;
  }

  static int _iconCodePoint(dynamic v, int fallback) {
    if (v is int) return v;
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}

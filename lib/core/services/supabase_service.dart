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
    this.settings,
    this.wallets = const [],
    this.categories = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.goals = const [],
    this.installments = const [],
    this.notifications = const [],
  });

  final UserProfile? profile;
  final AppSettings? settings;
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
/// Seluruh nama tabel & kolom mengikuti dokumentasi resmi backend
/// di `https://maliknur28.github.io` (Standard public schema, versi 17.2).
abstract final class SupabaseService {
  static bool _initialized = false;
  static String? _initError;
  static final Random _rng = Random.secure();
  static final ValueNotifier<String?> lastSyncError =
      ValueNotifier<String?>(null);

  static bool get isInitialized => _initialized;
  static String? get initError => _initError;

  static void _recordError(String op, Object error) {
    final msg = friendlyError(error);
    debugPrint('[Supabase][$op] $msg');
    lastSyncError.value = '$op: $msg';
  }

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
  /// deterministik ke format UUID v4 valid. Aman pada Dart VM & JS (Web).
  static String ensureUuid(String id) {
    if (_uuidRe.hasMatch(id)) return id;
    var h1 = 0x1234567;
    var h2 = 0x7654321;
    var h3 = 0x3141592;
    var h4 = 0x2718281;
    for (final code in id.codeUnits) {
      h1 = (h1 * 31 + code) & 0x0fffffff;
      h2 = (h2 * 37 + code + h1) & 0x0fffffff;
      h3 = (h3 * 41 + code + h2) & 0x0fffffff;
      h4 = (h4 * 43 + code + h3) & 0x0fffffff;
    }
    final hex = [
      h1.toRadixString(16).padLeft(8, '0'),
      h2.toRadixString(16).padLeft(8, '0'),
      h3.toRadixString(16).padLeft(8, '0'),
      h4.toRadixString(16).padLeft(8, '0'),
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

    final profileRow = await _safeSingle(
      () => client.from('profiles').select().eq('id', uid).maybeSingle(),
    );
    final walletRows = await _safeList(
      () => client
          .from('wallets')
          .select()
          .eq('user_id', uid)
          .isFilter('deleted_at', null)
          .order('sort_order', ascending: true)
          .order('created_at', ascending: true),
    );
    final categoryRows = await _safeList(
      () => client
          .from('categories')
          .select()
          .or('user_id.is.null,user_id.eq.$uid')
          .isFilter('deleted_at', null)
          .order('sort_order', ascending: true)
          .order('name', ascending: true),
    );
    final txRows = await _safeList(
      () => client
          .from('transactions')
          .select()
          .eq('user_id', uid)
          .isFilter('deleted_at', null)
          .order('occurred_at', ascending: false),
    );
    final budgetRows = await _safeList(
      () => client
          .from('budgets')
          .select()
          .eq('user_id', uid)
          .eq('is_active', true)
          .isFilter('deleted_at', null),
    );
    final goalRows = await _safeList(
      () => client
          .from('saving_goals')
          .select()
          .eq('user_id', uid)
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false),
    );
    final depositRows = await _safeList(
      () => client
          .from('goal_deposits')
          .select()
          .eq('user_id', uid)
          .isFilter('deleted_at', null)
          .order('occurred_at', ascending: false),
    );
    final installmentRows = await _safeList(
      () => client
          .from('installments')
          .select()
          .eq('user_id', uid)
          .isFilter('deleted_at', null)
          .order('next_due_date', ascending: true),
    );
    final installmentPaymentRows = await _safeList(
      () => client
          .from('installment_payments')
          .select()
          .eq('user_id', uid)
          .isFilter('deleted_at', null)
          .order('paid_at', ascending: false),
    );
    final notifRows = await _safeList(
      () => client
          .from('notifications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false),
    );

    final profile = profileFromJson(profileRow, user);
    final settings = settingsFromProfileJson(profileRow);
    final wallets = walletRows.map(walletFromJson).toList();
    final categories = categoryRows.map(categoryFromJson).toList();
    final transactions = txRows.map(transactionFromJson).toList();
    final budgets = budgetRows.map(budgetFromJson).toList();

    final depositsByGoal = <String, List<GoalDeposit>>{};
    for (final row in depositRows) {
      final gid = _str(row['goal_id']);
      if (gid.isEmpty) continue;
      depositsByGoal.putIfAbsent(gid, () => []).add(goalDepositFromJson(row));
    }

    final goals = goalRows
        .map((row) =>
            goalFromJson(row, depositsByGoal[_str(row['id'])] ?? const []))
        .toList();

    final paymentsByInstallment = <String, List<InstallmentPayment>>{};
    for (final row in installmentPaymentRows) {
      final iid = _str(row['installment_id']);
      if (iid.isEmpty) continue;
      paymentsByInstallment
          .putIfAbsent(iid, () => [])
          .add(installmentPaymentFromJson(row));
    }

    final installments = installmentRows
        .map((row) => installmentFromJson(
              row,
              paymentsByInstallment[_str(row['id'])] ?? const [],
            ))
        .toList();

    final notifications = notifRows.map(notificationFromJson).toList();

    return SupabaseUserSnapshot(
      profile: profile,
      settings: settings,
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
  // DATA SYNC (WRITE - AKUN & NOTIFIKASI)
  // ---------------------------------------------------------------------------

  static Future<void> upsertProfile(
    UserProfile profile, {
    AppSettings? settings,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('profiles').upsert(
            profileToJson(
              userId: user.id,
              profile: profile,
              settings: settings,
            ),
          );
      lastSyncError.value = null;
    } catch (e) {
      _recordError('upsertProfile', e);
    }
  }

  static Future<void> updateSettings(AppSettings settings) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('profiles')
          .update(settingsToProfileJson(settings))
          .eq('id', user.id);
      lastSyncError.value = null;
    } catch (e) {
      _recordError('updateSettings', e);
    }
  }

  static Future<void> markNotificationRead(String id) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final nowIso = DateTime.now().toIso8601String();
    try {
      await client
          .from('notifications')
          .update({'is_read': true, 'read_at': nowIso})
          .eq('id', ensureUuid(id))
          .eq('user_id', user.id);
    } catch (e) {
      _recordError('markNotificationRead', e);
    }
  }

  static Future<void> markAllNotificationsRead() async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final nowIso = DateTime.now().toIso8601String();
    try {
      await client
          .from('notifications')
          .update({'is_read': true, 'read_at': nowIso})
          .eq('user_id', user.id)
          .eq('is_read', false);
    } catch (e) {
      _recordError('markAllNotificationsRead', e);
    }
  }

  static Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('device_tokens').upsert({
        'user_id': user.id,
        'token': token,
        'platform': platform,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  static Future<void> blockUser(String blockedUserId) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('blocks').insert({
        'id': newUuid(),
        'blocker_id': user.id,
        'blocked_id': ensureUuid(blockedUserId),
      });
    } catch (_) {}
  }

  static Future<void> unblockUser(String blockedUserId) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('blocks')
          .delete()
          .eq('blocker_id', user.id)
          .eq('blocked_id', ensureUuid(blockedUserId));
    } catch (_) {}
  }

  static Future<void> submitReport({
    String? reportedUserId,
    String? messageId,
    required String reason,
    String? details,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('reports').insert({
        'id': newUuid(),
        'reporter_id': user.id,
        'reported_user_id':
            reportedUserId != null ? ensureUuid(reportedUserId) : null,
        'message_id': messageId != null ? ensureUuid(messageId) : null,
        'reason': reason,
        'details': details,
        'status': 'pending',
      });
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // DATA SYNC (WRITE - KEUANGAN)
  // ---------------------------------------------------------------------------

  static Future<void> upsertWallet(Wallet w) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('wallets')
          .upsert(walletToJson(userId: user.id, wallet: w));
      lastSyncError.value = null;
    } catch (e) {
      _recordError('upsertWallet', e);
    }
  }

  static Future<void> updateWalletBalance(String walletId, int newBalance) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('wallets')
          .update({
            'current_balance': newBalance,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', ensureUuid(walletId))
          .eq('user_id', user.id);
    } catch (e) {
      _recordError('updateWalletBalance', e);
    }
  }

  static Future<void> softDeleteWallet(String walletId) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final nowIso = DateTime.now().toIso8601String();
    try {
      await client
          .from('wallets')
          .update({'deleted_at': nowIso, 'updated_at': nowIso})
          .eq('id', ensureUuid(walletId))
          .eq('user_id', user.id);
    } catch (e) {
      _recordError('softDeleteWallet', e);
    }
  }

  static Future<void> insertCategory(CategoryItem item) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('categories')
          .upsert(categoryToJson(userId: user.id, item: item));
    } catch (e) {
      _recordError('insertCategory', e);
    }
  }

  static Future<void> upsertTransaction(TransactionItem tx) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('transactions')
          .upsert(transactionToJson(userId: user.id, tx: tx));
      lastSyncError.value = null;
    } catch (e) {
      _recordError('upsertTransaction', e);
    }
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
    } catch (e) {
      _recordError('deleteTransaction', e);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchRecurringTransactions() async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];
    return _safeList(
      () => client
          .from('recurring_transactions')
          .select()
          .eq('user_id', user.id)
          .isFilter('deleted_at', null)
          .order('next_run_at', ascending: true),
    );
  }

  static Future<void> upsertRecurringTransaction({
    required String id,
    required TransactionItem tx,
    required String frequency,
    int intervalCount = 1,
    DateTime? nextRunAt,
    DateTime? endAt,
    bool isActive = true,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('recurring_transactions').upsert(
            recurringTransactionToJson(
              id: id,
              userId: user.id,
              tx: tx,
              frequency: frequency,
              intervalCount: intervalCount,
              nextRunAt: nextRunAt ?? _nextRecurringDate(tx.date, frequency),
              endAt: endAt,
              isActive: isActive,
            ),
          );
    } catch (_) {}
  }

  static Future<void> upsertBudget(BudgetItem budget) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('budgets')
          .upsert(budgetToJson(userId: user.id, budget: budget));
      lastSyncError.value = null;
    } catch (e) {
      _recordError('upsertBudget', e);
    }
  }

  static Future<void> upsertGoal(SavingGoal goal) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('saving_goals')
          .upsert(goalToJson(userId: user.id, goal: goal));
      lastSyncError.value = null;
    } catch (e) {
      _recordError('upsertGoal', e);
    }
  }

  static Future<void> insertGoalDeposit({
    required String goalId,
    required GoalDeposit deposit,
    required int nextSavedAmount,
    required bool isCompleted,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final nowIso = DateTime.now().toIso8601String();
    try {
      final gid = ensureUuid(goalId);
      await client.from('goal_deposits').insert(
            goalDepositToJson(
              userId: user.id,
              goalId: gid,
              deposit: deposit,
            ),
          );
      await client
          .from('saving_goals')
          .update({
            'current_amount': nextSavedAmount,
            'is_completed': isCompleted,
            if (isCompleted) 'completed_at': nowIso,
            'updated_at': nowIso,
          })
          .eq('id', gid)
          .eq('user_id', user.id);
      lastSyncError.value = null;
    } catch (e) {
      _recordError('insertGoalDeposit', e);
    }
  }

  static Future<void> upsertInstallment(InstallmentItem item) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('installments')
          .upsert(installmentToJson(userId: user.id, item: item));
      lastSyncError.value = null;
    } catch (e) {
      _recordError('upsertInstallment', e);
    }
  }

  static Future<void> updateInstallmentReminders({
    required String installmentId,
    required List<String> reminders,
    String reminderTime = '09:00:00',
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('installments')
          .update({
            'reminder_days_before': _reminderDaysFromLabels(reminders),
            'reminder_time': reminderTime,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', ensureUuid(installmentId))
          .eq('user_id', user.id);
    } catch (e) {
      _recordError('updateInstallmentReminders', e);
    }
  }

  static Future<void> insertInstallmentPayment({
    required String installmentId,
    required InstallmentPayment payment,
    required int nextPaidTerms,
    required DateTime nextDueDate,
    required InstallmentStatus nextStatus,
    String? transactionId,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      final iid = ensureUuid(installmentId);
      await client.from('installment_payments').insert(
            installmentPaymentToJson(
              userId: user.id,
              installmentId: iid,
              payment: payment,
              transactionId: transactionId ?? payment.transactionId,
            ),
          );
      await client
          .from('installments')
          .update({
            'paid_tenor': nextPaidTerms,
            'next_due_date': _dateOnly(nextDueDate),
            'due_day': nextDueDate.day,
            'status': _installmentStatusToDb(nextStatus),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', iid)
          .eq('user_id', user.id);
      lastSyncError.value = null;
    } catch (e) {
      _recordError('insertInstallmentPayment', e);
    }
  }

  // ---------------------------------------------------------------------------
  // DATA SYNC (CHAT: /conversations, /conversation_members, /messages)
  // ---------------------------------------------------------------------------

  static Future<List<Map<String, dynamic>>> fetchConversations() async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];
    return _safeList(
      () => client
          .from('conversations')
          .select()
          .order('last_message_at', ascending: false),
    );
  }

  static Future<List<Map<String, dynamic>>> fetchMessages(
    String conversationId,
  ) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];
    return _safeList(
      () => client
          .from('messages')
          .select()
          .eq('conversation_id', ensureUuid(conversationId))
          .isFilter('deleted_for_everyone_at', null)
          .order('sent_at', ascending: true),
    );
  }

  static Future<void> sendChatMessage({
    required String id,
    required String conversationId,
    required String content,
    String type = 'text',
    String? replyToId,
    String? mediaUrl,
    Map<String, dynamic>? metadata,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final nowIso = DateTime.now().toIso8601String();
    try {
      await client.from('messages').insert({
        'id': ensureUuid(id),
        'conversation_id': ensureUuid(conversationId),
        'sender_id': user.id,
        'reply_to_id': replyToId != null ? ensureUuid(replyToId) : null,
        'type': type,
        'content': content,
        'media_url': mediaUrl,
        'metadata': metadata,
        'status': 'sent',
        'sent_at': nowIso,
        'updated_at': nowIso,
      });
      await client
          .from('conversations')
          .update({'last_message_at': nowIso, 'updated_at': nowIso})
          .eq('id', ensureUuid(conversationId));
    } catch (_) {}
  }

  /// `/conversation_members` tidak memiliki kolom `id`; sesuai dokumentasi,
  /// PATCH & DELETE difilter dengan `conversation_id` dan `user_id`.
  static Future<void> markConversationRead(String conversationId) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('conversation_members')
          .update({'last_read_at': DateTime.now().toIso8601String()})
          .eq('conversation_id', ensureUuid(conversationId))
          .eq('user_id', user.id);
    } catch (_) {}
  }

  /// `/conversation_members` tidak memiliki kolom `id`; difilter dengan
  /// `conversation_id` dan `user_id`.
  static Future<void> setConversationMuted({
    required String conversationId,
    required bool isMuted,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('conversation_members')
          .update({'is_muted': isMuted})
          .eq('conversation_id', ensureUuid(conversationId))
          .eq('user_id', user.id);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // DATA SYNC (AI: /ai_conversations, /ai_messages)
  // ---------------------------------------------------------------------------

  static Future<void> upsertAiConversation({
    required String id,
    required String title,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('ai_conversations').upsert({
        'id': ensureUuid(id),
        'user_id': user.id,
        'title': title,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> fetchAiMessages(
    String conversationId,
  ) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];
    return _safeList(
      () => client
          .from('ai_messages')
          .select()
          .eq('conversation_id', ensureUuid(conversationId))
          .eq('user_id', user.id)
          .order('created_at', ascending: true),
    );
  }

  static Future<void> insertAiMessage({
    required String id,
    required String conversationId,
    required String role,
    required String content,
    Map<String, dynamic>? toolCalls,
    String? feedback,
  }) async {
    final client = clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('ai_messages').insert({
        'id': ensureUuid(id),
        'conversation_id': ensureUuid(conversationId),
        'user_id': user.id,
        'role': role,
        'content': content,
        'tool_calls': toolCalls,
        'feedback': feedback,
      });
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // FROM JSON / TO JSON (selaras dengan https://maliknur28.github.io)
  // ---------------------------------------------------------------------------

  static UserProfile profileFromJson(Map<String, dynamic>? row, User user) {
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

    final privacyStr = _str(row?['privacy_allow_messages']).toLowerCase();
    final chatPrivacy = switch (privacyStr) {
      'contacts' || 'contacts_only' => ChatPrivacyOption.contactsOnly,
      'nobody' || 'none' => ChatPrivacyOption.nobody,
      _ => ChatPrivacyOption.everyone,
    };

    final styleStr = _str(row?['balance_card_style']).toLowerCase();
    final cardStyle = switch (styleStr) {
      'solid' || 'solid_green' || 'solidgreen' => BalanceCardStyle.solidGreen,
      'glass' ||
      'minimal' ||
      'minimal_surface' ||
      'minimalsurface' =>
        BalanceCardStyle.minimalSurface,
      _ => BalanceCardStyle.gradientGlass,
    };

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
      avatarPresetIndex: _intVal(row?['avatar_preset']),
      bannerPresetIndex: 0,
      chatPrivacy: chatPrivacy,
      showOnlineStatus: row?['privacy_show_online'] != false,
      showReadReceipts: row?['privacy_read_receipts'] != false,
      cardStyle: cardStyle,
      avatarUrl: row?['avatar_url']?.toString(),
      bannerUrl: row?['banner_url']?.toString(),
      lastSeenAt: _dateVal(row?['last_seen_at']),
    );
  }

  static AppSettings? settingsFromProfileJson(Map<String, dynamic>? row) {
    if (row == null) return null;
    final themeStr = _str(row['theme']).toLowerCase();
    final themeMode = switch (themeStr) {
      'light' => ZetraxThemeMode.light,
      'dark' => ZetraxThemeMode.dark,
      _ => ZetraxThemeMode.system,
    };
    final accentStr = _str(row['accent_color']).toLowerCase();
    final accent = switch (accentStr) {
      'teal' || '#0d9488' => ZetraxAccent.teal,
      'forest' || '#15803d' => ZetraxAccent.forest,
      'blue' || '#2563eb' => ZetraxAccent.blue,
      _ => ZetraxAccent.emerald,
    };
    final notifPrefs = row['notification_preferences'] is Map
        ? Map<String, dynamic>.from(row['notification_preferences'] as Map)
        : const <String, dynamic>{};

    return AppSettings(
      themeMode: themeMode,
      accent: accent,
      reduceMotion: row['reduce_motion'] == true,
      languageCode:
          _str(row['locale']).isNotEmpty ? _str(row['locale']) : 'id',
      primaryCurrency: _str(row['default_currency']).isNotEmpty
          ? _str(row['default_currency'])
          : 'IDR',
      dateFormat: _str(row['date_format']).isNotEmpty
          ? _str(row['date_format'])
          : 'dd MMM yyyy',
      firstDayOfWeek: _firstDayToLabel(row['first_day_of_week']),
      financialMonthStartDay:
          _intVal(row['financial_month_start_day'] ?? 1).clamp(1, 28),
      hideBalance: row['hide_balance'] == true,
      analyticsEnabled: row['analytics_enabled'] != false,
      notifMaster: notifPrefs['master'] != false,
      notifInstallments: notifPrefs['installments'] != false,
      notifGoals: notifPrefs['goals'] != false,
      notifBudgets: notifPrefs['budgets'] != false,
      notifChat: notifPrefs['chat'] != false,
      notifWeeklySummary: notifPrefs['weekly_summary'] != false,
      dndEnabled: notifPrefs['dnd_enabled'] == true,
    );
  }

  static Map<String, dynamic> profileToJson({
    required String userId,
    required UserProfile profile,
    AppSettings? settings,
  }) {
    final sanitizedUsername = profile.username
        .replaceFirst(RegExp(r'^@+'), '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final cardStyleDb = switch (profile.cardStyle) {
      BalanceCardStyle.gradientGlass => 'gradient',
      BalanceCardStyle.solidGreen => 'solid',
      BalanceCardStyle.minimalSurface => 'glass',
    };
    final privacyDb = switch (profile.chatPrivacy) {
      ChatPrivacyOption.everyone => 'everyone',
      ChatPrivacyOption.contactsOnly => 'contacts',
      ChatPrivacyOption.nobody => 'nobody',
    };

    return {
      'id': userId,
      if (sanitizedUsername.length >= 3) 'username': sanitizedUsername,
      'display_name': profile.displayName,
      'avatar_url': profile.avatarUrl,
      'avatar_preset': profile.avatarPresetIndex.toString(),
      'banner_url': profile.bannerUrl,
      'bio': profile.bio,
      'status_text': profile.statusText,
      'balance_card_style': cardStyleDb,
      'privacy_allow_messages': privacyDb,
      'privacy_show_online': profile.showOnlineStatus,
      'privacy_read_receipts': profile.showReadReceipts,
      if (settings != null) ...settingsToProfileJson(settings),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static Map<String, dynamic> settingsToProfileJson(AppSettings settings) {
    final accentHex = switch (settings.accent) {
      ZetraxAccent.emerald => '#16A34A',
      ZetraxAccent.teal => '#0D9488',
      ZetraxAccent.forest => '#15803D',
      ZetraxAccent.blue => '#2563EB',
    };
    return {
      'default_currency': settings.primaryCurrency,
      'locale': settings.languageCode,
      'theme': settings.themeMode.name,
      'accent_color': accentHex,
      'date_format': settings.dateFormat,
      'first_day_of_week': _labelToFirstDay(settings.firstDayOfWeek),
      'financial_month_start_day': settings.financialMonthStartDay,
      'reduce_motion': settings.reduceMotion,
      'hide_balance': settings.hideBalance,
      'analytics_enabled': settings.analyticsEnabled,
      'notification_preferences': {
        'master': settings.notifMaster,
        'installments': settings.notifInstallments,
        'goals': settings.notifGoals,
        'budgets': settings.notifBudgets,
        'chat': settings.notifChat,
        'weekly_summary': settings.notifWeeklySummary,
        'sound': true,
        'vibrate': true,
        'dnd_enabled': settings.dndEnabled,
        'dnd_start': '22:00',
        'dnd_end': '07:00',
      },
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static Wallet walletFromJson(Map<String, dynamic> row) {
    final typeStr = _str(row['type']).toLowerCase();
    final type = switch (typeStr) {
      'bank' => WalletType.bank,
      'ewallet' || 'e_wallet' || 'e-wallet' => WalletType.ewallet,
      'cash' || 'tunai' => WalletType.cash,
      'credit' || 'kredit' => WalletType.credit,
      _ => WalletType.other,
    };
    final initialBal = _intVal(row['initial_balance']);
    final currentBal = _intVal(row['current_balance'] ?? row['initial_balance']);
    final currency = _str(row['currency']).isNotEmpty
        ? _str(row['currency'])
        : 'IDR';
    return Wallet(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Dompet',
      type: type,
      subtitle: '${type.label} · $currency',
      balance: currentBal,
      initialBalance: initialBal,
      colorValue: _colorVal(row['color'], 0xFF16A34A),
      iconCodePoint: _iconCodePoint(
        row['icon'],
        Icons.account_balance_wallet_rounded.codePoint,
      ),
      isPrimary: row['is_primary'] == true,
      archived: row['is_archived'] == true,
      currency: currency,
      sortOrder: _intVal(row['sort_order']),
    );
  }

  static Map<String, dynamic> walletToJson({
    required String userId,
    required Wallet wallet,
  }) {
    final walletTypeDb = switch (wallet.type) {
      WalletType.bank => 'bank',
      WalletType.ewallet => 'e_wallet',
      WalletType.cash => 'cash',
      WalletType.credit => 'credit_card',
      WalletType.other => 'other',
    };
    return {
      'id': ensureUuid(wallet.id),
      'user_id': userId,
      'name': wallet.name,
      'type': walletTypeDb,
      'icon': wallet.iconCodePoint.toString(),
      'color': _hexColor(wallet.colorValue),
      'initial_balance': wallet.initialBalance ?? wallet.balance,
      'current_balance': wallet.balance,
      'currency': wallet.currency,
      'is_primary': wallet.isPrimary,
      'is_archived': wallet.archived,
      'sort_order': wallet.sortOrder,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static CategoryItem categoryFromJson(Map<String, dynamic> row) {
    final typeStr = _str(row['type']).toLowerCase();
    final type = typeStr == 'income'
        ? TransactionType.income
        : TransactionType.expense;
    final isDefault = row['is_default'] == true;
    return CategoryItem(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Lainnya',
      nameEn: row['name_en']?.toString(),
      type: type,
      colorValue: _colorVal(row['color'], 0xFF16A34A),
      iconCodePoint:
          _iconCodePoint(row['icon'], Icons.category_rounded.codePoint),
      isDefault: isDefault,
      sortOrder: _intVal(row['sort_order']),
      isCustom: !isDefault && row['user_id'] != null,
    );
  }

  static Map<String, dynamic> categoryToJson({
    required String userId,
    required CategoryItem item,
  }) {
    return {
      'id': ensureUuid(item.id),
      'user_id': userId,
      'name': item.name,
      'name_en': item.nameEn,
      'icon': item.iconCodePoint.toString(),
      'color': _hexColor(item.colorValue),
      'type': item.type.name,
      'is_default': item.isDefault,
      'sort_order': item.sortOrder,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static TransactionItem transactionFromJson(Map<String, dynamic> row) {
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
      recurringId: row['recurring_id']?.toString(),
      locationName: row['location_name']?.toString(),
      latitude: row['latitude'] == null ? null : _doubleVal(row['latitude']),
      longitude: row['longitude'] == null ? null : _doubleVal(row['longitude']),
    );
  }

  static Map<String, dynamic> transactionToJson({
    required String userId,
    required TransactionItem tx,
  }) {
    final combinedNote = tx.note.isEmpty
        ? tx.title
        : (tx.title == tx.note ? tx.title : '${tx.title} — ${tx.note}');
    return {
      'id': ensureUuid(tx.id),
      'user_id': userId,
      'wallet_id': ensureUuid(tx.walletId),
      'to_wallet_id':
          tx.toWalletId != null ? ensureUuid(tx.toWalletId!) : null,
      'category_id': (tx.type == TransactionType.transfer || tx.categoryId.isEmpty)
          ? null
          : ensureUuid(tx.categoryId),
      'type': tx.type.name,
      'amount': tx.amount,
      'admin_fee': tx.adminFee,
      'occurred_at': tx.date.toIso8601String(),
      'note': combinedNote,
      'attachment_url': tx.receiptLabel,
      'tags': tx.tags,
      'location_name': tx.locationName,
      'latitude': tx.latitude,
      'longitude': tx.longitude,
      'source': tx.source.name,
      'recurring_id':
          tx.recurringId != null ? ensureUuid(tx.recurringId!) : null,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static Map<String, dynamic> recurringTransactionToJson({
    required String id,
    required String userId,
    required TransactionItem tx,
    required String frequency,
    required int intervalCount,
    required DateTime nextRunAt,
    DateTime? endAt,
    bool isActive = true,
  }) {
    final combinedNote = tx.note.isEmpty ? tx.title : '${tx.title} — ${tx.note}';
    return {
      'id': ensureUuid(id),
      'user_id': userId,
      'wallet_id': ensureUuid(tx.walletId),
      'to_wallet_id':
          tx.toWalletId != null ? ensureUuid(tx.toWalletId!) : null,
      'category_id': (tx.type == TransactionType.transfer || tx.categoryId.isEmpty)
          ? null
          : ensureUuid(tx.categoryId),
      'type': tx.type.name,
      'amount': tx.amount,
      'admin_fee': tx.adminFee,
      'frequency': _normalizeFrequency(frequency),
      'interval_count': intervalCount,
      'next_run_at': nextRunAt.toIso8601String(),
      'end_at': endAt?.toIso8601String(),
      'note': combinedNote,
      'is_active': isActive,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static BudgetItem budgetFromJson(Map<String, dynamic> row) {
    return BudgetItem(
      id: _str(row['id']),
      categoryId: _str(row['category_id']),
      limitAmount: _intVal(row['amount_limit']),
      period: _str(row['period']).isNotEmpty ? _str(row['period']) : 'monthly',
      startDate: _dateVal(row['start_date']),
      alert80Sent: row['alert_80_sent'] == true,
      alert100Sent: row['alert_100_sent'] == true,
      isActive: row['is_active'] != false,
    );
  }

  static Map<String, dynamic> budgetToJson({
    required String userId,
    required BudgetItem budget,
  }) {
    final now = DateTime.now();
    final startDate = budget.startDate ?? DateTime(now.year, now.month, 1);
    return {
      'id': ensureUuid(budget.id),
      'user_id': userId,
      'category_id': ensureUuid(budget.categoryId),
      'amount_limit': budget.limitAmount,
      'period': budget.period,
      'start_date': _dateOnly(startDate),
      'alert_80_sent': budget.alert80Sent,
      'alert_100_sent': budget.alert100Sent,
      'is_active': budget.isActive,
      'updated_at': now.toIso8601String(),
    };
  }

  static GoalDeposit goalDepositFromJson(Map<String, dynamic> row) {
    return GoalDeposit(
      id: _str(row['id']),
      amount: _intVal(row['amount']),
      date: _dateVal(row['occurred_at'] ?? row['created_at']) ?? DateTime.now(),
      walletId: _str(row['wallet_id']),
      isWithdrawal: _str(row['type']).toLowerCase() == 'withdraw',
      transactionId: row['transaction_id']?.toString(),
      note: _str(row['note']),
    );
  }

  static Map<String, dynamic> goalDepositToJson({
    required String userId,
    required String goalId,
    required GoalDeposit deposit,
  }) {
    return {
      'id': ensureUuid(deposit.id),
      'user_id': userId,
      'goal_id': ensureUuid(goalId),
      'wallet_id': ensureUuid(deposit.walletId),
      'transaction_id': deposit.transactionId != null
          ? ensureUuid(deposit.transactionId!)
          : null,
      'type': deposit.isWithdrawal ? 'withdraw' : 'deposit',
      'amount': deposit.amount,
      'note': deposit.note.isEmpty ? null : deposit.note,
      'occurred_at': deposit.date.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static SavingGoal goalFromJson(
    Map<String, dynamic> row,
    List<GoalDeposit> deposits,
  ) {
    final freqRaw = _str(row['reminder_frequency']).toLowerCase();
    final reminderLabel = switch (freqRaw) {
      'daily' || 'harian' => 'Harian',
      'monthly' || 'bulanan' => 'Bulanan',
      _ => 'Mingguan',
    };
    return SavingGoal(
      id: _str(row['id']),
      name: _str(row['name']).isNotEmpty ? _str(row['name']) : 'Target',
      targetAmount: _intVal(row['target_amount']),
      savedAmount: _intVal(row['current_amount']),
      sourceWalletId: _str(row['source_wallet_id']),
      deadline: _dateVal(row['deadline']),
      icon: row['icon']?.toString(),
      colorValue:
          row['color'] == null ? null : _colorVal(row['color'], 0xFF16A34A),
      imageUrl: row['image_url']?.toString(),
      reminderLabel: reminderLabel,
      lastMilestoneNotified: row['last_milestone_notified'] == null
          ? null
          : _intVal(row['last_milestone_notified']),
      isCompleted: row['is_completed'] == true,
      completedAt: _dateVal(row['completed_at']),
      deposits: deposits,
    );
  }

  static Map<String, dynamic> goalToJson({
    required String userId,
    required SavingGoal goal,
  }) {
    final completed = goal.isCompleted ||
        (goal.targetAmount > 0 && goal.savedAmount >= goal.targetAmount);
    return {
      'id': ensureUuid(goal.id),
      'user_id': userId,
      'source_wallet_id': ensureUuid(goal.sourceWalletId),
      'name': goal.name,
      'target_amount': goal.targetAmount,
      'current_amount': goal.savedAmount,
      'deadline': goal.deadline != null ? _dateOnly(goal.deadline!) : null,
      'icon': goal.icon,
      'color': goal.colorValue != null ? _hexColor(goal.colorValue!) : null,
      'image_url': goal.imageUrl,
      'reminder_frequency': _normalizeFrequency(goal.reminderLabel),
      'last_milestone_notified': goal.lastMilestoneNotified,
      'is_completed': completed,
      'completed_at': completed
          ? (goal.completedAt ?? DateTime.now()).toIso8601String()
          : null,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static InstallmentPayment installmentPaymentFromJson(
    Map<String, dynamic> row,
  ) {
    return InstallmentPayment(
      id: _str(row['id']),
      termNumber: _intVal(row['tenor_number']),
      amount: _intVal(row['amount']),
      date: _dateVal(row['paid_at'] ?? row['created_at']) ?? DateTime.now(),
      walletId: _str(row['wallet_id']),
      transactionId: row['transaction_id']?.toString(),
      note: _str(row['note']),
    );
  }

  static Map<String, dynamic> installmentPaymentToJson({
    required String userId,
    required String installmentId,
    required InstallmentPayment payment,
    String? transactionId,
  }) {
    return {
      'id': ensureUuid(payment.id),
      'user_id': userId,
      'installment_id': ensureUuid(installmentId),
      'wallet_id': ensureUuid(payment.walletId),
      'transaction_id':
          transactionId != null ? ensureUuid(transactionId) : null,
      'tenor_number': payment.termNumber,
      'amount': payment.amount,
      'paid_at': payment.date.toIso8601String(),
      'note': payment.note.isEmpty ? null : payment.note,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static InstallmentItem installmentFromJson(
    Map<String, dynamic> row,
    List<InstallmentPayment> payments,
  ) {
    final statusStr = _str(row['status']).toLowerCase();
    final status = switch (statusStr) {
      'paid_off' || 'lunas' || 'completed' => InstallmentStatus.paidOff,
      'overdue' || 'late' || 'terlambat' => InstallmentStatus.overdue,
      'due_today' || 'due' || 'jatuh_tempo' => InstallmentStatus.dueToday,
      _ => InstallmentStatus.active,
    };
    final reminderTime = _str(row['reminder_time']).isNotEmpty
        ? _str(row['reminder_time'])
        : '09:00:00';
    final displayTime = reminderTime.length >= 5
        ? reminderTime.substring(0, 5).replaceAll(':', '.')
        : '09.00';
    final daysRaw = row['reminder_days_before'];
    final reminders = daysRaw is List
        ? daysRaw.map((d) {
            final n = _intVal(d);
            return n == 0 ? 'Hari-H · $displayTime' : 'H-$n · $displayTime';
          }).toList()
        : const ['H-3 · 09.00', 'H-1 · 09.00', 'Hari-H · 09.00'];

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
      reminders: reminders,
      reminderTime: reminderTime,
      note: _str(row['note']),
      payments: payments,
    );
  }

  static Map<String, dynamic> installmentToJson({
    required String userId,
    required InstallmentItem item,
  }) {
    return {
      'id': ensureUuid(item.id),
      'user_id': userId,
      'wallet_id': ensureUuid(item.walletId),
      'name': item.name,
      'total_amount': item.totalLoan,
      'tenor': item.totalTerms,
      'paid_tenor': item.paidTerms,
      'monthly_amount': item.monthlyAmount,
      'due_day': item.dueDate.day,
      'next_due_date': _dateOnly(item.dueDate),
      'interest_rate': item.interestRate,
      'status': _installmentStatusToDb(item.status),
      'reminder_days_before': _reminderDaysFromLabels(item.reminders),
      'reminder_time': item.reminderTime,
      'note': item.note.isEmpty ? null : item.note,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static AppNotification notificationFromJson(Map<String, dynamic> row) {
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
    final payload = row['payload'] is Map
        ? Map<String, dynamic>.from(row['payload'] as Map)
        : const <String, dynamic>{};

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final createdDay = DateTime(created.year, created.month, created.day);
    final diffDays = today.difference(createdDay).inDays;
    final groupLabel = diffDays == 0
        ? 'HARI INI'
        : diffDays == 1
            ? 'KEMARIN'
            : '${created.day}/${created.month}/${created.year}';

    return AppNotification(
      id: _str(row['id']),
      title: _str(row['title']).isNotEmpty ? _str(row['title']) : 'Notifikasi',
      body: _str(row['body']),
      timeLabel: '$hh.$mm',
      groupLabel: groupLabel,
      kind: kind,
      unread: row['is_read'] != true,
      readAt: _dateVal(row['read_at']),
      route: payload['route']?.toString(),
      avatarInitials: payload['avatar_initials']?.toString(),
    );
  }

  // ---------------------------------------------------------------------------
  // HELPERS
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

  static String _installmentStatusToDb(InstallmentStatus status) {
    return switch (status) {
      InstallmentStatus.active => 'active',
      InstallmentStatus.dueToday => 'due',
      InstallmentStatus.overdue => 'overdue',
      InstallmentStatus.paidOff => 'paid_off',
    };
  }

  static String _firstDayToLabel(dynamic v) {
    if (v is String) {
      final lower = v.toLowerCase();
      if (lower.contains('minggu') || lower == 'sunday' || v == '7') {
        return 'Minggu';
      }
      if (lower.contains('senin') || lower == 'monday' || v == '1') {
        return 'Senin';
      }
    }
    if (v is num && v.round() == 7) return 'Minggu';
    return 'Senin';
  }

  static int _labelToFirstDay(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('minggu') || lower == 'sunday') return 7;
    if (lower.contains('sabtu') || lower == 'saturday') return 6;
    if (lower.contains('jumat') || lower == 'friday') return 5;
    if (lower.contains('kamis') || lower == 'thursday') return 4;
    if (lower.contains('rabu') || lower == 'wednesday') return 3;
    if (lower.contains('selasa') || lower == 'tuesday') return 2;
    return 1;
  }

  static String _normalizeFrequency(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('harian') || lower == 'daily') return 'daily';
    if (lower.contains('bulanan') || lower == 'monthly') return 'monthly';
    if (lower.contains('tahunan') || lower == 'yearly') return 'yearly';
    return 'weekly';
  }

  static DateTime _nextRecurringDate(DateTime from, String frequency) {
    final f = _normalizeFrequency(frequency);
    return switch (f) {
      'daily' => from.add(const Duration(days: 1)),
      'weekly' => from.add(const Duration(days: 7)),
      'yearly' => DateTime(from.year + 1, from.month, from.day),
      _ => DateTime(from.year, from.month + 1, from.day),
    };
  }

  static List<int> _reminderDaysFromLabels(List<String> labels) {
    final days = <int>[];
    for (final l in labels) {
      final lower = l.toLowerCase();
      if (lower.contains('hari-h') || lower.contains('hari h')) {
        days.add(0);
      } else {
        final match = RegExp(r'h-(\d+)').firstMatch(lower);
        if (match != null) {
          final n = int.tryParse(match.group(1)!);
          if (n != null) days.add(n);
        }
      }
    }
    return days.isEmpty ? [3, 1, 0] : days;
  }

  static String _dateOnly(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String _hexColor(int colorValue) {
    final rgb = (colorValue & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${rgb.toUpperCase()}';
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
    if (v is String) {
      final parsed = int.tryParse(v);
      if (parsed != null) return parsed;
      return switch (v.toLowerCase()) {
        'utensils' => Icons.restaurant_rounded.codePoint,
        'briefcase' => Icons.work_rounded.codePoint,
        'car' => Icons.directions_car_rounded.codePoint,
        'gift' => Icons.card_giftcard_rounded.codePoint,
        'wallet' => Icons.account_balance_wallet_rounded.codePoint,
        'bank' => Icons.account_balance_rounded.codePoint,
        'cash' => Icons.payments_rounded.codePoint,
        'shopping-bag' => Icons.shopping_bag_rounded.codePoint,
        'receipt' => Icons.receipt_long_rounded.codePoint,
        'laptop' => Icons.laptop_mac_rounded.codePoint,
        'film' => Icons.movie_rounded.codePoint,
        'trending-up' => Icons.trending_up_rounded.codePoint,
        'heart-pulse' => Icons.favorite_rounded.codePoint,
        'sparkles' => Icons.auto_awesome_rounded.codePoint,
        'graduation-cap' => Icons.school_rounded.codePoint,
        'calendar-clock' => Icons.event_repeat_rounded.codePoint,
        'coffee' => Icons.coffee_rounded.codePoint,
        'ellipsis' => Icons.more_horiz_rounded.codePoint,
        _ => fallback,
      };
    }
    return fallback;
  }
}

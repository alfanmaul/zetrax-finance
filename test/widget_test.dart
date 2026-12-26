import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zetrax_finance/core/config/supabase_config.dart';
import 'package:zetrax_finance/core/services/supabase_service.dart';
import 'package:zetrax_finance/core/state/models.dart';
import 'package:zetrax_finance/core/state/zetrax_providers.dart';
import 'package:zetrax_finance/core/theme/zetrax_tokens.dart';
import 'package:zetrax_finance/main.dart';

void main() {
  test('SupabaseConfig and UUID normalization are valid', () {
    expect(SupabaseConfig.url, 'https://heqnundqluiztzplctnu.supabase.co');
    expect(
      SupabaseConfig.restBaseUrl,
      'https://heqnundqluiztzplctnu.supabase.co/rest/v1',
    );
    expect(
      SupabaseConfig.publishableKey,
      startsWith('sb_publishable_'),
    );
    final uuidRe = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(uuidRe.hasMatch(SupabaseService.newUuid()), isTrue);
    expect(uuidRe.hasMatch(SupabaseService.ensureUuid('w_bca')), isTrue);
    expect(
      SupabaseService.ensureUuid('w_bca'),
      SupabaseService.ensureUuid('w_bca'),
    );
  });

  test('SupabaseService JSON mappings match backend API documentation', () {
    const uid = '11111111-1111-4111-8111-111111111111';

    // Wallet: preserves initial_balance, formats #RRGGBB, includes sort_order
    final wallet = SupabaseService.walletFromJson({
      'id': '22222222-2222-4222-8222-222222222222',
      'user_id': uid,
      'name': 'BCA',
      'type': 'bank',
      'icon': '${Icons.account_balance_rounded.codePoint}',
      'color': '#16A34A',
      'initial_balance': 5000000,
      'current_balance': 9850000,
      'currency': 'IDR',
      'is_primary': true,
      'is_archived': false,
      'sort_order': 2,
    });
    expect(wallet.initialBalance, 5000000);
    expect(wallet.balance, 9850000);
    expect(wallet.sortOrder, 2);
    final walletJson =
        SupabaseService.walletToJson(userId: uid, wallet: wallet);
    expect(walletJson['initial_balance'], 5000000);
    expect(walletJson['current_balance'], 9850000);
    expect(walletJson['color'], '#16A34A');
    expect(walletJson['sort_order'], 2);

    // Budget: includes start_date, is_active, alert_80_sent, alert_100_sent
    final budget = SupabaseService.budgetFromJson({
      'id': '33333333-3333-4333-8333-333333333333',
      'category_id': 'c_makanan',
      'amount_limit': 2500000,
      'period': 'monthly',
      'start_date': '2026-12-01',
      'alert_80_sent': true,
      'alert_100_sent': false,
      'is_active': true,
    });
    expect(budget.limitAmount, 2500000);
    expect(budget.alert80Sent, isTrue);
    final budgetJson =
        SupabaseService.budgetToJson(userId: uid, budget: budget);
    expect(budgetJson['start_date'], '2026-12-01');
    expect(budgetJson['is_active'], isTrue);

    // GoalDeposit: uses occurred_at, transaction_id, note
    final dep = SupabaseService.goalDepositFromJson({
      'id': '44444444-4444-4444-8444-444444444444',
      'goal_id': '55555555-5555-4555-8555-555555555555',
      'wallet_id': wallet.id,
      'transaction_id': '66666666-6666-4666-8666-666666666666',
      'type': 'deposit',
      'amount': 500000,
      'note': 'Setoran rutin',
      'occurred_at': '2026-12-26T09:00:00.000Z',
    });
    expect(dep.note, 'Setoran rutin');
    expect(dep.transactionId, '66666666-6666-4666-8666-666666666666');
    final depJson = SupabaseService.goalDepositToJson(
      userId: uid,
      goalId: '55555555-5555-4555-8555-555555555555',
      deposit: dep,
    );
    expect(depJson['occurred_at'], isNotNull);
    expect(depJson['user_id'], uid);
    expect(depJson['note'], 'Setoran rutin');

    // InstallmentPayment: includes user_id, tenor_number, transaction_id
    final payment = SupabaseService.installmentPaymentFromJson({
      'id': '77777777-7777-4777-8777-777777777777',
      'installment_id': '88888888-8888-4888-8888-888888888888',
      'wallet_id': wallet.id,
      'transaction_id': '99999999-9999-4999-8999-999999999999',
      'tenor_number': 4,
      'amount': 1250000,
      'paid_at': '2026-12-20T09:00:00.000Z',
      'note': 'Angsuran 4/12',
    });
    expect(payment.termNumber, 4);
    expect(payment.transactionId, '99999999-9999-4999-8999-999999999999');
    final payJson = SupabaseService.installmentPaymentToJson(
      userId: uid,
      installmentId: '88888888-8888-4888-8888-888888888888',
      payment: payment,
      transactionId: payment.transactionId,
    );
    expect(payJson['user_id'], uid);
    expect(payJson['tenor_number'], 4);
    expect(payJson['transaction_id'], payment.transactionId);

    // Profile settings mapping
    final settings = SupabaseService.settingsFromProfileJson({
      'default_currency': 'USD',
      'locale': 'en',
      'theme': 'dark',
      'accent_color': 'teal',
      'date_format': 'yyyy-MM-dd',
      'first_day_of_week': 'Minggu',
      'financial_month_start_day': 25,
      'reduce_motion': true,
      'hide_balance': true,
      'analytics_enabled': false,
      'notification_preferences': {
        'master': true,
        'dnd_enabled': true,
      },
    });
    expect(settings?.primaryCurrency, 'USD');
    expect(settings?.themeMode, ZetraxThemeMode.dark);
    expect(settings?.accent, ZetraxAccent.teal);
    expect(settings?.financialMonthStartDay, 25);
    expect(settings?.dndEnabled, isTrue);

    // Verified live DB CHECK constraints & enum mappings
    final ewalletJson = SupabaseService.walletToJson(
      userId: uid,
      wallet: Wallet(
        id: 'w_ew',
        name: 'GoPay',
        type: WalletType.ewallet,
        subtitle: 'E-wallet',
        balance: 100000,
        colorValue: 0xFF0D9488,
        iconCodePoint: Icons.wallet_rounded.codePoint,
      ),
    );
    expect(ewalletJson['type'], 'e_wallet');

    final creditJson = SupabaseService.walletToJson(
      userId: uid,
      wallet: Wallet(
        id: 'w_cc',
        name: 'Kartu Kredit',
        type: WalletType.credit,
        subtitle: 'Credit',
        balance: 0,
        colorValue: 0xFF16A34A,
        iconCodePoint: Icons.credit_card_rounded.codePoint,
      ),
    );
    expect(creditJson['type'], 'credit_card');

    final profileJson = SupabaseService.profileToJson(
      userId: uid,
      profile: const UserProfile(
        displayName: 'Demo',
        username: '@demo.zetrax',
        email: 'demo.zetrax@zetrax.app',
        bio: 'bio',
        statusText: 'status',
        avatarPresetIndex: 0,
        bannerPresetIndex: 0,
        chatPrivacy: ChatPrivacyOption.contactsOnly,
        showOnlineStatus: true,
        showReadReceipts: true,
        cardStyle: BalanceCardStyle.gradientGlass,
      ),
      settings: settings,
    );
    expect(profileJson['username'], 'demo_zetrax');
    expect(profileJson['balance_card_style'], 'gradient');
    expect(profileJson['privacy_allow_messages'], 'contacts');
    expect(profileJson['accent_color'], '#0D9488');
    expect(profileJson['first_day_of_week'], 7);

    final cat = SupabaseService.categoryFromJson({
      'id': '4de473dc-ac08-4bc6-a7fc-b7b238ef7a54',
      'user_id': null,
      'name': 'Makan & Minuman',
      'icon': 'utensils',
      'color': '#F97316',
      'type': 'expense',
      'is_default': true,
      'sort_order': 1,
    });
    expect(cat.iconCodePoint, Icons.restaurant_rounded.codePoint);
    expect(cat.isDefault, isTrue);
    expect(cat.isCustom, isFalse);

    final trfJson = SupabaseService.transactionToJson(
      userId: uid,
      tx: TransactionItem(
        id: 'tx_t',
        title: 'Transfer',
        amount: 50000,
        type: TransactionType.transfer,
        categoryId: 'c_ignore',
        walletId: wallet.id,
        toWalletId: wallet.id,
        date: DateTime(2026, 12, 26),
      ),
    );
    expect(trfJson['category_id'], isNull);

    final instJson = SupabaseService.installmentToJson(
      userId: uid,
      item: InstallmentItem(
        id: 'inst_1',
        name: 'HP',
        totalLoan: 1200000,
        totalTerms: 12,
        paidTerms: 1,
        monthlyAmount: 100000,
        dueDate: DateTime(2026, 12, 26),
        walletId: wallet.id,
        status: InstallmentStatus.dueToday,
      ),
    );
    expect(instJson['status'], 'due');

    // Notification payload parsing
    final notif = SupabaseService.notificationFromJson({
      'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      'type': 'chat',
      'title': 'Raka',
      'body': 'Halo',
      'payload': {'route': '/chat/1', 'avatar_initials': 'RK'},
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
    expect(notif.route, '/chat/1');
    expect(notif.avatarInitials, 'RK');
    expect(notif.groupLabel, 'HARI INI');
  });

  testWidgets('Zetrax splash, onboarding, login, and dashboard smoke test',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: ZetraxApp()));

    // Splash screen appears with Zetrax branding
    expect(find.text('zetrax'), findsOneWidget);
    expect(find.text('Uang tertata. Hidup lebih tenang.'), findsOneWidget);

    // Wait for splash auto-navigation (1.2s) to Onboarding
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Lewati'), findsOneWidget);
    await tester.tap(find.text('Lewati'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // Login screen appears
    expect(find.text('SELAMAT DATANG KEMBALI'), findsOneWidget);
    final loginFields = find.byType(TextField);
    await tester.enterText(loginFields.at(0), 'demo@email.com');
    await tester.enterText(loginFields.at(1), 'ZetraxAman123');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Masuk'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 700));

    // Dashboard renders Ringkasan, Total saldo, and summary cards
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Total saldo'), findsOneWidget);
    expect(find.text('INSIGHT ZETRAX AI'), findsOneWidget);

    // Toggle hide balance
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Rp ••••••••'), findsWidgets);

    // Scroll through Beranda to verify charts, goals, installment, and transactions render
    final dashScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Tren saldo'), 220, scrollable: dashScroll);
    expect(find.text('Tren saldo'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pengeluaran per kategori'), 220, scrollable: dashScroll);
    expect(find.text('Pengeluaran per kategori'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Kopi Kenangan'), 220, scrollable: dashScroll);
    expect(find.text('Kopi Kenangan'), findsOneWidget);

    // Switch to Transaksi tab
    await tester.tap(find.text('Transaksi'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Cari transaksi'), findsOneWidget);

    // Switch to Dompet tab
    await tester.tap(find.text('Dompet'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Dompet & Target'), findsOneWidget);

    // Switch to Lainnya tab
    await tester.tap(find.text('Lainnya'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Asisten AI'), findsOneWidget);
  });

  testWidgets('Adding manual transaction updates wallet and total balance',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(authProvider.notifier).loginSuccess();
    final initialTotal = container.read(totalBalanceProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ZetraxApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Ringkasan'), findsOneWidget);

    // Tap floating (+) FAB -> AddTransactionSheet -> Manual
    await tester.tap(find.byTooltip('Tambah transaksi'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Mulai dari cara yang paling nyaman.'), findsOneWidget);

    await tester.ensureVisible(find.text('Manual').last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Manual').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tambah transaksi'), findsOneWidget);
    await tester.tap(find.text('Isi contoh'));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.ensureVisible(find.text('Simpan transaksi'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Simpan transaksi'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(container.read(totalBalanceProvider), initialTotal - 45000);
  });
}

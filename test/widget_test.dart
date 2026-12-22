import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zetrax_finance/core/config/supabase_config.dart';
import 'package:zetrax_finance/core/services/supabase_service.dart';
import 'package:zetrax_finance/core/state/zetrax_providers.dart';
import 'package:zetrax_finance/main.dart';

void main() {
  test('SupabaseConfig and UUID normalization are valid', () {
    expect(SupabaseConfig.url, 'https://heqnundqluiztzplctnu.supabase.co');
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/state/models.dart';
import '../core/widgets/app_shell.dart';
import '../features/access/auth_screens.dart';
import '../features/access/onboarding_screen.dart';
import '../features/access/splash_screen.dart';
import '../features/account/profile_screen.dart';
import '../features/account/settings_screen.dart';
import '../features/assistant/ai_assistant_screen.dart';
import '../features/capture/receipt_scanner_screen.dart';
import '../features/capture/voice_transaction_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/more/more_hub_screen.dart';
import '../features/plan/plan_hub_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/social/chat_room_screen.dart';
import '../features/social/conversations_screen.dart';
import '../features/social/notifications_screen.dart';
import '../features/transactions/transaction_detail_screen.dart';
import '../features/transactions/transaction_form_screen.dart';
import '../features/transactions/transactions_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? 'signup';
          final email =
              state.uri.queryParameters['email'] ?? 'alya@email.com';
          return OtpVerificationScreen(mode: mode, email: email);
        },
      ),
      GoRoute(
        path: '/new-password',
        builder: (context, state) => const NewPasswordScreen(),
      ),
      GoRoute(
        path: '/biometric-lock',
        builder: (context, state) => const BiometricLockScreen(),
      ),
      GoRoute(
        path: '/initial-setup',
        builder: (context, state) => const InitialSetupScreen(),
      ),

      // Main 4-branch App Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ZetraxAppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/plan',
                builder: (context, state) {
                  final tab = int.tryParse(
                          state.uri.queryParameters['tab'] ?? '0') ??
                      0;
                  return PlanHubScreen(initialTab: tab);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreHubScreen(),
              ),
            ],
          ),
        ],
      ),

      // Standalone modal/detail routes pushed over the shell
      GoRoute(
        path: '/add-transaction',
        builder: (context, state) {
          final qp = state.uri.queryParameters;
          final sourceStr = qp['source'];
          final source = switch (sourceStr) {
            'voice' => TransactionSource.voice,
            'scan' => TransactionSource.scan,
            _ => TransactionSource.manual,
          };
          return TransactionFormScreen(
            prefillTitle: qp['title'],
            prefillAmount: int.tryParse(qp['amount'] ?? ''),
            prefillCategoryId: qp['cat'],
            prefillWalletId: qp['wallet'],
            prefillReceiptLabel: qp['receipt'],
            source: source,
          );
        },
      ),
      GoRoute(
        path: '/edit-transaction/:id',
        builder: (context, state) => TransactionFormScreen(
          editTransactionId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/transaction/:id',
        builder: (context, state) => TransactionDetailScreen(
          transactionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/voice-transaction',
        builder: (context, state) => const VoiceTransactionScreen(),
      ),
      GoRoute(
        path: '/receipt-scanner',
        builder: (context, state) => const ReceiptScannerScreen(),
      ),
      GoRoute(
        path: '/wallet/:id',
        builder: (context, state) => WalletDetailScreen(
          walletId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/transfer',
        builder: (context, state) => const WalletTransferScreen(),
      ),
      GoRoute(
        path: '/goal/:id',
        builder: (context, state) => GoalDetailScreen(
          goalId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/installment/:id',
        builder: (context, state) => InstallmentDetailScreen(
          installmentId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: '/assistant',
        builder: (context, state) => const AiAssistantScreen(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const ConversationsScreen(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => ChatRoomScreen(
          threadId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

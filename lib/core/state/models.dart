import 'package:flutter/foundation.dart';
import '../theme/zetrax_tokens.dart';

enum ZetraxThemeMode { system, light, dark }

enum WalletType {
  bank('Rekening bank'),
  ewallet('E-wallet'),
  cash('Tunai'),
  credit('Kartu kredit'),
  other('Lainnya');

  const WalletType(this.label);
  final String label;
}

@immutable
class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.subtitle,
    required this.balance,
    required this.colorValue,
    required this.iconCodePoint,
    this.isPrimary = false,
    this.archived = false,
    this.currency = 'IDR',
  });

  final String id;
  final String name;
  final WalletType type;
  final String subtitle;
  final int balance;
  final int colorValue;
  final int iconCodePoint;
  final bool isPrimary;
  final bool archived;
  final String currency;

  Wallet copyWith({
    String? name,
    WalletType? type,
    String? subtitle,
    int? balance,
    int? colorValue,
    int? iconCodePoint,
    bool? isPrimary,
    bool? archived,
    String? currency,
  }) {
    return Wallet(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      subtitle: subtitle ?? this.subtitle,
      balance: balance ?? this.balance,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      isPrimary: isPrimary ?? this.isPrimary,
      archived: archived ?? this.archived,
      currency: currency ?? this.currency,
    );
  }
}

enum TransactionType { income, expense, transfer }

enum TransactionSource { manual, voice, scan, installment }

@immutable
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.type,
    required this.colorValue,
    required this.iconCodePoint,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final TransactionType type;
  final int colorValue;
  final int iconCodePoint;
  final bool isCustom;
}

@immutable
class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.date,
    this.toWalletId,
    this.adminFee = 0,
    this.note = '',
    this.tags = const [],
    this.receiptLabel,
    this.source = TransactionSource.manual,
    this.recurringPeriod,
  });

  final String id;
  final String title;
  final int amount;
  final TransactionType type;
  final String categoryId;
  final String walletId;
  final String? toWalletId;
  final int adminFee;
  final DateTime date;
  final String note;
  final List<String> tags;
  final String? receiptLabel;
  final TransactionSource source;
  final String? recurringPeriod;

  TransactionItem copyWith({
    String? title,
    int? amount,
    TransactionType? type,
    String? categoryId,
    String? walletId,
    String? toWalletId,
    int? adminFee,
    DateTime? date,
    String? note,
    List<String>? tags,
    String? receiptLabel,
    TransactionSource? source,
    String? recurringPeriod,
  }) {
    return TransactionItem(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      toWalletId: toWalletId ?? this.toWalletId,
      adminFee: adminFee ?? this.adminFee,
      date: date ?? this.date,
      note: note ?? this.note,
      tags: tags ?? this.tags,
      receiptLabel: receiptLabel ?? this.receiptLabel,
      source: source ?? this.source,
      recurringPeriod: recurringPeriod ?? this.recurringPeriod,
    );
  }
}

@immutable
class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.categoryId,
    required this.limitAmount,
  });

  final String id;
  final String categoryId;
  final int limitAmount;
}

@immutable
class GoalDeposit {
  const GoalDeposit({
    required this.id,
    required this.amount,
    required this.date,
    required this.walletId,
    this.isWithdrawal = false,
  });

  final String id;
  final int amount;
  final DateTime date;
  final String walletId;
  final bool isWithdrawal;
}

@immutable
class SavingGoal {
  const SavingGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.sourceWalletId,
    this.deadline,
    this.reminderLabel = 'Mingguan',
    this.deposits = const [],
  });

  final String id;
  final String name;
  final int targetAmount;
  final int savedAmount;
  final String sourceWalletId;
  final DateTime? deadline;
  final String reminderLabel;
  final List<GoalDeposit> deposits;

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  int get percent => (progress * 100).round();

  SavingGoal copyWith({
    String? name,
    int? targetAmount,
    int? savedAmount,
    String? sourceWalletId,
    DateTime? deadline,
    String? reminderLabel,
    List<GoalDeposit>? deposits,
  }) {
    return SavingGoal(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      sourceWalletId: sourceWalletId ?? this.sourceWalletId,
      deadline: deadline ?? this.deadline,
      reminderLabel: reminderLabel ?? this.reminderLabel,
      deposits: deposits ?? this.deposits,
    );
  }
}

enum InstallmentStatus {
  active('Aktif'),
  dueToday('Jatuh tempo'),
  overdue('Terlambat'),
  paidOff('Lunas');

  const InstallmentStatus(this.label);
  final String label;
}

@immutable
class InstallmentPayment {
  const InstallmentPayment({
    required this.id,
    required this.termNumber,
    required this.amount,
    required this.date,
    required this.walletId,
  });

  final String id;
  final int termNumber;
  final int amount;
  final DateTime date;
  final String walletId;
}

@immutable
class InstallmentItem {
  const InstallmentItem({
    required this.id,
    required this.name,
    required this.totalLoan,
    required this.totalTerms,
    required this.paidTerms,
    required this.monthlyAmount,
    required this.dueDate,
    required this.walletId,
    required this.status,
    this.interestRate = 0,
    this.reminders = const ['H-3 · 09.00', 'H-1 · 09.00', 'Hari-H · 09.00'],
    this.payments = const [],
  });

  final String id;
  final String name;
  final int totalLoan;
  final int totalTerms;
  final int paidTerms;
  final int monthlyAmount;
  final DateTime dueDate;
  final String walletId;
  final InstallmentStatus status;
  final double interestRate;
  final List<String> reminders;
  final List<InstallmentPayment> payments;

  int get remainingTerms => (totalTerms - paidTerms).clamp(0, totalTerms);
  int get remainingAmount => remainingTerms * monthlyAmount;

  InstallmentItem copyWith({
    String? name,
    int? totalLoan,
    int? totalTerms,
    int? paidTerms,
    int? monthlyAmount,
    DateTime? dueDate,
    String? walletId,
    InstallmentStatus? status,
    double? interestRate,
    List<String>? reminders,
    List<InstallmentPayment>? payments,
  }) {
    return InstallmentItem(
      id: id,
      name: name ?? this.name,
      totalLoan: totalLoan ?? this.totalLoan,
      totalTerms: totalTerms ?? this.totalTerms,
      paidTerms: paidTerms ?? this.paidTerms,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      dueDate: dueDate ?? this.dueDate,
      walletId: walletId ?? this.walletId,
      status: status ?? this.status,
      interestRate: interestRate ?? this.interestRate,
      reminders: reminders ?? this.reminders,
      payments: payments ?? this.payments,
    );
  }
}

enum NotificationKind { chat, installment, goal, budget, system }

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.groupLabel,
    required this.kind,
    this.unread = true,
    this.route,
    this.avatarInitials,
  });

  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final String groupLabel;
  final NotificationKind kind;
  final bool unread;
  final String? route;
  final String? avatarInitials;

  AppNotification copyWith({bool? unread}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      timeLabel: timeLabel,
      groupLabel: groupLabel,
      kind: kind,
      unread: unread ?? this.unread,
      route: route,
      avatarInitials: avatarInitials,
    );
  }
}

enum MessageDeliveryStatus { pending, sent, delivered, read }

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderMe,
    required this.text,
    required this.timeLabel,
    this.status = MessageDeliveryStatus.read,
    this.replyToText,
    this.sharedSummaryTitle,
    this.sharedSummaryAmount,
  });

  final String id;
  final bool senderMe;
  final String text;
  final String timeLabel;
  final MessageDeliveryStatus status;
  final String? replyToText;
  final String? sharedSummaryTitle;
  final String? sharedSummaryAmount;

  ChatMessage copyWith({MessageDeliveryStatus? status}) {
    return ChatMessage(
      id: id,
      senderMe: senderMe,
      text: text,
      timeLabel: timeLabel,
      status: status ?? this.status,
      replyToText: replyToText,
      sharedSummaryTitle: sharedSummaryTitle,
      sharedSummaryAmount: sharedSummaryAmount,
    );
  }
}

@immutable
class ChatThread {
  const ChatThread({
    required this.id,
    required this.name,
    required this.username,
    required this.initials,
    required this.avatarColor,
    required this.online,
    required this.lastSeenLabel,
    required this.unreadCount,
    required this.muted,
    required this.blocked,
    required this.messages,
  });

  final String id;
  final String name;
  final String username;
  final String initials;
  final int avatarColor;
  final bool online;
  final String lastSeenLabel;
  final int unreadCount;
  final bool muted;
  final bool blocked;
  final List<ChatMessage> messages;

  ChatThread copyWith({
    int? unreadCount,
    bool? muted,
    bool? blocked,
    List<ChatMessage>? messages,
  }) {
    return ChatThread(
      id: id,
      name: name,
      username: username,
      initials: initials,
      avatarColor: avatarColor,
      online: online,
      lastSeenLabel: lastSeenLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      muted: muted ?? this.muted,
      blocked: blocked ?? this.blocked,
      messages: messages ?? this.messages,
    );
  }
}

@immutable
class AiChartBar {
  const AiChartBar(this.label, this.percent);
  final String label;
  final int percent;
}

@immutable
class AiMessage {
  const AiMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    this.footerMeta,
    this.chartTitle,
    this.chartBars = const [],
    this.isOutOfScope = false,
  });

  final String id;
  final bool fromUser;
  final String text;
  final String? footerMeta;
  final String? chartTitle;
  final List<AiChartBar> chartBars;
  final bool isOutOfScope;
}

enum ChatPrivacyOption { everyone, contactsOnly, nobody }

@immutable
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.username,
    required this.email,
    required this.bio,
    required this.statusText,
    required this.avatarPresetIndex,
    required this.bannerPresetIndex,
    required this.chatPrivacy,
    required this.showOnlineStatus,
    required this.showReadReceipts,
    required this.cardStyle,
  });

  final String displayName;
  final String username;
  final String email;
  final String bio;
  final String statusText;
  final int avatarPresetIndex;
  final int bannerPresetIndex;
  final ChatPrivacyOption chatPrivacy;
  final bool showOnlineStatus;
  final bool showReadReceipts;
  final BalanceCardStyle cardStyle;

  UserProfile copyWith({
    String? displayName,
    String? username,
    String? email,
    String? bio,
    String? statusText,
    int? avatarPresetIndex,
    int? bannerPresetIndex,
    ChatPrivacyOption? chatPrivacy,
    bool? showOnlineStatus,
    bool? showReadReceipts,
    BalanceCardStyle? cardStyle,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      statusText: statusText ?? this.statusText,
      avatarPresetIndex: avatarPresetIndex ?? this.avatarPresetIndex,
      bannerPresetIndex: bannerPresetIndex ?? this.bannerPresetIndex,
      chatPrivacy: chatPrivacy ?? this.chatPrivacy,
      showOnlineStatus: showOnlineStatus ?? this.showOnlineStatus,
      showReadReceipts: showReadReceipts ?? this.showReadReceipts,
      cardStyle: cardStyle ?? this.cardStyle,
    );
  }
}

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ZetraxThemeMode.system,
    this.accent = ZetraxAccent.emerald,
    this.reduceMotion = false,
    this.reduceTransparency = false,
    this.textScale = 1.0,
    this.languageCode = 'id',
    this.primaryCurrency = 'IDR',
    this.dateFormat = 'dd MMM yyyy',
    this.firstDayOfWeek = 'Senin',
    this.financialMonthStartDay = 1,
    this.hideBalance = false,
    this.biometricEnabled = true,
    this.pinEnabled = false,
    this.hideInAppSwitcher = true,
    this.notifMaster = true,
    this.notifInstallments = true,
    this.notifGoals = true,
    this.notifBudgets = true,
    this.notifChat = true,
    this.notifWeeklySummary = true,
    this.dndEnabled = false,
    this.analyticsEnabled = true,
  });

  final ZetraxThemeMode themeMode;
  final ZetraxAccent accent;
  final bool reduceMotion;
  final bool reduceTransparency;
  final double textScale;
  final String languageCode;
  final String primaryCurrency;
  final String dateFormat;
  final String firstDayOfWeek;
  final int financialMonthStartDay;
  final bool hideBalance;
  final bool biometricEnabled;
  final bool pinEnabled;
  final bool hideInAppSwitcher;
  final bool notifMaster;
  final bool notifInstallments;
  final bool notifGoals;
  final bool notifBudgets;
  final bool notifChat;
  final bool notifWeeklySummary;
  final bool dndEnabled;
  final bool analyticsEnabled;

  AppSettings copyWith({
    ZetraxThemeMode? themeMode,
    ZetraxAccent? accent,
    bool? reduceMotion,
    bool? reduceTransparency,
    double? textScale,
    String? languageCode,
    String? primaryCurrency,
    String? dateFormat,
    String? firstDayOfWeek,
    int? financialMonthStartDay,
    bool? hideBalance,
    bool? biometricEnabled,
    bool? pinEnabled,
    bool? hideInAppSwitcher,
    bool? notifMaster,
    bool? notifInstallments,
    bool? notifGoals,
    bool? notifBudgets,
    bool? notifChat,
    bool? notifWeeklySummary,
    bool? dndEnabled,
    bool? analyticsEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accent: accent ?? this.accent,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      reduceTransparency: reduceTransparency ?? this.reduceTransparency,
      textScale: textScale ?? this.textScale,
      languageCode: languageCode ?? this.languageCode,
      primaryCurrency: primaryCurrency ?? this.primaryCurrency,
      dateFormat: dateFormat ?? this.dateFormat,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      financialMonthStartDay:
          financialMonthStartDay ?? this.financialMonthStartDay,
      hideBalance: hideBalance ?? this.hideBalance,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      hideInAppSwitcher: hideInAppSwitcher ?? this.hideInAppSwitcher,
      notifMaster: notifMaster ?? this.notifMaster,
      notifInstallments: notifInstallments ?? this.notifInstallments,
      notifGoals: notifGoals ?? this.notifGoals,
      notifBudgets: notifBudgets ?? this.notifBudgets,
      notifChat: notifChat ?? this.notifChat,
      notifWeeklySummary: notifWeeklySummary ?? this.notifWeeklySummary,
      dndEnabled: dndEnabled ?? this.dndEnabled,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
    );
  }
}

import 'dart:ui';
import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as fl_mat;
import 'package:flutter_localizations/flutter_localizations.dart' as fl_loc;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'app/router.dart';
import 'core/services/supabase_service.dart';
import 'core/state/models.dart';
import 'core/state/zetrax_providers.dart';
import 'core/theme/zetrax_theme.dart';
import 'core/theme/zetrax_tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.init();
  runApp(const ProviderScope(child: ZetraxApp()));
}

class ZetraxApp extends ConsumerWidget {
  const ZetraxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final settings = ref.watch(settingsProvider);

    final platformThemeMode = switch (settings.themeMode) {
      ZetraxThemeMode.system => ThemeMode.system,
      ZetraxThemeMode.light => ThemeMode.light,
      ZetraxThemeMode.dark => ThemeMode.dark,
    };

    return AdaptiveApp.router(
      title: 'Zetrax',
      routerConfig: router,
      themeMode: platformThemeMode,
      materialLightTheme: ZetraxTheme.materialLight(settings.accent),
      materialDarkTheme: ZetraxTheme.materialDark(settings.accent),
      cupertinoLightTheme: ZetraxTheme.cupertinoLight(settings.accent),
      cupertinoDarkTheme: ZetraxTheme.cupertinoDark(settings.accent),
      locale: Locale(settings.languageCode),
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
        ...fl_loc.GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const [
        Locale('id'),
        Locale('en'),
      ],
      builder: (context, child) {
        final platformBrightness = MediaQuery.platformBrightnessOf(context);
        final isDark = switch (settings.themeMode) {
          ZetraxThemeMode.dark => true,
          ZetraxThemeMode.light => false,
          ZetraxThemeMode.system => platformBrightness == Brightness.dark,
        };
        final zc = isDark
            ? ZetraxColors.dark(settings.accent)
            : ZetraxColors.light(settings.accent);

        Widget content = fl_mat.ScaffoldMessenger(
          child: ZetraxColorsScope(
            colors: zc,
            child: child ?? const SizedBox.shrink(),
          ),
        );

        if (kIsWeb) {
          content = _MobileWebViewport(zc: zc, child: content);
        }

        return content;
      },
      material: (context, platform) => const MaterialAppData(
        debugShowCheckedModeBanner: false,
      ),
      cupertino: (context, platform) => const CupertinoAppData(
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

/// Keeps the 393×852 mobile phone UI and interactions when opened in a desktop
/// web browser, while still filling edge-to-edge on actual mobile browsers.
class _MobileWebViewport extends StatelessWidget {
  const _MobileWebViewport({
    required this.zc,
    required this.child,
  });

  final ZetraxColors zc;
  final Widget child;

  static const _phoneSize = Size(393, 852);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scrollableChild = ScrollConfiguration(
      behavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
        },
      ),
      child: child,
    );

    if (media.size.width <= 460) {
      return scrollableChild;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [zc.gradientTop, zc.background, zc.gradientMid],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Container(
              width: _phoneSize.width,
              height: _phoneSize.height,
              decoration: BoxDecoration(
                color: zc.background,
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: zc.border, width: 6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: zc.isDark ? 0.55 : 0.16,
                    ),
                    blurRadius: 42,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: MediaQuery(
                  data: media.copyWith(
                    size: _phoneSize,
                    padding: const EdgeInsets.only(top: 12, bottom: 14),
                    viewPadding: const EdgeInsets.only(top: 12, bottom: 14),
                  ),
                  child: scrollableChild,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

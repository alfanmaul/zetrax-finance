import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../state/zetrax_providers.dart';
import '../theme/zetrax_tokens.dart';
import 'animated_mint_backdrop.dart';
import 'zetrax_glass.dart';
import '../../features/transactions/add_transaction_sheet.dart';

/// Shared scroll-visibility notifier so child scroll views can softly hide the
/// floating (+) FAB while scrolling down, matching PRD 5.3 / 6.16.
class FabVisibilityScope extends InheritedNotifier<ValueNotifier<bool>> {
  const FabVisibilityScope({
    super.key,
    required ValueNotifier<bool> notifier,
    required super.child,
  }) : super(notifier: notifier);

  static ValueNotifier<bool>? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<FabVisibilityScope>()
        ?.notifier;
  }
}

class ZetraxAppShell extends ConsumerStatefulWidget {
  const ZetraxAppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<ZetraxAppShell> createState() => _ZetraxAppShellState();
}

class _ZetraxAppShellState extends ConsumerState<ZetraxAppShell> {
  final ValueNotifier<bool> _fabVisible = ValueNotifier<bool>(true);

  @override
  void dispose() {
    _fabVisible.dispose();
    super.dispose();
  }

  void _onSelectTab(int index) {
    HapticFeedback.selectionClick();
    _fabVisible.value = true;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification is UserScrollNotification) {
      if (notification.direction == ScrollDirection.reverse && _fabVisible.value) {
        _fabVisible.value = false;
      } else if (notification.direction == ScrollDirection.forward &&
          !_fabVisible.value) {
        _fabVisible.value = true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final settings = ref.watch(settingsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final currentIndex = widget.navigationShell.currentIndex;

    // FAB shows on Beranda (0), Transaksi (1), Dompet & Target (2); hidden on
    // Lainnya (3) or when keyboard is open (PRD 5.3).
    final showFabOnTab = currentIndex <= 2 && bottomInset == 0;
    final isExpanded = width >= 840;
    final isMedium = width >= 600 && width < 840;

    return Scaffold(
      backgroundColor: zc.background,
      extendBody: true,
      body: AnimatedMintBackdrop(
        reduceMotion: settings.reduceMotion,
        child: FabVisibilityScope(
          notifier: _fabVisible,
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScroll,
            child: isExpanded
                ? Row(
                    children: [
                      _ExpandedRail(
                        selectedIndex: currentIndex,
                        onSelect: _onSelectTab,
                        onAdd: () => showAddTransactionSheet(context),
                      ),
                      Expanded(
                        child: widget.navigationShell,
                      ),
                    ],
                  )
                : Stack(
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isMedium ? 640 : double.infinity,
                          ),
                          child: widget.navigationShell,
                        ),
                      ),
                      // Floating Liquid-Glass 4-destination bottom bar
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: (safeBottom > 0 ? safeBottom : 12) + 8,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isMedium ? 520 : width - 32,
                            ),
                            child: _FloatingBottomBar(
                              selectedIndex: currentIndex,
                              onSelect: _onSelectTab,
                              reduceTransparency: settings.reduceTransparency,
                            ),
                          ),
                        ),
                      ),
                      // Floating (+) native button above tab bar on bottom-right (PRD v1.1)
                      if (showFabOnTab)
                        Positioned(
                          right: 20,
                          bottom: (safeBottom > 0 ? safeBottom : 12) + 8 + 76 + 16,
                          child: ValueListenableBuilder<bool>(
                            valueListenable: _fabVisible,
                            builder: (context, visible, child) {
                              return AnimatedSlide(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                offset: visible
                                    ? Offset.zero
                                    : const Offset(0, 1.5),
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 180),
                                  opacity: visible ? 1 : 0,
                                  child: child,
                                ),
                              );
                            },
                            child: Semantics(
                              label: 'Tambah transaksi',
                              button: true,
                              child: SizedBox(
                                width: 60,
                                height: 60,
                                child: AdaptiveFloatingActionButton(
                                  heroTag: 'zetrax_main_fab',
                                  backgroundColor: zc.primary,
                                  foregroundColor: zc.onPrimary,
                                  elevation: 8,
                                  tooltip: 'Tambah transaksi',
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    showAddTransactionSheet(context);
                                  },
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 30,
                                    color: zc.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _FloatingBottomBar extends StatelessWidget {
  const _FloatingBottomBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.reduceTransparency,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool reduceTransparency;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.swap_horiz_rounded, Icons.swap_horiz_rounded, 'Transaksi'),
    (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, 'Dompet'),
    (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Lainnya'),
  ];

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return ZetraxGlassSurface(
      borderRadius: BorderRadius.circular(ZetraxRadius.sheet),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      reduceTransparency: reduceTransparency,
      child: SizedBox(
        height: 60,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / _items.length;
            return Stack(
              children: [
                // Liquid sliding pill indicator behind selected tab
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  left: itemWidth * selectedIndex + (itemWidth - 56) / 2,
                  top: 2,
                  child: Container(
                    width: 56,
                    height: 32,
                    decoration: BoxDecoration(
                      color: zc.tint,
                      borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(_items.length, (i) {
                    final selected = i == selectedIndex;
                    final (icon, selectedIcon, label) = _items[i];
                    return Expanded(
                      child: InkWell(
                        onTap: () => onSelect(i),
                        borderRadius: BorderRadius.circular(ZetraxRadius.button),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 32,
                              child: Icon(
                                selected ? selectedIcon : icon,
                                size: 22,
                                color: selected ? zc.primaryText : zc.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                height: 15 / 12,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: selected ? zc.primaryText : zc.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExpandedRail extends StatelessWidget {
  const _ExpandedRail({
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Container(
      width: 96,
      decoration: BoxDecoration(
        color: zc.surface.withValues(alpha: 0.88),
        border: Border(right: BorderSide(color: zc.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            FloatingActionButton(
              heroTag: 'zetrax_rail_fab',
              backgroundColor: zc.primary,
              foregroundColor: zc.onPrimary,
              elevation: 0,
              onPressed: onAdd,
              child: const Icon(Icons.add_rounded, size: 28),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: NavigationRail(
                backgroundColor: Colors.transparent,
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelect,
                indicatorColor: zc.tint,
                labelType: NavigationRailLabelType.all,
                selectedLabelTextStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: zc.primaryText,
                ),
                unselectedLabelTextStyle: TextStyle(
                  fontSize: 12,
                  color: zc.muted,
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: Icon(Icons.home_outlined, color: zc.muted),
                    selectedIcon: Icon(Icons.home_rounded, color: zc.primaryText),
                    label: const Text('Beranda'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.swap_horiz_rounded, color: zc.muted),
                    selectedIcon:
                        Icon(Icons.swap_horiz_rounded, color: zc.primaryText),
                    label: const Text('Transaksi'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.account_balance_wallet_outlined,
                        color: zc.muted),
                    selectedIcon: Icon(Icons.account_balance_wallet_rounded,
                        color: zc.primaryText),
                    label: const Text('Dompet'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.grid_view_outlined, color: zc.muted),
                    selectedIcon:
                        Icon(Icons.grid_view_rounded, color: zc.primaryText),
                    label: const Text('Lainnya'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

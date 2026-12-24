import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_icon.dart';
import '../overlays/snack_bar_format.dart';
import 'bottom_bar_format.dart';
import 'side_bar_format.dart';
import '../../../features/products/presentation/screens/combos_screen.dart';
import '../../../features/products/presentation/screens/inventory_screen.dart';
import '../../../features/sales/presentation/screens/sales_screen.dart';
import '../../../features/settings/presentation/screens/app_tour_screen.dart';
import '../../../features/settings/presentation/screens/settings_screen.dart';

// Shell adaptativo con navegación por deslizamiento sin recargar secciones y salida con doble toque
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final _pageController = PageController();
  int _currentIndex = 0;
  bool _isSidebarCollapsed = false;
  DateTime? _lastBackPressed;

  static const _items = [
    NavItem(label: 'Productos', icon: AppIcons.inventory),
    NavItem(label: 'Combos', icon: AppIcons.layers),
    NavItem(label: 'Jornada', icon: AppIcons.sales),
    NavItem(label: 'Ajustes', icon: AppIcons.settings),
  ];

  static const _screens = [
    InventoryScreen(),
    CombosScreen(),
    SalesScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final seen = await AppTourScreen.hasSeenTour();
      if (!seen && mounted) AppTourScreen.show(context, isFirstLaunch: true);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final isAdjacent = (index - _currentIndex).abs() == 1;
    setState(() => _currentIndex = index);
    if (isAdjacent) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _pageController.jumpToPage(index);
    }
  }

  void _handlePageChanged(int index) {
    if (index == _currentIndex) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _currentIndex = index);
  }

  void _handlePop(bool didPop, Object? result) {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBackPressed == null || now.difference(_lastBackPressed!) > const Duration(seconds: 2)) {
      _lastBackPressed = now;
      SnackBarFormat().show(context, 'Presiona atrás otra vez para salir');
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;

    final tabView = PageView(
      controller: _pageController,
      onPageChanged: _handlePageChanged,
      children: [for (final screen in _screens) _KeepAlivePage(child: screen)],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handlePop,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: !isWide,
        body: isWide
            ? Row(
                children: [
                  SideBarFormat(
                    items: _items,
                    currentIndex: _currentIndex,
                    isCollapsed: _isSidebarCollapsed,
                    onToggleCollapse: () => setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
                    onChanged: _selectTab,
                  ),
                  Expanded(child: tabView),
                ],
              )
            : tabView,
        bottomNavigationBar: isWide
            ? null
            : BottomBarFormat(
                items: _items,
                currentIndex: _currentIndex,
                onChanged: _selectTab,
              ),
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  final Widget child;
  const _KeepAlivePage({required this.child});

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

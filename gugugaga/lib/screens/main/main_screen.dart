import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../home/home_screen.dart';
import '../menu/menu_screen.dart';
import '../notification/notification_screen.dart';
import '../account/account_screen.dart';
import '../branch/branch_selection_screen.dart';
import '../chat/chat_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AuthProvider>(context, listen: false).tryAutoLogin();
    });
    _screens = [
      HomeScreen(
        onCategorySelected: (categoryId) {
          setState(() {
            _currentIndex = 1;
            _screens[1] = MenuScreen(initialCategoryId: categoryId);
          });
        },
        onParentCategorySelected: (parentCategory) {
          setState(() {
            _currentIndex = 1;
            _screens[1] = MenuScreen(initialParentCategory: parentCategory);
          });
        },
        onOpenMenu: () {
          setState(() {
            _currentIndex = 1;
            _screens[1] = MenuScreen(key: UniqueKey());
          });
        },
      ),
      const MenuScreen(),
      const NotificationScreen(),
      const AccountScreen(),
    ];
  }

  static const _destinations = <({IconData icon, IconData selectedIcon, String label})>[
    (icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Trang chủ'),
    (icon: Icons.restaurant_menu_outlined, selectedIcon: Icons.restaurant_menu_rounded, label: 'Thực đơn'),
    (icon: Icons.notifications_outlined, selectedIcon: Icons.notifications_rounded, label: 'Thông báo'),
    (icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: 'Tài khoản'),
  ];

  void _onSelectTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    if (authProvider.selectedBranch == null) {
      return const BranchSelectionScreen();
    }

    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final fab = FloatingActionButton.extended(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ChatScreen()),
        );
      },
      backgroundColor: AppColors.accent,
      foregroundColor: Colors.white,
      elevation: 3,
      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
      label: Text(
        isWide ? 'Trợ lý AI' : 'AI',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (isWide) {
      return Scaffold(
        floatingActionButton: fab,
        body: Row(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(right: BorderSide(color: AppColors.border)),
              ),
              child: NavigationRail(
                selectedIndex: _currentIndex,
                onDestinationSelected: _onSelectTab,
                extended: MediaQuery.sizeOf(context).width >= 1180,
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.primarySoft,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.secondary],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.ramen_dining_rounded, color: Colors.white, size: 22),
                      ),
                      if (MediaQuery.sizeOf(context).width >= 1180) ...[
                        const SizedBox(width: 10),
                        const Text(
                          'GuGuGaGa',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                selectedIconTheme: const IconThemeData(color: AppColors.primary),
                unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
                selectedLabelTextStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                unselectedLabelTextStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                destinations: _destinations
                    .map(
                      (d) => NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                    )
                    .toList(),
              ),
            ),
            Expanded(child: _screens[_currentIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      floatingActionButton: fab,
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onSelectTab,
          height: 68,
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.primarySoft,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: _destinations
              .map(
                (d) => NavigationDestination(
                  icon: Icon(d.icon, color: AppColors.textMuted),
                  selectedIcon: Icon(d.selectedIcon, color: AppColors.primary),
                  label: d.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

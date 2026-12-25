import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../admin/admin_dashboard_page.dart';
import '../admin/admin_evaluations_page.dart';
import '../admin/admin_hotlines_page.dart';
import '../admin/admin_modules_page.dart';
import '../admin/admin_posttest_page.dart';
import '../admin/admin_pretest_page.dart';
import '../admin/admin_ratings_page.dart';
import '../admin/admin_users_page.dart';
import '../education/education_tab.dart';
import '../home/home_tab.dart';
import '../profile/profile_tab.dart';
import 'main_nav_controller.dart';

class _AdminNavGroup {
  final String label;
  final List<_AdminNavDestination> items;

  const _AdminNavGroup({required this.label, required this.items});
}

class _AdminNavDestination {
  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _AdminNavDestination({
    required this.index,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

const List<_AdminNavGroup> _adminNavGroups = [
  _AdminNavGroup(
    label: 'Riset & Evaluasi',
    items: [
      _AdminNavDestination(
        index: 0,
        label: 'Dashboard',
        icon: Icons.analytics_outlined,
        selectedIcon: Icons.analytics_rounded,
      ),
      _AdminNavDestination(
        index: 6,
        label: 'Evaluasi & N-Gain',
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
      ),
    ],
  ),
  _AdminNavGroup(
    label: 'Konten & Asesmen',
    items: [
      _AdminNavDestination(
        index: 4,
        label: 'Modul & Materi',
        icon: Icons.library_books_outlined,
        selectedIcon: Icons.library_books_rounded,
      ),
      _AdminNavDestination(
        index: 1,
        label: 'Kelola Pre-Test',
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
      ),
      _AdminNavDestination(
        index: 2,
        label: 'Kelola Post-Test',
        icon: Icons.quiz_outlined,
        selectedIcon: Icons.quiz_rounded,
      ),
    ],
  ),
  _AdminNavGroup(
    label: 'Pengguna & Layanan',
    items: [
      _AdminNavDestination(
        index: 5,
        label: 'Pengguna',
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
      ),
      _AdminNavDestination(
        index: 7,
        label: 'Rating Aplikasi',
        icon: Icons.star_outline_rounded,
        selectedIcon: Icons.star_rounded,
      ),
      _AdminNavDestination(
        index: 8,
        label: 'Direktori Layanan',
        icon: Icons.local_hospital_outlined,
        selectedIcon: Icons.local_hospital_rounded,
      ),
    ],
  ),
  _AdminNavGroup(
    label: 'Akun',
    items: [
      _AdminNavDestination(
        index: 3,
        label: 'Profil',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ],
  ),
];

class MainNavPage extends StatefulWidget {
  const MainNavPage({super.key});

  @override
  State<MainNavPage> createState() => _MainNavPageState();
}

class _MainNavPageState extends State<MainNavPage> {
  final GlobalKey<ScaffoldState> _adminMobileScaffoldKey =
      GlobalKey<ScaffoldState>();
  final Set<int> _visitedAdminTabs = {0};
  bool? _userCollapsedSidebar;

  MainNavController get controller => Get.find<MainNavController>();

  Widget _navSvgIcon(
    String assetPath, {
    required bool isDark,
    required bool selected,
  }) {
    final stroke = selected
        ? (isDark ? AppTheme.primary900 : Colors.white)
        : (isDark ? AppTheme.textMutedDark : AppTheme.textMutedLight);
    final fill = selected
        ? (isDark
              ? AppTheme.primary900.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.22))
        : (isDark ? AppTheme.elevatedSurfaceDark : const Color(0xFFEAF7FC));

    return SvgPicture.asset(
      assetPath,
      width: 24,
      height: 24,
      colorMapper: _NavIconColorMapper(stroke: stroke, fill: fill),
      excludeFromSemantics: true,
    );
  }

  Widget _buildAdminTab(int index, {VoidCallback? onOpenDrawer}) {
    if (!_visitedAdminTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    return switch (index) {
      0 => AdminDashboardPage(onOpenDrawer: onOpenDrawer),
      1 => AdminPretestPage(onOpenDrawer: onOpenDrawer),
      2 => AdminPosttestPage(onOpenDrawer: onOpenDrawer),
      3 => const ProfileTab(),
      4 => AdminModulesPage(onOpenDrawer: onOpenDrawer),
      5 => AdminUsersPage(onOpenDrawer: onOpenDrawer),
      6 => AdminEvaluationsPage(onOpenDrawer: onOpenDrawer),
      7 => AdminRatingsPage(onOpenDrawer: onOpenDrawer),
      8 => AdminHotlinesPage(onOpenDrawer: onOpenDrawer),
      _ => AdminDashboardPage(onOpenDrawer: onOpenDrawer),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final isAdmin = controller.isAdmin.value;

      if (isAdmin) {
        final activeIndex = controller.currentIndex.value.clamp(0, 8);
        _visitedAdminTabs.add(activeIndex);

        return LayoutBuilder(
          builder: (context, constraints) {
            final useSidebar = constraints.maxWidth >= 720;
            final defaultExpanded = constraints.maxWidth >= 1024;
            final isExpanded = !(_userCollapsedSidebar ?? !defaultExpanded);

            if (useSidebar) {
              return Scaffold(
                body: Row(
                  children: [
                    _AdminSidebar(
                      key: const ValueKey('admin-nav-rail'),
                      selectedIndex: activeIndex,
                      expanded: isExpanded,
                      isDark: isDark,
                      onSelect: controller.changeTab,
                      onToggleExpand: () => setState(() {
                        _userCollapsedSidebar = isExpanded;
                      }),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: isDark
                          ? AppTheme.borderDark
                          : AppTheme.borderLight,
                    ),
                    Expanded(
                      child: IndexedStack(
                        index: activeIndex,
                        children: [
                          for (var i = 0; i < 9; i++) _buildAdminTab(i),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            void openDrawer() =>
                _adminMobileScaffoldKey.currentState?.openDrawer();

            final bottomSelectedIndex = activeIndex <= 3 ? activeIndex : 0;

            return Scaffold(
              key: _adminMobileScaffoldKey,
              drawer: _AdminMobileDrawer(
                selectedIndex: activeIndex,
                isDark: isDark,
                onSelect: (index) {
                  Navigator.of(context).pop();
                  controller.changeTab(index);
                },
              ),
              body: IndexedStack(
                index: activeIndex,
                children: [
                  for (var i = 0; i < 9; i++)
                    _buildAdminTab(i, onOpenDrawer: openDrawer),
                ],
              ),
              bottomNavigationBar: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? AppTheme.borderDark
                          : AppTheme.borderLight,
                      width: 1.0,
                    ),
                  ),
                ),
                child: NavigationBar(
                  key: const ValueKey('admin-bottom-nav'),
                  selectedIndex: bottomSelectedIndex,
                  onDestinationSelected: controller.changeTab,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: isDark
                      ? AppTheme.primary500
                      : AppTheme.primary700,
                  indicatorShape: const StadiumBorder(),
                  height: 68,
                  elevation: 0,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    NavigationDestination(
                      icon: Icon(
                        Icons.analytics_outlined,
                        color: isDark
                            ? AppTheme.textMutedDark
                            : AppTheme.textMutedLight,
                      ),
                      selectedIcon: Icon(
                        Icons.analytics_rounded,
                        color: isDark ? AppTheme.primary900 : Colors.white,
                      ),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      tooltip: 'Kelola Pre-Test',
                      icon: Icon(
                        Icons.assignment_outlined,
                        color: isDark
                            ? AppTheme.textMutedDark
                            : AppTheme.textMutedLight,
                      ),
                      selectedIcon: Icon(
                        Icons.assignment_rounded,
                        color: isDark ? AppTheme.primary900 : Colors.white,
                      ),
                      label: 'Pre-Test',
                    ),
                    NavigationDestination(
                      tooltip: 'Kelola Post-Test',
                      icon: Icon(
                        Icons.quiz_outlined,
                        color: isDark
                            ? AppTheme.textMutedDark
                            : AppTheme.textMutedLight,
                      ),
                      selectedIcon: Icon(
                        Icons.quiz_rounded,
                        color: isDark ? AppTheme.primary900 : Colors.white,
                      ),
                      label: 'Post-Test',
                    ),
                    NavigationDestination(
                      icon: _navSvgIcon(
                        'assets/icon/btn-profile.svg',
                        isDark: isDark,
                        selected: false,
                      ),
                      selectedIcon: _navSvgIcon(
                        'assets/icon/btn-profile.svg',
                        isDark: isDark,
                        selected: true,
                      ),
                      label: 'Profil',
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }

      const studentTabs = [HomeTab(), EducationTab(), ProfileTab()];
      final activeIndex = controller.currentIndex.value.clamp(
        0,
        studentTabs.length - 1,
      );

      return Scaffold(
        body: IndexedStack(index: activeIndex, children: studentTabs),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                width: 1.0,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: activeIndex,
            onDestinationSelected: controller.changeTab,
            backgroundColor: Theme.of(context).colorScheme.surface,
            indicatorColor: isDark ? AppTheme.primary500 : AppTheme.primary700,
            indicatorShape: const StadiumBorder(),
            height: 68,
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              NavigationDestination(
                icon: Icon(
                  Icons.home_outlined,
                  color: isDark
                      ? AppTheme.textMutedDark
                      : AppTheme.textMutedLight,
                ),
                selectedIcon: Icon(
                  Icons.home_rounded,
                  color: isDark ? AppTheme.primary900 : Colors.white,
                ),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: _navSvgIcon(
                  'assets/icon/btn-edukasi.svg',
                  isDark: isDark,
                  selected: false,
                ),
                selectedIcon: _navSvgIcon(
                  'assets/icon/btn-edukasi.svg',
                  isDark: isDark,
                  selected: true,
                ),
                label: 'Edukasi',
              ),
              NavigationDestination(
                icon: _navSvgIcon(
                  'assets/icon/btn-profile.svg',
                  isDark: isDark,
                  selected: false,
                ),
                selectedIcon: _navSvgIcon(
                  'assets/icon/btn-profile.svg',
                  isDark: isDark,
                  selected: true,
                ),
                label: 'Profil',
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar({
    super.key,
    required this.selectedIndex,
    required this.expanded,
    required this.isDark,
    required this.onSelect,
    required this.onToggleExpand,
  });

  final int selectedIndex;
  final bool expanded;
  final bool isDark;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleExpand;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final headingColor = isDark ? AppTheme.primary200 : AppTheme.primary900;
    final groupLabelColor = isDark
        ? AppTheme.textMutedDark
        : AppTheme.textMutedLight;
    final activeBg = isDark ? AppTheme.primary500 : AppTheme.primary700;
    final activeFg = isDark ? AppTheme.primary900 : Colors.white;
    final inactiveFg = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedContainer(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: expanded ? 252 : 80,
      color: surface,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                expanded ? 16 : 8,
                14,
                expanded ? 8 : 8,
                10,
              ),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.center,
                children: [
                  if (expanded)
                    Expanded(
                      child: Text(
                        'SIKERA Admin',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: headingColor,
                        ),
                      ),
                    ),
                  Semantics(
                    button: true,
                    toggled: expanded,
                    label: expanded ? 'Ciutkan navigasi' : 'Luaskan navigasi',
                    child: IconButton(
                      key: const ValueKey('admin-sidebar-toggle-btn'),
                      tooltip: expanded
                          ? 'Ciutkan navigasi'
                          : 'Luaskan navigasi',
                      onPressed: onToggleExpand,
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      icon: Icon(
                        expanded
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        color: headingColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                children: [
                  for (var g = 0; g < _adminNavGroups.length; g++) ...[
                    if (g > 0) ...[
                      const SizedBox(height: 8),
                      if (!expanded)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Divider(height: 1, color: border),
                        ),
                    ],
                    if (expanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                        child: Text(
                          _adminNavGroups[g].label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: groupLabelColor,
                          ),
                        ),
                      ),
                    for (final item in _adminNavGroups[g].items) ...[
                      _buildNavItem(
                        item: item,
                        selected: item.index == selectedIndex,
                        expanded: expanded,
                        activeBg: activeBg,
                        activeFg: activeFg,
                        inactiveFg: inactiveFg,
                      ),
                      const SizedBox(height: 4),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required _AdminNavDestination item,
    required bool selected,
    required bool expanded,
    required Color activeBg,
    required Color activeFg,
    required Color inactiveFg,
  }) {
    final content = Material(
      color: selected ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('admin-sidebar-item-${item.index}'),
        onTap: () => onSelect(item.index),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: EdgeInsets.symmetric(
            horizontal: expanded ? 12 : 0,
            vertical: 10,
          ),
          alignment: expanded ? Alignment.centerLeft : Alignment.center,
          child: expanded
              ? Row(
                  children: [
                    Icon(
                      selected ? item.selectedIcon : item.icon,
                      size: 20,
                      color: selected ? activeFg : inactiveFg,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected ? activeFg : inactiveFg,
                        ),
                      ),
                    ),
                  ],
                )
              : Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: selected ? activeFg : inactiveFg,
                ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: expanded ? content : Tooltip(message: item.label, child: content),
    );
  }
}

class _AdminMobileDrawer extends StatelessWidget {
  const _AdminMobileDrawer({
    required this.selectedIndex,
    required this.isDark,
    required this.onSelect,
  });

  final int selectedIndex;
  final bool isDark;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final headingColor = isDark ? AppTheme.primary200 : AppTheme.primary900;
    final groupLabelColor = isDark
        ? AppTheme.textMutedDark
        : AppTheme.textMutedLight;
    final activeBg = isDark ? AppTheme.primary500 : AppTheme.primary700;
    final activeFg = isDark ? AppTheme.primary900 : Colors.white;
    final inactiveFg = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Drawer(
      key: const ValueKey('admin-mobile-drawer'),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SIKERA Admin',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Panel Pengelolaan Riset & Konten',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: groupLabelColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup menu',
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                children: [
                  for (var g = 0; g < _adminNavGroups.length; g++) ...[
                    if (g > 0) const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
                      child: Text(
                        _adminNavGroups[g].label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: groupLabelColor,
                        ),
                      ),
                    ),
                    for (final item in _adminNavGroups[g].items) ...[
                      Material(
                        color: item.index == selectedIndex
                            ? activeBg
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: ValueKey('admin-drawer-item-${item.index}'),
                          onTap: () => onSelect(item.index),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.index == selectedIndex
                                      ? item.selectedIcon
                                      : item.icon,
                                  size: 20,
                                  color: item.index == selectedIndex
                                      ? activeFg
                                      : inactiveFg,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: item.index == selectedIndex
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: item.index == selectedIndex
                                          ? activeFg
                                          : inactiveFg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIconColorMapper extends ColorMapper {
  const _NavIconColorMapper({required this.stroke, required this.fill});

  final Color stroke;
  final Color fill;

  static const _sourceStroke = Color(0xFF75618F);
  static const _sourceFill = Color(0xFFF0EAFB);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (color == _sourceFill) return fill;
    if (color == _sourceStroke) return stroke;
    return color;
  }
}

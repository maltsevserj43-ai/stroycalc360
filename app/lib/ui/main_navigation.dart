import 'package:flutter/material.dart';
import '../storage.dart';
import '../utils.dart';
import 'calculators_list_screen.dart';
import 'materials_screen.dart';
import 'projects_screen.dart';
import 'settings_screen.dart';
import 'works_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  int _projectsCount = 0;
  int _daysLeft = 30;

  final GlobalKey<NavigatorState> _projectsNavigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _calcNavigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _materialsNavigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _worksNavigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _loadProjectsCount();
    _loadBetaStatus();
    Storage.checkAndMigrate();
  }

  Future<void> _loadProjectsCount() async {
    final p = await Storage.getProjects();
    if (mounted) setState(() => _projectsCount = p.length);
  }

  Future<void> _loadBetaStatus() async {
    await Storage.initInstallDate();
    final passed = await Storage.getDaysPassed();
    if (mounted) setState(() => _daysLeft = 30 - passed);
  }

  GlobalKey<NavigatorState>? _keyForIndex(int index) {
    switch (index) {
      case 0: return _projectsNavigatorKey;
      case 1: return _calcNavigatorKey;
      case 2: return _materialsNavigatorKey;
      case 3: return _worksNavigatorKey;
      default: return null;
    }
  }

  void _onTabSelected(int index) {
    final alreadyActive = _currentIndex == index;
    setState(() => _currentIndex = index);
    if (alreadyActive) {
      _keyForIndex(index)?.currentState?.popUntil((route) => route.isFirst);
      if (index == 0) _loadProjectsCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isBeta = _daysLeft > 0;
    final MaterialColor bannerColor = isBeta ? Colors.orange : Colors.red;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        final key = _keyForIndex(_currentIndex);
        if (key != null) {
          if (await key.currentState?.maybePop() ?? false) return;
        }
        if (_currentIndex != 0) setState(() => _currentIndex = 0);
      },
      child: Scaffold(
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: adaptTint(context, bannerColor),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                  child: Text(
                    isBeta
                        ? 'Бета-версия! Бесплатный доступ: осталось $_daysLeft дн.'
                        : 'Бета-тест завершен. Спасибо за участие!',
                    style: TextStyle(
                      color: adaptOnTint(context, bannerColor),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  Navigator(
                    key: _projectsNavigatorKey,
                    onGenerateRoute: (settings) => MaterialPageRoute(
                      builder: (_) => ProjectsScreen(onUpdate: _loadProjectsCount),
                    ),
                  ),
                  Navigator(
                    key: _calcNavigatorKey,
                    onGenerateRoute: (settings) => MaterialPageRoute(
                      builder: (_) => const CalculatorsListScreen(),
                    ),
                  ),
                  Navigator(
                    key: _materialsNavigatorKey,
                    onGenerateRoute: (settings) => MaterialPageRoute(
                      builder: (_) => const MaterialsScreen(),
                    ),
                  ),
                  Navigator(
                    key: _worksNavigatorKey,
                    onGenerateRoute: (settings) => MaterialPageRoute(
                      builder: (_) => WorksScreen(),
                    ),
                  ),
                  const SettingsScreen(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          destinations: [
            NavigationDestination(
              icon: Badge(
                label: Text('$_projectsCount'),
                isLabelVisible: _projectsCount > 0,
                child: const Icon(Icons.folder_outlined),
              ),
              selectedIcon: const Icon(Icons.folder),
              label: 'Проекты',
            ),
            const NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'Расчет',
            ),
            const NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Материалы',
            ),
            const NavigationDestination(
              icon: Icon(Icons.handyman_outlined),
              selectedIcon: Icon(Icons.handyman),
              label: 'Работы',
            ),
            const NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Настройки',
            ),
          ],
        ),
      ),
    );
  }
}
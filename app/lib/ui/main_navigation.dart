import 'package:flutter/material.dart';
import 'projects_screen.dart';
import 'calculators_list_screen.dart';
import 'materials_screen.dart';
import '../storage.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  int _projectsCount = 0;
  final GlobalKey<NavigatorState> _projectsNavigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _loadProjectsCount();
  }

  Future<void> _loadProjectsCount() async {
    final p = await Storage.getProjects();
    if (mounted) setState(() { _projectsCount = p.length; });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (_currentIndex == 0) {
          if (await _projectsNavigatorKey.currentState!.maybePop()) return;
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            Navigator(
              key: _projectsNavigatorKey,
              onGenerateRoute: (settings) {
                return MaterialPageRoute(
                  builder: (context) => ProjectsScreen(onUpdate: _loadProjectsCount),
                );
              },
            ),
            const CalculatorsListScreen(),
            const MaterialsScreen(),
            const Center(child: Text('Настройки в разработке')),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
            if (index == 0) _loadProjectsCount();
          },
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
            const NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'Расчет'),
            const NavigationDestination(icon: Icon(Icons.construction_outlined), selectedIcon: Icon(Icons.construction), label: 'Материалы'),
            const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Настройки'),
          ],
        ),
      ),
    );
  }
}
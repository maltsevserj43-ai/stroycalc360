import 'package:flutter/material.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'paint_screen.dart';
import 'rectangle_screen.dart';
import 'circle_screen.dart';
import 'projects_screen.dart';
import 'materials_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = [
    const ProjectsScreen(),
    const CalculatorsList(),
    const MaterialsScreen(),
    const Center(child: Text('Настройки в разработке')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Проекты'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'Расчет'),
          NavigationDestination(icon: Icon(Icons.construction_outlined), selectedIcon: Icon(Icons.construction), label: 'Материалы'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Настройки'),
        ],
      ),
    );
  }
}

class CalculatorsList extends StatelessWidget {
  const CalculatorsList({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Новый расчет')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCard(context, Icons.foundation, 'Фундамент', 'Бетон, арматура, опалубка', Colors.blue, const ConcreteScreen()),
          _buildCard(context, Icons.grid_on, 'Кирпич', 'Кладка, шов, раствор', Colors.orange, const BrickScreen()),
          _buildCard(context, Icons.format_paint, 'Краска', 'Расход, запас', Colors.purple, const PaintScreen()),
          _buildCard(context, Icons.crop_square, 'Площадь', 'Прямоугольник', Colors.green, const RectangleScreen()),
          _buildCard(context, Icons.circle_outlined, 'Круг', 'Радиус, площадь', Colors.teal, const CircleScreen()),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, IconData icon, String title, String subtitle, Color color, Widget screen) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade300)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => screen)),
      ),
    );
  }
}

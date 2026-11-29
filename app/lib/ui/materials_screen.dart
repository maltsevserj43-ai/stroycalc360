import 'package:flutter/material.dart';

class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Справочник материалов')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMatCard(Icons.construction, 'Бетон М300', 'от 5 500 ₽/м³', Colors.grey),
          _buildMatCard(Icons.view_week, 'Арматура Ø12', 'от 95 ₽/кг', Colors.blueGrey),
          _buildMatCard(Icons.landscape, 'Песок карьерный', 'от 1 200 ₽/м³', Colors.orange),
          _buildMatCard(Icons.terrain, 'Щебень гранитный', 'от 1 500 ₽/м³', Colors.grey),
        ],
      ),
    );
  }

  Widget _buildMatCard(IconData icon, String title, String price, Color color) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: Icon(icon, color: color, size: 32),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(price, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

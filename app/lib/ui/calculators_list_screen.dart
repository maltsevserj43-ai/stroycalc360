import 'package:flutter/material.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'paint_screen.dart';
import 'rectangle_screen.dart';
import 'circle_screen.dart';
import 'tile_screen.dart';
import 'wallpaper_screen.dart';
import 'laminate_screen.dart';
import 'drywall_screen.dart';
import 'screed_screen.dart';
import 'rafter_screen.dart';
import 'roofing_screen.dart';

class CalculatorsListScreen extends StatelessWidget {
  const CalculatorsListScreen({super.key});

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
          //_buildCard(context, Icons.crop_square, 'Площадь', 'Прямоугольник', Colors.green, const RectangleScreen()),
          //_buildCard(context, Icons.circle_outlined, 'Круг', 'Радиус, площадь', Colors.teal, const CircleScreen()),
          _buildCard(context, Icons.apps, 'Плитка', 'Шов, запас, клей', Colors.brown, const TileScreen()),
          _buildCard(context, Icons.wallpaper, 'Обои', 'Периметр, рулоны, клей', Colors.indigo, const WallpaperScreen()),
          _buildCard(context, Icons.view_agenda, 'Ламинат', 'Панели, подложка, плинтус', Colors.brown, const LaminateScreen()),
          _buildCard(context, Icons.dashboard_customize, 'Гипсокартон', 'Каркас, крепёж, отделка', Colors.grey, const DrywallScreen()),
          _buildCard(context, Icons.straighten, 'Стяжка', 'Цемент, песок, сетка', Colors.blueGrey, ScreedScreen()),
                    _buildCard(context, Icons.roofing, 'Каркас крыши', 'Стропила, мауэрлат, крепеж', Colors.deepOrange, const RafterScreen()),
                    _buildCard(context, Icons.home, 'Кровля', 'Профнастил, планки, утепление', Colors.red, const RoofingScreen()),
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

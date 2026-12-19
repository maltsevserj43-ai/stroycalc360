import 'package:flutter/material.dart';
import '../utils.dart';
import 'circle_screen.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'drywall_screen.dart';
import 'finishing_screen.dart';
import 'laminate_screen.dart';
import 'paint_screen.dart';
import 'rafter_screen.dart';
import 'rectangle_screen.dart';
import 'roofing_screen.dart';
import 'screed_screen.dart';
import 'tile_screen.dart';
import 'wallpaper_screen.dart';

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
          _buildCard(context, Icons.apps, 'Плитка', 'Пол и стены, шов, запас', Colors.brown, const TileScreen()),
          _buildCard(context, Icons.wallpaper, 'Обои', 'Периметр, рулоны, клей', Colors.indigo, const WallpaperScreen()),
          _buildCard(context, Icons.view_agenda, 'Ламинат', 'Панели, подложка, плинтус', Colors.brown, const LaminateScreen()),
          _buildCard(context, Icons.dashboard_customize, 'Гипсокартон', 'Каркас, крепёж, отделка', Colors.grey, const DrywallScreen()),
          _buildCard(context, Icons.brush, 'Отделка', 'Шпаклёвка, грунтовка', Colors.orange, const FinishingScreen(area: 0)),
          _buildCard(context, Icons.straighten, 'Стяжка', 'Цемент, песок, сетка', Colors.blueGrey, const ScreedScreen()),
          _buildCard(context, Icons.roofing, 'Стропила', 'Доска, утеплитель, кровля', Colors.deepOrange, const RafterScreen()),
          _buildCard(context, Icons.home, 'Кровля', 'Профнастил, планки, утепление', Colors.red, const RoofingScreen()),
          _buildCard(context, Icons.crop_square, 'Площадь', 'Прямоугольник', Colors.green, const RectangleScreen()),
          _buildCard(context, Icons.circle_outlined, 'Круг', 'Радиус, площадь', Colors.teal, const CircleScreen()),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, IconData icon, String title, String subtitle, MaterialColor color, Widget screen) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: adaptNeutralBorder(context)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: adaptTint(context, color),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: adaptTintBorder(context, color)),
          ),
          child: Icon(icon, color: adaptOnTint(context, color), size: 28),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(subtitle, style: TextStyle(color: adaptSecondaryText(context))),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: adaptNeutralFg(context)),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => screen)),
      ),
    );
  }
}
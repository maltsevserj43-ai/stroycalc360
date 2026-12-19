import 'package:flutter/material.dart';
import '../models.dart';
import '../utils.dart';
import 'brick_screen.dart';
import 'circle_screen.dart';
import 'concrete_screen.dart';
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

Future<void> showCalculatorSelector(
  BuildContext context,
  String roomId, {
  HistoryItem? editItem,
}) async {
  if (editItem != null) {
    Widget? target;
    final name = editItem.calculatorName;

    if (name == 'Бетон+Фундамент') {
      target = ConcreteScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Кирпич') {
      target = BrickScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Краска') {
      target = PaintScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Прямоугольник') {
      target = RectangleScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Круг') {
      target = CircleScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Плитка') {
      target = TileScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Обои') {
      target = WallpaperScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Ламинат') {
      target = LaminateScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Гипсокартон' || name == 'ГКЛ (Стены)' || name == 'ГКЛ (Потолок)') {
      target = DrywallScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Отделка' || name == 'Отделка (Обои)' || name == 'Отделка (Покраска)') {
      target = FinishingScreen(area: 0, roomId: roomId, editItem: editItem);
    } else if (name == 'Стяжка') {
      target = ScreedScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Стропила' || name == 'Каркас крыши') {
      target = RafterScreen(roomId: roomId, editItem: editItem);
    } else if (name == 'Кровля и утепление') {
      target = RoofingScreen(roomId: roomId, editItem: editItem);
    }

    if (target != null && context.mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (c) => target!));
    }
    return;
  }

  final Widget? selectedCalc = await showModalBottomSheet<Widget>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: Text(
              'Выберите калькулятор',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 12),
              children: [
                _item(context, Icons.foundation, Colors.blue, 'Бетон и фундамент',
                    () => Navigator.pop(ctx, ConcreteScreen(roomId: roomId))),
                _item(context, Icons.grid_on, Colors.orange, 'Кирпич',
                    () => Navigator.pop(ctx, BrickScreen(roomId: roomId))),
                _item(context, Icons.format_paint, Colors.purple, 'Краска',
                    () => Navigator.pop(ctx, PaintScreen(roomId: roomId))),
                _item(context, Icons.apps, Colors.brown, 'Плитка',
                    () => Navigator.pop(ctx, TileScreen(roomId: roomId))),
                _item(context, Icons.wallpaper, Colors.indigo, 'Обои',
                    () => Navigator.pop(ctx, WallpaperScreen(roomId: roomId))),
                _item(context, Icons.view_agenda, Colors.brown, 'Ламинат',
                    () => Navigator.pop(ctx, LaminateScreen(roomId: roomId))),
                _item(context, Icons.dashboard_customize, Colors.grey, 'Гипсокартон',
                    () => Navigator.pop(ctx, DrywallScreen(roomId: roomId))),
                _item(context, Icons.brush, Colors.orange, 'Отделка (шпаклёвка)',
                    () => Navigator.pop(ctx, FinishingScreen(area: 0, roomId: roomId))),
                _item(context, Icons.straighten, Colors.blueGrey, 'Стяжка',
                    () => Navigator.pop(ctx, ScreedScreen(roomId: roomId))),
                _item(context, Icons.roofing, Colors.deepOrange, 'Стропила (каркас крыши)',
                    () => Navigator.pop(ctx, RafterScreen(roomId: roomId))),
                _item(context, Icons.home, Colors.red, 'Кровля и утепление',
                    () => Navigator.pop(ctx, RoofingScreen(roomId: roomId))),
                _item(context, Icons.crop_square, Colors.green, 'Прямоугольник',
                    () => Navigator.pop(ctx, RectangleScreen(roomId: roomId))),
                _item(context, Icons.circle_outlined, Colors.teal, 'Круг',
                    () => Navigator.pop(ctx, CircleScreen(roomId: roomId))),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  if (selectedCalc != null && context.mounted) {
    await Navigator.push(context, MaterialPageRoute(builder: (c) => selectedCalc));
  }
}

Widget _item(BuildContext context, IconData icon, MaterialColor color, String label, VoidCallback onTap) {
  return ListTile(
    leading: Icon(icon, color: adaptOnTint(context, color)),
    title: Text(label),
    onTap: onTap,
  );
}
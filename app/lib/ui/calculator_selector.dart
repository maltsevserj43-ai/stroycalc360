import 'package:flutter/material.dart';
import '../models.dart';
import 'rectangle_screen.dart';
import 'circle_screen.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'paint_screen.dart';
import 'tile_screen.dart';
import 'wallpaper_screen.dart';
import 'laminate_screen.dart';
import 'drywall_screen.dart';
import 'finishing_screen.dart';
import 'screed_screen.dart';
import 'rafter_screen.dart';
import 'roofing_screen.dart';// НОВЫЙ ИМПОРТ

Future<void> showCalculatorSelector(BuildContext context, String roomId, {HistoryItem? editItem}) async {
  if (editItem != null) {
    Widget? target;
    if (editItem.calculatorName == 'Бетон+Фундамент') target = ConcreteScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Кирпич') target = BrickScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Краска') target = PaintScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Прямоугольник') target = RectangleScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Круг') target = CircleScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Плитка') target = TileScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Обои') target = WallpaperScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Ламинат') target = LaminateScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'ГКЛ (Стены)' || editItem.calculatorName == 'ГКЛ (Потолок)') target = DrywallScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Отделка (Обои)' || editItem.calculatorName == 'Отделка (Покраска)') target = FinishingScreen(area: 0, roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Стяжка') target = ScreedScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Стропила') target = RafterScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Кровля и утепление') target = RoofingScreen(roomId: roomId, editItem: editItem); // ДОБАВЛЕНО
    
    if (target != null && context.mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (c) => target!));
    }
    return;
  }

  final Widget? selectedCalc = await showModalBottomSheet<Widget>(
    context: context,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(padding: EdgeInsets.all(20.0), child: Text('Выберите калькулятор', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        ListTile(leading: const Icon(Icons.foundation, color: Colors.blue), title: const Text('Бетон и фундамент'), onTap: () => Navigator.pop(ctx, ConcreteScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.grid_on, color: Colors.orange), title: const Text('Кирпич'), onTap: () => Navigator.pop(ctx, BrickScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.format_paint, color: Colors.purple), title: const Text('Краска'), onTap: () => Navigator.pop(ctx, PaintScreen(roomId: roomId))),
        //ListTile(leading: const Icon(Icons.crop_square, color: Colors.green), title: const Text('Прямоугольник'), onTap: () => Navigator.pop(ctx, RectangleScreen(roomId: roomId))),
        //ListTile(leading: const Icon(Icons.circle_outlined, color: Colors.teal), title: const Text('Круг'), onTap: () => Navigator.pop(ctx, CircleScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.apps, color: Colors.brown), title: const Text('Плитка'), onTap: () => Navigator.pop(ctx, TileScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.wallpaper, color: Colors.indigo), title: const Text('Обои'), onTap: () => Navigator.pop(ctx, WallpaperScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.view_agenda, color: Colors.brown), title: const Text('Ламинат'), onTap: () => Navigator.pop(ctx, LaminateScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.dashboard_customize, color: Colors.grey), title: const Text('Гипсокартон'), onTap: () => Navigator.pop(ctx, DrywallScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.straighten, color: Colors.blueGrey), title: const Text('Стяжка'), onTap: () => Navigator.pop(ctx, ScreedScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.roofing, color: Colors.deepOrange), title: const Text('Каркас крыши'), onTap: () => Navigator.pop(ctx, RafterScreen(roomId: roomId))),
                ListTile(leading: const Icon(Icons.home, color: Colors.red), title: const Text('Кровля и утепление'), onTap: () => Navigator.pop(ctx, RoofingScreen(roomId: roomId))), // ДОБАВЛЕНО
      ],
    ),
  );

  if (selectedCalc != null && context.mounted) {
    await Navigator.push(context, MaterialPageRoute(builder: (c) => selectedCalc));
  }
}
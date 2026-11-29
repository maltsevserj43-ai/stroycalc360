import 'package:flutter/material.dart';
import '../models.dart';
import 'rectangle_screen.dart';
import 'circle_screen.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'paint_screen.dart';

Future<void> showCalculatorSelector(BuildContext context, String roomId, {HistoryItem? editItem}) async {
  if (editItem != null) {
    Widget? target;
    if (editItem.calculatorName == 'Бетон+Фундамент') target = ConcreteScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Кирпич') target = BrickScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Краска') target = PaintScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Прямоугольник') target = RectangleScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Круг') target = CircleScreen(roomId: roomId, editItem: editItem);
    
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
        ListTile(leading: const Icon(Icons.crop_square, color: Colors.green), title: const Text('Прямоугольник'), onTap: () => Navigator.pop(ctx, RectangleScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.circle_outlined, color: Colors.teal), title: const Text('Круг'), onTap: () => Navigator.pop(ctx, CircleScreen(roomId: roomId))),
      ],
    ),
  );

  if (selectedCalc != null && context.mounted) {
    await Navigator.push(context, MaterialPageRoute(builder: (c) => selectedCalc));
  }
}

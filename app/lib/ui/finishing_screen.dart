import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class FinishingScreen extends StatefulWidget {
  final double area;
  final String? roomId;
  final HistoryItem? editItem;
  const FinishingScreen({super.key, required this.area, this.roomId, this.editItem});

  @override
  State<FinishingScreen> createState() => _FinishingScreenState();
}

class _FinishingScreenState extends State<FinishingScreen> {
  late TextEditingController _areaCtrl;
  bool _underWallpaper = true;
  String _res = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _areaCtrl = TextEditingController(text: d['area'] ?? widget.area.toStringAsFixed(2));
    _underWallpaper = d['underWallpaper'] != 'false';
  }

  void _save() async {
    if (_res.isEmpty) return;
    final inputs = {'area': _areaCtrl.text, 'underWallpaper': _underWallpaper.toString()};
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(),
        roomId: widget.roomId!,
        calculatorName: _underWallpaper ? 'Отделка (Обои)' : 'Отделка (Покраска)',
        resultText: _res,
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Отделка', _res, inputs, _m);
    }
  }

  Widget _sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Отделка (шпаклёвка)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sec('Площадь обработки'),
            TextField(controller: _areaCtrl, decoration: const InputDecoration(labelText: 'Площадь (м²)', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            _sec('Тип финишного покрытия'),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Под обои'), icon: Icon(Icons.wallpaper)),
                ButtonSegment(value: false, label: Text('Под покраску'), icon: Icon(Icons.format_paint)),
              ],
              selected: {_underWallpaper},
              onSelectionChanged: (v) => setState(() => _underWallpaper = v.first),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                final area = _p(_areaCtrl.text);
                if (area <= 0) { _res = 'Введите площадь'; _m = []; return; }

                final serpyanka = (area * 1.5).ceilToDouble();
                final primer = area * 0.3;
                double startPutty, finishPutty;
                if (_underWallpaper) {
                  startPutty = area * 0.5;
                  finishPutty = area * 0.3;
                } else {
                  startPutty = area * 0.8;
                  finishPutty = area * 0.7;
                }
                final totalPutty = startPutty + finishPutty;

                int qty(double per) => (area / per).ceil().clamp(1, 999);
                final roller = qty(20);
                final brush = qty(15);
                final spatula = qty(30);
                final mixer = qty(50);
                final bucket = qty(20);
                final tray = qty(30);
                final sponge = qty(15);
                final sandingMesh = qty(10);

                _res = 'Площадь: ${area.toStringAsFixed(2)} м²\n'
                    'Покрытие: ${_underWallpaper ? 'обои' : 'покраска'}\n\n'
                    'Серпянка: ${serpyanka.toStringAsFixed(0)} м\n'
                    'Грунтовка: ${primer.toStringAsFixed(1)} л\n'
                    'Шпаклёвка старт: ${startPutty.toStringAsFixed(1)} кг\n'
                    'Шпаклёвка финиш: ${finishPutty.toStringAsFixed(1)} кг\n'
                    'Всего шпаклёвки: ${totalPutty.toStringAsFixed(1)} кг\n\n'
                    'Расходники:\n'
                    'Валик: $roller шт\n'
                    'Кисть: $brush шт\n'
                    'Шпатель (набор): $spatula шт\n'
                    'Миксер: $mixer шт\n'
                    'Ведро: $bucket шт\n'
                    'Ванночка: $tray шт\n'
                    'Губка: $sponge шт\n'
                    'Шлиф. сетка: $sandingMesh шт';

                _m = [
                  MaterialItem(name: 'Серпянка', qty: serpyanka, unit: 'м'),
                  MaterialItem(name: 'Грунтовка', qty: primer, unit: 'л'),
                  MaterialItem(name: 'Шпаклёвка старт', qty: startPutty, unit: 'кг'),
                  MaterialItem(name: 'Шпаклёвка финиш', qty: finishPutty, unit: 'кг'),
                  MaterialItem(name: 'Валик', qty: roller.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Кисть', qty: brush.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Шпатель (набор)', qty: spatula.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Миксер', qty: mixer.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Ведро', qty: bucket.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Ванночка', qty: tray.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Губка', qty: sponge.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Шлиф. сетка', qty: sandingMesh.toDouble(), unit: 'шт'),
                ];
              }),
              child: const Text('Рассчитать'),
            ),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(_res, style: const TextStyle(fontSize: 14, color: Colors.blue, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить')),
            ],
          ],
        ),
      ),
    );
  }
}
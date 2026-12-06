import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';
import 'dart:math';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class RafterScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const RafterScreen({super.key, this.roomId, this.editItem});

  @override
  State<RafterScreen> createState() => _RafterScreenState();
}

class _RafterScreenState extends State<RafterScreen> {
  late TextEditingController _houseL, _houseW, _angle, _step, _bw, _bh;
  String _res = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    // Если данные переданы при редактировании - берем их. Иначе дефолт.
    final d = widget.editItem?.inputs ?? {};
    _houseL = TextEditingController(text: d['houseL'] ?? '10');
    _houseW = TextEditingController(text: d['houseW'] ?? '6');
    _angle = TextEditingController(text: d['angle'] ?? '25');
    _step = TextEditingController(text: d['step'] ?? '600');
    _bw = TextEditingController(text: d['bw'] ?? '50');
    _bh = TextEditingController(text: d['bh'] ?? '200');
  }

  void _save() async {
    if (_res.isEmpty || _res.contains('ОШИБКА')) return;
    final inputs = {
      'houseL': _houseL.text, 'houseW': _houseW.text, 'angle': _angle.text,
      'step': _step.text, 'bw': _bw.text, 'bh': _bh.text,
    };
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(), roomId: widget.roomId!,
        calculatorName: 'Стропила (Каркас)', resultText: _res,
        date: DateTime.now().toString().substring(0, 16), inputs: inputs, materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Стропила (Каркас)', _res, inputs, _m);
    }
  }

  Widget _sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Каркас крыши (Стропила)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.shade200)),
              child: const Text('Внимание! Расчет каркаса и крепежа является приблизительным. Точные узлы и нагрузки должен считать проектировщик.', style: TextStyle(fontSize: 12, color: Colors.orange)),
            ),
            _sec('Геометрия (пролет до 6 м)'),
            Row(children: [
              Expanded(child: TextField(controller: _houseL, decoration: const InputDecoration(labelText: 'Длина дома (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _houseW, decoration: const InputDecoration(labelText: 'Ширина/пролет (м)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _angle, decoration: const InputDecoration(labelText: 'Угол ската (°)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _step, decoration: const InputDecoration(labelText: 'Шаг стропил (мм)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _bw, decoration: const InputDecoration(labelText: 'Ширина стропила (мм)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _bh, decoration: const InputDecoration(labelText: 'Высота стропила (мм)'))),
            ]),

            const SizedBox(height: 20),
            ElevatedButton(
                            onPressed: () => setState(() {
                final len = _p(_houseL.text);
                final span = _p(_houseW.text);
                final angleRad = _p(_angle.text) * pi / 180.0;
                final step = _p(_step.text) > 0 ? _p(_step.text) / 1000 : 0.6;
                final bw = _p(_bw.text) / 1000;
                final bh = _p(_bh.text) / 1000;
                final over = 0.5; // Свес по умолчанию

                if (len <= 0 || span <= 0 || span > 6.0) { 
                  _res = 'ОШИБКА: Проверьте габариты (пролет до 6 м)!'; 
                  _m = []; 
                  return; 
                }

                final per = len * 2 + span * 2;
                final rafterLen = (span / 2) / cos(angleRad) + over;
                final ridgeLen = len + 2 * over; // Длина конька с учетом свесов
                final rCount = (len / step).ceil() + 1;
                
                // Раскрой досок 6м
                final boards6m_rafter = rCount; // 1 доска = 1 стропило (3.81м)
                final boards6m_tie = rCount; // 1 доска = 1 затяжка (6м)
                final boards6m_rigel = (rCount / 2).ceil(); // 2 ригеля (3м) из 1 доски
                final totalBoards6m = boards6m_rafter + boards6m_tie + boards6m_rigel;
                
                // Брусок 3м (вентзазор)
                final ventBarLen = rafterLen * rCount;
                final ventBars3m = (ventBarLen / 3).ceil();

                final studCount = (per / 1.0).ceil();
                final anchorCount = (per / 0.8).ceil();
                final nails100 = rCount * 12;
                final nails150 = rCount * 4;
                final woodArea = (rafterLen * rCount * bw) + (span * rCount * 0.1 * 0.15) + ((span/2) * rCount * 0.05 * 0.15);
                final fireLiquid = (woodArea * 0.2).ceilToDouble();

                _res = 'Конек: ${ridgeLen.toStringAsFixed(1)} м\n'
                    'Стропило: ${rafterLen.toStringAsFixed(2)} м\n'
                    'Мауэрлат: ${per.toStringAsFixed(1)} м (брус 150х150)\n\n'
                    'Пиломатериал (доска 6м):\n'
                    '- Стропила: $boards6m_rafter шт\n'
                    '- Затяжки: $boards6m_tie шт\n'
                    '- Ригели: $boards6m_rigel шт\n'
                    '- Итого досок 6м: $totalBoards6m шт\n'
                    'Брусок вентзазор (3м): $ventBars3m шт\n\n'
                    'Детальный крепеж:\n'
                    'Шпилька М20х500 - $studCount шт\n'
                    'Гайка М20 - $studCount шт\n'
                    'Шайба увел. М20 - $studCount шт\n'
                    'Гвозди 4х100 - $nails100 шт\n'
                    'Гвозди 5х150 - $nails150 шт\n'
                    'Анкер клиновой 10х100 - $anchorCount шт\n\n'
                                        'Огнебиозащита: ${fireLiquid.toStringAsFixed(1)} л\n\n'
                    'Справочно: заложен запас 10% на подрезку и раскрой пиломатериала.';

                _m = [
                  MaterialItem(name: 'Брус мауэрлат 150х150', qty: per, unit: 'м.п.'),
                  MaterialItem(name: 'Доска 6м (стропила/затяжки/ригели)', qty: totalBoards6m.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Брусок 3м (вентзазор 50х50)', qty: ventBars3m.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Шпилька М20х500', qty: studCount.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Гайка М20', qty: studCount.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Шайба увел. М20', qty: studCount.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Гвозди 4х100', qty: nails100.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Гвозди 5х150', qty: nails150.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Анкер клиновой 10х100', qty: anchorCount.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Огнебиозащита (концентрат)', qty: fireLiquid, unit: 'л'),
                  MaterialItem(name: 'Кисть макловица', qty: 2, unit: 'шт'),
                ];
              }),
              child: const Text('Рассчитать каркас'),
            ),

            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(_res, style: TextStyle(fontSize: 14, color: _res.contains('ОШИБКА') ? Colors.red : Colors.blue, fontWeight: FontWeight.bold)),
              if (!_res.contains('ОШИБКА')) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить')),
              ]
            ],
          ],
        ),
      ),
    );
  }
}
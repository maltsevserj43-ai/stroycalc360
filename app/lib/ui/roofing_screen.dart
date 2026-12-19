import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';
import 'dart:math';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class RoofingScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const RoofingScreen({super.key, this.roomId, this.editItem});

  @override
  State<RoofingScreen> createState() => _RoofingScreenState();
}

class _RoofingScreenState extends State<RoofingScreen> {
  late TextEditingController _len, _wid, _angle, _overhang;
  String _coverType = 'Металлочерепица Монтеррей';
  String _res = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _len = TextEditingController(text: d['len'] ?? '10');
    _wid = TextEditingController(text: d['wid'] ?? '6');
    _angle = TextEditingController(text: d['angle'] ?? '25');
    _overhang = TextEditingController(text: d['overhang'] ?? '0.5');
    _coverType = d['coverType'] ?? 'Металлочерепица Монтеррей';
  }

  void _save() async {
    if (_res.isEmpty || _res.contains('ОШИБКА')) return;
    final inputs = {
      'len': _len.text,
      'wid': _wid.text,
      'angle': _angle.text,
      'overhang': _overhang.text,
      'coverType': _coverType
    };
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(),
        roomId: widget.roomId!,
        calculatorName: 'Кровля и утепление',
        resultText: _res,
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Кровля и утепление', _res, inputs, _m);
    }
  }

  Widget _sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Кровля и утепление')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sec('Геометрия'),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _len,
                  decoration: const InputDecoration(labelText: 'Длина дома (м)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _wid,
                  decoration: const InputDecoration(labelText: 'Ширина/пролет (м)'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _angle,
                  decoration: const InputDecoration(labelText: 'Угол ската (°)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _overhang,
                  decoration: const InputDecoration(labelText: 'Свес (м)'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _coverType,
              decoration: const InputDecoration(
                labelText: 'Кровельное покрытие',
                border: OutlineInputBorder(),
              ),
              items: ['Металлочерепица Монтеррей', 'Профнастил М20']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _coverType = v!),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                final len = _p(_len.text);
                final span = _p(_wid.text);
                final angle = _p(_angle.text);
                final over = _p(_overhang.text);
                if (len <= 0 || span <= 0 || span > 6.0) {
                  _res = 'ОШИБКА: Пролет до 6 м!';
                  _m = [];
                  return;
                }

                final rafLen = (span / 2) / cos(angle * pi / 180) + over;
                final area = rafLen * len * 2;
                final per = len * 2 + span * 2;

                final coverArea = area * 1.1;
                final coverCount = _coverType.contains('Металлочерепица')
                    ? (coverArea / 4.0).ceil()
                    : (coverArea / 2.2).ceil();

                final bStep = _coverType.contains('Металлочерепица') ? 0.35 : 0.4;
                final battenLen = (rafLen / bStep) * len * 2 * 1.1;

                final insVol = area * 0.2;
                final vaporArea = area * 1.15;
                final membArea = area * 1.15;
                final ventBar = rafLen * (len / 0.6).ceil() * 2;
                final fasciaLen = per;

                final ridgePl = (len / 1.9).ceil() * 2.0;
                final endPl = ((rafLen * 4) / 1.9).ceil() * 2.0;
                final cornPl = ((len * 2) / 1.9).ceil() * 2.0;
                final snowGuards = (len / 3).ceil();

                _res = 'Площадь скатов: ${area.toStringAsFixed(1)} м²\n'
                    'Стропило: ${rafLen.toStringAsFixed(2)} м, Конек: ${len.toStringAsFixed(1)} м\n'
                    'Кровля: $coverCount шт ($_coverType, лист ${rafLen.toStringAsFixed(2)} м, площадь ${coverArea.toStringAsFixed(1)} м²)\n'
                    'Обрешетка 25х100: ${battenLen.toStringAsFixed(0)} м.п.\n'
                    'Вентбрусок 50х50: ${ventBar.toStringAsFixed(0)} м.п.\n'
                    'Утеплитель 200мм: ${insVol.toStringAsFixed(1)} м³\n'
                    'Мембрана: ${membArea.toStringAsFixed(1)} м²\n'
                    'Пароизоляция: ${vaporArea.toStringAsFixed(1)} м²\n'
                    'Подшив 25х150: ${fasciaLen.toStringAsFixed(1)} м.п.\n'
                    'Конек 2м: $ridgePl шт, Торцевые 2м: $endPl шт, Карнизные 2м: $cornPl шт\n'
                    'Снегозадержатели 3м: $snowGuards шт';

                _m = [
                  MaterialItem(
                    name: '$_coverType, лист ${rafLen.toStringAsFixed(2)} м (${coverArea.toStringAsFixed(1)} м²)',
                    qty: coverCount.toDouble(),
                    unit: 'шт',
                  ),
                  MaterialItem(name: 'Обрешетка 25х100', qty: battenLen, unit: 'м.п.'),
                  MaterialItem(name: 'Вентбрусок 50х50', qty: ventBar, unit: 'м.п.'),
                  MaterialItem(name: 'Утеплитель 200мм', qty: insVol, unit: 'м³'),
                  MaterialItem(name: 'Мембрана', qty: membArea, unit: 'м²'),
                  MaterialItem(name: 'Пароизоляция', qty: vaporArea, unit: 'м²'),
                  MaterialItem(name: 'Доска подшива 25х150', qty: fasciaLen, unit: 'м.п.'),
                  MaterialItem(name: 'Конек 2м', qty: ridgePl, unit: 'шт'),
                  MaterialItem(name: 'Торцевая планка 2м', qty: endPl, unit: 'шт'),
                  MaterialItem(name: 'Карнизная планка 2м', qty: cornPl, unit: 'шт'),
                  MaterialItem(name: 'Снегозадержатель 3м', qty: snowGuards.toDouble(), unit: 'шт'),
                  MaterialItem(name: 'Саморезы кровельные 4.8х50 (с ЭПДМ)', qty: (coverArea * 8).ceilToDouble(), unit: 'шт'),
                  MaterialItem(name: 'Саморезы по дереву 4.2х75 (планки)', qty: ((ridgePl + endPl + cornPl) * 6).ceilToDouble(), unit: 'шт'),
                  MaterialItem(name: 'Гвозди 3х70 (обрешетка)', qty: (battenLen * 3).ceilToDouble(), unit: 'шт'),
                  MaterialItem(name: 'Скобы 11мм (пленки)', qty: (area * 40).ceilToDouble(), unit: 'шт'),
                ];
              }),
              child: const Text('Рассчитать кровлю'),
            ),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                _res,
                style: TextStyle(
                  fontSize: 14,
                  color: _res.contains('ОШИБКА') ? Colors.red : Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (!_res.contains('ОШИБКА')) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('Сохранить'),
                ),
              ]
            ],
          ],
        ),
      ),
    );
  }
}
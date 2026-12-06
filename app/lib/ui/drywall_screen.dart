import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';
import 'finishing_screen.dart';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class DrywallScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const DrywallScreen({super.key, this.roomId, this.editItem});

  @override
  State<DrywallScreen> createState() => _DrywallScreenState();
}

class _DrywallScreenState extends State<DrywallScreen> {
  late TextEditingController _len, _wid, _h, _step;
  bool _isWall = true;
  String _res = '';
  List<MaterialItem> _m = [];
  double _calcArea = 0;

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _len = TextEditingController(text: d['len'] ?? '4');
    _wid = TextEditingController(text: d['wid'] ?? '3');
    _h = TextEditingController(text: d['h'] ?? '2.7');
    _step = TextEditingController(text: d['step'] ?? '0.6');
  }

  void _save() async {
    if (_res.isEmpty) return;
    final inputs = {'len': _len.text, 'wid': _wid.text, 'h': _h.text, 'step': _step.text, 'isWall': _isWall.toString()};
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(), roomId: widget.roomId!,
        calculatorName: _isWall ? 'ГКЛ (Стены)' : 'ГКЛ (Потолок)', resultText: _res,
        date: DateTime.now().toString().substring(0, 16), inputs: inputs, materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, _isWall ? 'ГКЛ (Стены)' : 'ГКЛ (Потолок)', _res, inputs, _m);
    }
  }

  Widget _sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Гипсокартон')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Стены'), icon: Icon(Icons.wallpaper)),
                ButtonSegment(value: false, label: Text('Потолок'), icon: Icon(Icons.vertical_split)),
              ],
              selected: {_isWall},
              onSelectionChanged: (v) => setState(() => _isWall = v.first),
            ),
            _sec(_isWall ? 'Размеры стены' : 'Размеры потолка'),
            Row(children: [
              Expanded(child: TextField(controller: _len, decoration: const InputDecoration(labelText: 'Длина (м)'))),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _isWall ? _h : _wid,
                  decoration: InputDecoration(labelText: _isWall ? 'Высота (м)' : 'Ширина (м)'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _step, decoration: const InputDecoration(labelText: 'Шаг стоек/подвесов (м)')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                final len = _p(_len.text);
                final dim2 = _isWall ? _p(_h.text) : _p(_wid.text);
                final step = _p(_step.text) > 0 ? _p(_step.text) : 0.6;
                if (len <= 0 || dim2 <= 0) { _res = 'Проверьте ввод'; _m = []; return; }

                _calcArea = len * dim2;
                final per = _isWall ? (2 * (len + dim2)) : (2 * (len + dim2)); // Периметр
                
                // ГКЛ (лист 3 м²) + 15%
                final sheets = (_calcArea / 3 * 1.15).ceilToDouble();
                // ПН (направляющий) - 3м
                final pn = (per / 3).ceilToDouble();
                // ПС/ПП (стоечный/потолочный)
                final ps = _isWall 
                  ? ((len / step).ceil() * (dim2 / 3).ceil()).toDouble() 
                  : (((len / step).ceil() + (dim2 / step).ceil()) * 1.0).toDouble();
                // Подвесы (60х50 для потолка, или на стойку)
                final susp = _isWall ? (ps * 1.5).ceilToDouble() : (_calcArea / (step * 0.5)).ceilToDouble();
                // Крабы (для потолка, на пересечениях)
                final crabs = _isWall ? 0.0 : ((len / step).ceil() * (dim2 / step).ceil()).toDouble();
                // Удлинители (для потолка)
                final ext = _isWall ? 0.0 : (ps * 0.1).ceilToDouble();

                // Крепеж
                final screwMetal = (_calcArea * 20).ceilToDouble(); // Блохи
                final screwGKL = (_calcArea * 35).ceilToDouble(); // Саморезы по ГКЛ

                _res = 'Площадь: ${_calcArea.toStringAsFixed(2)} м²\n'
                    'Листов ГКЛ: ${sheets.toStringAsFixed(0)} шт\n'
                    'Профиль ПН: ${pn.toStringAsFixed(0)} шт\n'
                    'Профиль ПС/ПП: ${ps.toStringAsFixed(0)} шт\n'
                    'Подвесы: ${susp.toStringAsFixed(0)} шт\n'
                    '${_isWall ? '' : 'Крабы: ${crabs.toStringAsFixed(0)} шт\nУдлинители: ${ext.toStringAsFixed(0)} шт\n'}'
                    'Крепёж каркаса: ${screwMetal.toStringAsFixed(0)} шт\n'
                    'Крепёж ГКЛ: ${screwGKL.toStringAsFixed(0)} шт';

                _m = [
                  MaterialItem(name: 'ГКЛ', qty: sheets, unit: 'шт'),
                  MaterialItem(name: 'Профиль ПН 50/40', qty: pn, unit: 'шт'),
                  MaterialItem(name: 'Профиль ПС/ПП 50/50', qty: ps, unit: 'шт'),
                  MaterialItem(name: 'Подвес прямой', qty: susp, unit: 'шт'),
                  if (!_isWall) MaterialItem(name: 'Краб соединительный', qty: crabs, unit: 'шт'),
                  if (!_isWall) MaterialItem(name: 'Удлинитель профиля', qty: ext, unit: 'шт'),
                  
                  // ДЕТАЛЬНЫЙ КРЕПЕЖ:
                  MaterialItem(name: 'Саморез LN 3.5х11 (блохи, каркас)', qty: (ps * 4 + susp * 2).ceilToDouble(), unit: 'шт'),
                  MaterialItem(name: 'Саморез TN 3.5х25 (ГКЛ)', qty: screwGKL, unit: 'шт'),
                  MaterialItem(name: 'Анкер-клин 6х40 (подвесы к потолку)', qty: susp.ceilToDouble(), unit: 'шт'),
                  MaterialItem(name: 'Дюбель-гвоздь 6х40 (ПН к стенам)', qty: (per / 0.5).ceilToDouble(), unit: 'шт'),
                ];
              }),
              child: const Text('Рассчитать'),
            ),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(_res, style: const TextStyle(fontSize: 15, color: Colors.blue, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить'))),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _save(); // Сохраняем ГКЛ
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => FinishingScreen(area: _calcArea, roomId: widget.roomId, editItem: null)
                      ));
                    },
                    icon: const Icon(Icons.brush),
                    label: const Text('Отделка'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  ),
                ),
              ]),
            ]
          ],
        ),
      ),
    );
  }
}
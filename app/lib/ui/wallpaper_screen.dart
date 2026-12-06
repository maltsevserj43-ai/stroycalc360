import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class WallpaperScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const WallpaperScreen({super.key, this.roomId, this.editItem});

  @override
  State<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends State<WallpaperScreen> {
  late TextEditingController _len, _wid, _h, _rw, _rl, _rap, _reserve;
  String _res = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _len = TextEditingController(text: d['len'] ?? '4');
    _wid = TextEditingController(text: d['wid'] ?? '3');
    _h = TextEditingController(text: d['h'] ?? '2.7');
    _rw = TextEditingController(text: d['rw'] ?? '1.06');
    _rl = TextEditingController(text: d['rl'] ?? '10');
    _rap = TextEditingController(text: d['rap'] ?? '0');
    _reserve = TextEditingController(text: d['reserve'] ?? '10');
  }

  void _save() async {
    if (_res.isEmpty) return;
    final inputs = {'len': _len.text, 'wid': _wid.text, 'h': _h.text, 'rw': _rw.text, 'rl': _rl.text, 'rap': _rap.text, 'reserve': _reserve.text};
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(id: widget.editItem?.id ?? const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Обои', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: inputs, materials: _m));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Обои', _res, inputs, _m);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Обои')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(children: [
              Expanded(child: TextField(controller: _len, decoration: const InputDecoration(labelText: 'Длина (м)'))),
              const SizedBox(width: 5),
              Expanded(child: TextField(controller: _wid, decoration: const InputDecoration(labelText: 'Ширина (м)'))),
              const SizedBox(width: 5),
              Expanded(child: TextField(controller: _h, decoration: const InputDecoration(labelText: 'Высота (м)')))
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: TextField(controller: _rw, decoration: const InputDecoration(labelText: 'Рулон Ш (м)'))),
              const SizedBox(width: 5),
              Expanded(child: TextField(controller: _rl, decoration: const InputDecoration(labelText: 'Рулон Д (м)'))),
              const SizedBox(width: 5),
              Expanded(child: TextField(controller: _rap, decoration: const InputDecoration(labelText: 'Раппорт (см)')))
            ]),
            const SizedBox(height: 16),
            TextField(controller: _reserve, decoration: const InputDecoration(labelText: 'Запас (%)')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                double len = _p(_len.text); double wid = _p(_wid.text); double h = _p(_h.text);
                double rw = _p(_rw.text); double rl = _p(_rl.text);
                double rap = _p(_rap.text) / 100; double res = _p(_reserve.text);
                if (len <= 0 || wid <= 0 || h <= 0 || rw <= 0 || rl <= 0) { _res = 'Проверьте ввод'; _m = []; return; }
                
                double per = 2 * (len + wid);
                double stripes = (per / rw).ceilToDouble();
                double stripesRoll = (rl / (h + rap)).floorToDouble();
                if (stripesRoll <= 0) stripesRoll = 1;
                double rolls = (stripes / stripesRoll).ceilToDouble();
                double rollsRes = (rolls * (1 + res / 100)).ceilToDouble();
                double glue = rollsRes * 0.2;
                
                _res = 'Периметр: ${per.toStringAsFixed(1)} м\n'
                    'Полос нужно: ${stripes.toStringAsFixed(0)} шт\n'
                    'Полос в рулоне: ${stripesRoll.toStringAsFixed(0)} шт\n'
                    'Рулонов (с запасом): ${rollsRes.toStringAsFixed(0)} шт\n'
                    'Клей: ${glue.toStringAsFixed(1)} кг';
                _m = [
                  MaterialItem(name: 'Обои', qty: rollsRes, unit: 'рул'),
                  MaterialItem(name: 'Клей для обоев', qty: glue, unit: 'кг')
                ];
              }),
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20),
            Text(_res, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.blue, fontWeight: FontWeight.bold)),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить'))
            ]
          ]
        )
      )
    );
  }
}
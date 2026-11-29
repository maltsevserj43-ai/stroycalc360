import 'package:flutter/material.dart';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class BrickScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const BrickScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<BrickScreen> createState() => _BrickScreenState(); 
}

class _BrickScreenState extends State<BrickScreen> { 
  late TextEditingController _area, _thick, _bl, _bw, _bh, _joint, _reserve;
  String _res = ''; 
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _area = TextEditingController(text: d['area'] ?? '10'); 
    _thick = TextEditingController(text: d['thick'] ?? '0.25'); 
    _bl = TextEditingController(text: d['bl'] ?? '250'); 
    _bw = TextEditingController(text: d['bw'] ?? '120'); 
    _bh = TextEditingController(text: d['bh'] ?? '65'); 
    _joint = TextEditingController(text: d['joint'] ?? '10'); 
    _reserve = TextEditingController(text: d['reserve'] ?? '5'); 
  }

  void _save() async { 
    if (_res.isEmpty) return; 
    final inputs = {'area': _area.text, 'thick': _thick.text, 'bl': _bl.text, 'bw': _bw.text, 'bh': _bh.text, 'joint': _joint.text, 'reserve': _reserve.text};
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: widget.editItem?.id ?? const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Кирпич', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: inputs, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Кирпич', _res, inputs, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Кирпич')), 
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            Row(children: [
              Expanded(child: TextField(controller: _area, decoration: const InputDecoration(labelText: 'Площадь (м²)'))), 
              const SizedBox(width: 10), 
              Expanded(child: TextField(controller: _thick, decoration: const InputDecoration(labelText: 'Толщина (м)')))
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: TextField(controller: _bl, decoration: const InputDecoration(labelText: 'Длина (мм)'))), 
              const SizedBox(width: 5), 
              Expanded(child: TextField(controller: _bw, decoration: const InputDecoration(labelText: 'Шир. (мм)'))), 
              const SizedBox(width: 5), 
              Expanded(child: TextField(controller: _bh, decoration: const InputDecoration(labelText: 'Выс. (мм)')))
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: TextField(controller: _joint, decoration: const InputDecoration(labelText: 'Шов (мм)'))), 
              const SizedBox(width: 10), 
              Expanded(child: TextField(controller: _reserve, decoration: const InputDecoration(labelText: 'Запас (%)')))
            ]),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() { 
                double area = parseNum(_area.text); double wallThick = parseNum(_thick.text);
                double l = parseNum(_bl.text)/1000; double w = parseNum(_bw.text)/1000; double h = parseNum(_bh.text)/1000; double j = parseNum(_joint.text)/1000;
                double wallV = area * wallThick; double bV = l * w * h; double bmV = (l+j) * (w+j) * (h+j);
                double countClean = wallV / bV; double countMortar = wallV / bmV; double countReserve = countMortar * (1 + parseNum(_reserve.text)/100);
                double mortarV = wallV - (countMortar * bV);
                
                _res = 'Без шва: ${countClean.toStringAsFixed(0)}\nСо швом: ${countMortar.toStringAsFixed(0)}\nС запасом: ${countReserve.toStringAsFixed(0)}\nРаствор: ${mortarV.toStringAsFixed(2)} м³';
                _m = [
                  MaterialItem(name: 'Кирпич', qty: countReserve, unit: 'шт'),
                  MaterialItem(name: 'Раствор', qty: mortarV, unit: 'м³')
                ];
              }), 
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20), 
            Text(_res, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Colors.blue, fontWeight: FontWeight.bold)),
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
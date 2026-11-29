import 'package:flutter/material.dart';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class PaintScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const PaintScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<PaintScreen> createState() => _PaintScreenState(); 
}

class _PaintScreenState extends State<PaintScreen> { 
  final _a = TextEditingController(text: '20'); 
  final _c = TextEditingController(text: '10'); 
  String _res = ''; 
  List<MaterialItem> _m = [];

  void _save() async { 
    if (_res.isEmpty) return; 
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Краска', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: {}, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Краска', _res, {}, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Краска')), 
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(controller: _a, decoration: const InputDecoration(labelText: 'Площадь (м²)')), 
            const SizedBox(height: 16),
            TextField(controller: _c, decoration: const InputDecoration(labelText: 'Расход (м²/л)')), 
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() { 
                double q = parseNum(_a.text) / parseNum(_c.text); 
                _res = 'Нужно краски: ${q.toStringAsFixed(1)} л.'; 
                _m = [MaterialItem(name: 'Краска', qty: q, unit: 'л')]; 
              }), 
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20), 
            Text(_res, style: const TextStyle(fontSize: 20, color: Colors.blue, fontWeight: FontWeight.bold)),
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
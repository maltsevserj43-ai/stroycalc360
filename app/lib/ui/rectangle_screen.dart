import 'package:flutter/material.dart';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class RectangleScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const RectangleScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<RectangleScreen> createState() => _RectangleScreenState(); 
}

class _RectangleScreenState extends State<RectangleScreen> { 
  final _a = TextEditingController(); 
  final _b = TextEditingController(); 
  String _res = ''; 
  List<MaterialItem> _m = [];

  void _save() async { 
    if (_res.isEmpty) return; 
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Площадь', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: {}, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Площадь', _res, {}, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Площадь')), 
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(controller: _a, decoration: const InputDecoration(labelText: 'Длина')), 
            const SizedBox(height: 16),
            TextField(controller: _b, decoration: const InputDecoration(labelText: 'Ширина')), 
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() { 
                double q = parseNum(_a.text) * parseNum(_b.text); 
                _res = 'Площадь: ${q.toStringAsFixed(2)} м²'; 
                _m = [MaterialItem(name: 'Площадь', qty: q, unit: 'м²')]; 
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
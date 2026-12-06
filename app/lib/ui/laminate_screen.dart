import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class LaminateScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const LaminateScreen({super.key, this.roomId, this.editItem});

  @override
  State<LaminateScreen> createState() => _LaminateScreenState();
}

class _LaminateScreenState extends State<LaminateScreen> {
  late TextEditingController _len, _wid, _pL, _pW, _pack, _reserve,
      _uRoll, _sLen, _sRes, _sIn, _sOut, _sConn, _sPlug, _fast;

  String _res = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _len = TextEditingController(text: d['len'] ?? '4');
    _wid = TextEditingController(text: d['wid'] ?? '3');
    _pL = TextEditingController(text: d['pL'] ?? '1285');
    _pW = TextEditingController(text: d['pW'] ?? '192');
    _pack = TextEditingController(text: d['pack'] ?? '2.22');
    _reserve = TextEditingController(text: d['reserve'] ?? '5');
    _uRoll = TextEditingController(text: d['uRoll'] ?? '15');
    _sLen = TextEditingController(text: d['sLen'] ?? '2.5');
    _sRes = TextEditingController(text: d['sRes'] ?? '10');
    _sIn = TextEditingController(text: d['sIn'] ?? '0');
    _sOut = TextEditingController(text: d['sOut'] ?? '0');
    _sConn = TextEditingController(text: d['sConn'] ?? '0');
    _sPlug = TextEditingController(text: d['sPlug'] ?? '2');
    _fast = TextEditingController(text: d['fast'] ?? '4');
  }

  void _save() async {
    if (_res.isEmpty) return;
    final inputs = {
      'len': _len.text, 'wid': _wid.text, 'pL': _pL.text, 'pW': _pW.text,
      'pack': _pack.text, 'reserve': _reserve.text, 'uRoll': _uRoll.text,
      'sLen': _sLen.text, 'sRes': _sRes.text, 'sIn': _sIn.text, 'sOut': _sOut.text,
      'sConn': _sConn.text, 'sPlug': _sPlug.text, 'fast': _fast.text,
    };
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(),
        roomId: widget.roomId!,
        calculatorName: 'Ламинат',
        resultText: _res,
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Ламинат', _res, inputs, _m);
    }
  }

  Widget _sec(String t, IconData i) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Row(children: [
          Icon(i, size: 20, color: Colors.blue),
          const SizedBox(width: 8),
          Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _hint(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontStyle: FontStyle.italic)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ламинат')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Помещение
            _sec('Помещение', Icons.home_outlined),
            _hint('Размеры комнаты'),
            Row(children: [
              Expanded(child: TextField(controller: _len, decoration: const InputDecoration(labelText: 'Длина (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wid, decoration: const InputDecoration(labelText: 'Ширина (м)'))),
            ]),

            // Ламинат
            _sec('Ламинат', Icons.view_agenda),
            _hint('Размер панели и площадь упаковки — из этикетки'),
            Row(children: [
              Expanded(child: TextField(controller: _pL, decoration: const InputDecoration(labelText: 'Панель: Д (мм)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _pW, decoration: const InputDecoration(labelText: 'Панель: Ш (мм)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _pack, decoration: const InputDecoration(labelText: 'Площадь пачки (м²)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _reserve, decoration: const InputDecoration(labelText: 'Запас (%)'))),
            ]),

            // Подложка
            _sec('Подложка', Icons.layers_outlined),
            _hint('Стандартный рулон 15 м², с нахлёстом берём +5%'),
            TextField(controller: _uRoll, decoration: const InputDecoration(labelText: 'Площадь рулона (м²)')),

            // Плинтус
            _sec('Плинтус', Icons.straighten),
            _hint('Периметр × (1 + запас). Углы/соединители/заглушки — вручную'),
            Row(children: [
              Expanded(child: TextField(controller: _sLen, decoration: const InputDecoration(labelText: 'Длина планки (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _sRes, decoration: const InputDecoration(labelText: 'Запас (%)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _sIn, decoration: const InputDecoration(labelText: 'Углы внутр.'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _sOut, decoration: const InputDecoration(labelText: 'Углы внеш.'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _sConn, decoration: const InputDecoration(labelText: 'Соединители'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _sPlug, decoration: const InputDecoration(labelText: 'Заглушки'))),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _fast, decoration: const InputDecoration(labelText: 'Крепёж на 1 м (шт)')),

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                final len = _p(_len.text);
                final wid = _p(_wid.text);
                final packArea = _p(_pack.text);
                final res = _p(_reserve.text);
                final uRoll = _p(_uRoll.text);
                final sLen = _p(_sLen.text);
                final sRes = _p(_sRes.text);
                if (len <= 0 || wid <= 0) { _res = 'Проверьте размеры помещения'; _m = []; return; }

                final area = len * wid;
                final perimeter = 2 * (len + wid);
                _m = [];

                // Ламинат
                String lamTxt = '';
                if (packArea > 0) {
                  final areaRes = area * (1 + res / 100);
                  final packs = (areaRes / packArea).ceilToDouble();
                  lamTxt = 'Ламинат: ${packs.toStringAsFixed(0)} уп. (${(packs * packArea).toStringAsFixed(2)} м²)';
                  _m.add(MaterialItem(name: 'Ламинат', qty: packs, unit: 'уп'));
                }

                // Подложка
                String undTxt = '';
                if (uRoll > 0) {
                  final rolls = ((area * 1.05) / uRoll).ceilToDouble();
                  undTxt = 'Подложка: ${rolls.toStringAsFixed(0)} рул.';
                  _m.add(MaterialItem(name: 'Подложка', qty: rolls, unit: 'рул'));
                }

                // Плинтус
                String skTxt = '';
                if (sLen > 0) {
                  final skTotal = perimeter * (1 + sRes / 100);
                  final pieces = (skTotal / sLen).ceilToDouble();
                  final fastN = (perimeter * _p(_fast.text)).ceilToDouble();
                  skTxt = 'Плинтус: ${pieces.toStringAsFixed(0)} шт (${skTotal.toStringAsFixed(1)} м)\n'
                      'Крепёж: ${fastN.toStringAsFixed(0)} шт';
                  _m.add(MaterialItem(name: 'Плинтус', qty: pieces, unit: 'шт'));
                  _m.add(MaterialItem(name: 'Углы внутр.', qty: _p(_sIn.text), unit: 'шт'));
                  _m.add(MaterialItem(name: 'Углы внеш.', qty: _p(_sOut.text), unit: 'шт'));
                  _m.add(MaterialItem(name: 'Соединители', qty: _p(_sConn.text), unit: 'шт'));
                  _m.add(MaterialItem(name: 'Заглушки', qty: _p(_sPlug.text), unit: 'шт'));
                  _m.add(MaterialItem(name: 'Крепёж плинтуса', qty: fastN, unit: 'шт'));
                }

                _res = 'Площадь: ${area.toStringAsFixed(2)} м²\n'
                    'Периметр: ${perimeter.toStringAsFixed(2)} м\n\n'
                    '$lamTxt\n'
                    '$undTxt\n'
                    '$skTxt';
              }),
              child: const Text('Рассчитать'),
            ),

            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(_res, style: const TextStyle(fontSize: 15, color: Colors.blue, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить')),
            ],
          ],
        ),
      ),
    );
  }
}
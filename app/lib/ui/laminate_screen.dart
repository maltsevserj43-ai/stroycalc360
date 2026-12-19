import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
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
  String _layout = '';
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
      'len': _len.text,
      'wid': _wid.text,
      'pL': _pL.text,
      'pW': _pW.text,
      'pack': _pack.text,
      'reserve': _reserve.text,
      'uRoll': _uRoll.text,
      'sLen': _sLen.text,
      'sRes': _sRes.text,
      'sIn': _sIn.text,
      'sOut': _sOut.text,
      'sConn': _sConn.text,
      'sPlug': _sPlug.text,
      'fast': _fast.text,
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

  Widget _sec(BuildContext context, String t, IconData i) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Row(children: [
          Icon(i, size: 20, color: adaptOnTint(context, Colors.blue)),
          const SizedBox(width: 8),
          Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _hint(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          t,
          style: TextStyle(color: adaptSecondaryText(context), fontSize: 12, fontStyle: FontStyle.italic),
        ),
      );

  String _layoutInfo(double areaW, double areaH, double plankL, double plankW) {
    if (areaW <= 0 || areaH <= 0 || plankL <= 0 || plankW <= 0) return '';
    final plM = plankL / 1000;
    final pwM = plankW / 1000;
    final nRows = (areaH / pwM).ceil();
    final nInRow = (areaW / plM).ceil();
    final total = nRows * nInRow;

    final lastRowRem = areaW - (nInRow - 1) * plM;
    final totalArea = total * plM * pwM;
    final usefulArea = areaW * areaH;
    final wastePercent = usefulArea > 0 ? ((totalArea - usefulArea) / usefulArea * 100) : 0.0;

    final buf = StringBuffer();
    buf.writeln('Раскрой ламината:');
    buf.writeln('• Рядов (по ширине): $nRows');
    buf.writeln('• Панелей в ряду (целых + подрезка): $nInRow');
    buf.writeln('• Длина подрезки в крайнем ряду: ${(lastRowRem * 100).toStringAsFixed(1)} см');
    buf.writeln('• Всего панелей без запаса: $total шт');
    buf.writeln('• Площадь панелей: ${totalArea.toStringAsFixed(2)} м² (полезно ${usefulArea.toStringAsFixed(2)} м²)');
    buf.writeln('• Отходы при укладке: ${wastePercent.toStringAsFixed(1)}%');
    if (wastePercent > 12) {
      buf.writeln('⚠️ Отходы высокие (>12%). Увеличьте запас в расчёте или подберите длину панели.');
    } else if (wastePercent < 3) {
      buf.writeln('✅ Отходы минимальны — запас 3–5% достаточно.');
    } else {
      buf.writeln('✅ Отходы в норме (3–12%).');
    }
    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final neutralBg = adaptNeutralBg(context);
    final neutralBorder = adaptNeutralBorder(context);
    final blueTint = adaptTint(context, Colors.blue);
    final blueBorder = adaptTintBorder(context, Colors.blue);

    return Scaffold(
      appBar: AppBar(title: const Text('Ламинат')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sec(context, 'Помещение', Icons.home_outlined),
            _hint(context, 'Размеры комнаты'),
            Row(children: [
              Expanded(child: TextField(controller: _len, decoration: const InputDecoration(labelText: 'Длина (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wid, decoration: const InputDecoration(labelText: 'Ширина (м)'))),
            ]),

            _sec(context, 'Ламинат', Icons.view_agenda),
            _hint(context, 'Размер панели и площадь упаковки — из этикетки'),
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

            _sec(context, 'Подложка', Icons.layers_outlined),
            _hint(context, 'Стандартный рулон 15 м², с нахлёстом берём +5%'),
            TextField(controller: _uRoll, decoration: const InputDecoration(labelText: 'Площадь рулона (м²)')),

            _sec(context, 'Плинтус', Icons.straighten),
            _hint(context, 'Периметр × (1 + запас). Углы/соединители/заглушки — вручную'),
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
                if (len <= 0 || wid <= 0) {
                  _res = 'Проверьте размеры помещения';
                  _layout = '';
                  _m = [];
                  return;
                }

                final area = len * wid;
                final perimeter = 2 * (len + wid);
                _m = [];

                String lamTxt = '';
                if (packArea > 0) {
                  final areaRes = area * (1 + res / 100);
                  final packs = (areaRes / packArea).ceilToDouble();
                  lamTxt = 'Ламинат: ${packs.toStringAsFixed(0)} уп. (${(packs * packArea).toStringAsFixed(2)} м²)';
                  _m.add(MaterialItem(name: 'Ламинат', qty: packs, unit: 'уп'));
                }

                String undTxt = '';
                if (uRoll > 0) {
                  final rolls = ((area * 1.05) / uRoll).ceilToDouble();
                  undTxt = 'Подложка: ${rolls.toStringAsFixed(0)} рул.';
                  _m.add(MaterialItem(name: 'Подложка', qty: rolls, unit: 'рул'));
                }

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

                _layout = _layoutInfo(len, wid, _p(_pL.text), _p(_pW.text));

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
              Text(
                _res,
                style: TextStyle(
                  fontSize: 15,
                  color: adaptOnTint(context, Colors.blue),
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_layout.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: neutralBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: neutralBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_layout, style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить')),
            ],
          ],
        ),
      ),
    );
  }
}
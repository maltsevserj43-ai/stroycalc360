import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class ScreedScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const ScreedScreen({super.key, this.roomId, this.editItem});

  @override
  State<ScreedScreen> createState() => _ScreedScreenState();
}

class _ScreedScreenState extends State<ScreedScreen> {
  late TextEditingController _len, _wid, _thick, _ratio, _wc, _reserve;
  String _res = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _len = TextEditingController(text: d['len'] ?? '4');
    _wid = TextEditingController(text: d['wid'] ?? '3');
    _thick = TextEditingController(text: d['thick'] ?? '5');
    _ratio = TextEditingController(text: d['ratio'] ?? '3');
    _wc = TextEditingController(text: d['wc'] ?? '0.4');
    _reserve = TextEditingController(text: d['reserve'] ?? '10');
  }

  void _save() async {
    if (_res.isEmpty) return;
    final inputs = {'len': _len.text, 'wid': _wid.text, 'thick': _thick.text, 'ratio': _ratio.text, 'wc': _wc.text, 'reserve': _reserve.text};
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(),
        roomId: widget.roomId!,
        calculatorName: 'Стяжка',
        resultText: _res,
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Стяжка', _res, inputs, _m);
    }
  }

  Widget _sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  Widget _hint(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontStyle: FontStyle.italic)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Полусухая стяжка')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sec('Помещение'),
            _hint('Размеры комнаты и толщина стяжки'),
            Row(children: [
              Expanded(child: TextField(controller: _len, decoration: const InputDecoration(labelText: 'Длина (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wid, decoration: const InputDecoration(labelText: 'Ширина (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _thick, decoration: const InputDecoration(labelText: 'Толщина (см)'))),
            ]),
            _sec('Состав смеси'),
            _hint('В/Ц = 0.35–0.45'),
            Row(children: [
              Expanded(child: TextField(controller: _ratio, decoration: const InputDecoration(labelText: 'Песок (частей)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wc, decoration: const InputDecoration(labelText: 'В/Ц'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _reserve, decoration: const InputDecoration(labelText: 'Запас (%)'))),
            ]),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                final len = _p(_len.text);
                final wid = _p(_wid.text);
                final thickCm = _p(_thick.text);
                final ratio = _p(_ratio.text) > 0 ? _p(_ratio.text) : 3;
                final wc = _p(_wc.text) > 0 ? _p(_wc.text) : 0.4;
                final res = _p(_reserve.text);
                if (len <= 0 || wid <= 0 || thickCm <= 0) { _res = 'Проверьте ввод'; _m = []; return; }

                final area = len * wid;
                final per = 2 * (len + wid);
                final thicknessM = thickCm / 100;
                final volumeM3 = area * thicknessM;
                final dryVolume = volumeM3 * 1.3;
                final cementShare = 1 / (1 + ratio);
                final sandShare = ratio / (1 + ratio);

                double cement = dryVolume * cementShare * 1300;
                final sandM3 = dryVolume * sandShare;
                double water = cement * wc;

                cement = cement * (1 + res / 100);
                final sandRes = sandM3 * (1 + res / 100);
                water = water * (1 + res / 100);

                final meshM2 = area * 1.1;
                final filmM2 = area * 1.1;
                final damperM = per;

                _res = 'Площадь: ${area.toStringAsFixed(2)} м²\n'
                    'Объём стяжки: ${volumeM3.toStringAsFixed(2)} м³\n'
                    'Цемент: ${cement.toStringAsFixed(0)} кг\n'
                    'Песок: ${sandRes.toStringAsFixed(2)} м³\n'
                    'Вода: ${water.toStringAsFixed(0)} л\n'
                    'Сетка: ${meshM2.toStringAsFixed(1)} м²\n'
                    'Плёнка: ${filmM2.toStringAsFixed(1)} м²\n'
                    'Демпферная лента: ${damperM.toStringAsFixed(1)} м';

                _m = [
                  MaterialItem(name: 'Цемент', qty: cement, unit: 'кг'),
                  MaterialItem(name: 'Песок', qty: sandRes, unit: 'м³'),
                  MaterialItem(name: 'Вода', qty: water, unit: 'л'),
                  MaterialItem(name: 'Арм. сетка', qty: meshM2, unit: 'м²'),
                  MaterialItem(name: 'Плёнка', qty: filmM2, unit: 'м²'),
                  MaterialItem(name: 'Демпферная лента', qty: damperM, unit: 'м'),
                ];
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
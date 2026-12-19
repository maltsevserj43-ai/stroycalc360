import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'package:uuid/uuid.dart';

double _p(String t) => t.isEmpty ? 0 : double.tryParse(t.replaceAll(',', '.')) ?? 0;

class TileScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const TileScreen({super.key, this.roomId, this.editItem});

  @override
  State<TileScreen> createState() => _TileScreenState();
}

class _TileScreenState extends State<TileScreen> {
  // Помещение
  late TextEditingController _len, _wid, _h, _openings;
  // Пол
  late TextEditingController _fL, _fW, _fJ, _fR, _fP;
  // Стены
  late TextEditingController _wL, _wW, _wJ, _wR, _wP;

  String _resFloor = '';
  String _resWall = '';
  String _layoutFloor = '';
  String _layoutWall = '';
  List<MaterialItem> _m = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _len = TextEditingController(text: d['len'] ?? '4');
    _wid = TextEditingController(text: d['wid'] ?? '3');
    _h = TextEditingController(text: d['h'] ?? '2.7');
    _openings = TextEditingController(text: d['openings'] ?? '0');
    _fL = TextEditingController(text: d['fL'] ?? '30');
    _fW = TextEditingController(text: d['fW'] ?? '30');
    _fJ = TextEditingController(text: d['fJ'] ?? '3');
    _fR = TextEditingController(text: d['fR'] ?? '10');
    _fP = TextEditingController(text: d['fP'] ?? '11');
    _wL = TextEditingController(text: d['wL'] ?? '25');
    _wW = TextEditingController(text: d['wW'] ?? '40');
    _wJ = TextEditingController(text: d['wJ'] ?? '2');
    _wR = TextEditingController(text: d['wR'] ?? '10');
    _wP = TextEditingController(text: d['wP'] ?? '8');
  }

  void _save() async {
    if (_resFloor.isEmpty && _resWall.isEmpty) return;
    final combined = [
      if (_resFloor.isNotEmpty) 'Пол:\n$_resFloor',
      if (_resWall.isNotEmpty) 'Стены:\n$_resWall',
    ].join('\n\n');
    final inputs = {
      'len': _len.text,
      'wid': _wid.text,
      'h': _h.text,
      'openings': _openings.text,
      'fL': _fL.text,
      'fW': _fW.text,
      'fJ': _fJ.text,
      'fR': _fR.text,
      'fP': _fP.text,
      'wL': _wL.text,
      'wW': _wW.text,
      'wJ': _wJ.text,
      'wR': _wR.text,
      'wP': _wP.text,
    };
    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(),
        roomId: widget.roomId!,
        calculatorName: 'Плитка',
        resultText: combined,
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _m,
      ));
      if (mounted) Navigator.pop(context);
    } else {
      showSaveDialog(context, 'Плитка', combined, inputs, _m);
    }
  }

  Widget _hint(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(
          text,
          style: TextStyle(
            color: adaptSecondaryText(context),
            fontSize: 13,
            fontStyle: FontStyle.italic,
          ),
        ),
      );

  Widget _sectionTitle(BuildContext context, String text, IconData icon) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Row(children: [
          Icon(icon, size: 20, color: adaptOnTint(context, Colors.blue)),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
      );

  ({double count, double packs, double area}) _calc(
      double area, double tl, double tw, double j, double res, double pack) {
    if (area <= 0 || tl <= 0 || tw <= 0) return (count: 0, packs: 0, area: 0);
    final tileArea = ((tl + j) / 100) * ((tw + j) / 100);
    final count = (area / tileArea) * (1 + res / 100);
    final packs = pack > 0 ? (count / pack).ceilToDouble() : 0.0;
    return (count: count.ceilToDouble(), packs: packs, area: area);
  }

  String _layoutInfo(double areaW, double areaH, double tl, double tw, double j, String unitName) {
    if (areaW <= 0 || areaH <= 0 || tl <= 0 || tw <= 0) return '';
    final tileL = (tl + j) / 100;
    final tileW = (tw + j) / 100;
    final nL = (areaW / tileL).ceil();
    final nW = (areaH / tileW).ceil();
    final remL = areaW - (nL - 1) * tileL;
    final remW = areaH - (nW - 1) * tileW;
    final totalTiles = nL * nW;
    final totalAreaTiles = totalTiles * tileL * tileW;
    final wastePercent = areaW * areaH > 0
        ? ((totalAreaTiles - areaW * areaH) / (areaW * areaH) * 100)
        : 0.0;
    final buf = StringBuffer();
    buf.writeln('Раскрой ($unitName):');
    buf.writeln('• По длине: $nL шт (целых ${nL - 1}, подрезка ${(remL * 100).toStringAsFixed(1)} см)');
    buf.writeln('• По ширине: $nW шт (целых ${nW - 1}, подрезка ${(remW * 100).toStringAsFixed(1)} см)');
    buf.writeln('• Всего целых плиток: $totalTiles шт');
    buf.writeln('• Площадь плитки с учётом шва: ${(totalAreaTiles).toStringAsFixed(2)} м²');
    buf.writeln('• Отходы (подрезка): ${wastePercent.toStringAsFixed(1)}%');
    if (wastePercent > 15) {
      buf.writeln('⚠️ Отходы выше 15% — попробуйте другой размер плитки или способ укладки.');
    } else if (wastePercent < 3) {
      buf.writeln('✅ Отходы минимальны — запас 5–10% достаточен.');
    } else {
      buf.writeln('✅ Отходы в норме (5–15%).');
    }
    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final blueTint = adaptTint(context, Colors.blue);
    final blueBorder = adaptTintBorder(context, Colors.blue);
    final greenTint = adaptTint(context, Colors.green);
    final greenBorder = adaptTintBorder(context, Colors.green);
    final neutralBg = adaptNeutralBg(context);
    final neutralBorder = adaptNeutralBorder(context);
    final secondary = adaptSecondaryText(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Плитка')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionTitle(context, 'Помещение', Icons.home_outlined),
            _hint(context, 'Размеры самой комнаты, где будет укладка'),
            Row(children: [
              Expanded(child: TextField(controller: _len, decoration: const InputDecoration(labelText: 'Длина комнаты (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wid, decoration: const InputDecoration(labelText: 'Ширина комнаты (м)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _h, decoration: const InputDecoration(labelText: 'Высота стен (м)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _openings, decoration: const InputDecoration(labelText: 'Минус проёмы (м²)'))),
            ]),

            _sectionTitle(context, 'Плитка на пол', Icons.grid_on),
            _hint(context, 'Керамогранит / плитка для пола — размеры самой плитки'),
            Row(children: [
              Expanded(child: TextField(controller: _fL, decoration: const InputDecoration(labelText: 'Плитка: длина (см)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _fW, decoration: const InputDecoration(labelText: 'Плитка: ширина (см)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _fJ, decoration: const InputDecoration(labelText: 'Шов (мм)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _fR, decoration: const InputDecoration(labelText: 'Запас (%)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _fP, decoration: const InputDecoration(labelText: 'Шт. в упак.'))),
            ]),
            const SizedBox(height: 12),

            _sectionTitle(context, 'Плитка на стены', Icons.wallpaper),
            _hint(context, 'Размеры плитки для стен. Площадь стен = периметр × высота − проёмы'),
            Row(children: [
              Expanded(child: TextField(controller: _wL, decoration: const InputDecoration(labelText: 'Плитка: длина (см)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wW, decoration: const InputDecoration(labelText: 'Плитка: ширина (см)'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _wJ, decoration: const InputDecoration(labelText: 'Шов (мм)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wR, decoration: const InputDecoration(labelText: 'Запас (%)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _wP, decoration: const InputDecoration(labelText: 'Шт. в упак.'))),
            ]),

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() {
                final len = _p(_len.text);
                final wid = _p(_wid.text);
                final h = _p(_h.text);
                final open = _p(_openings.text);
                if (len <= 0 || wid <= 0 || h <= 0) {
                  _resFloor = 'Проверьте размеры помещения';
                  _resWall = '';
                  _layoutFloor = '';
                  _layoutWall = '';
                  _m = [];
                  return;
                }
                final floorArea = len * wid;
                final wallArea = (2 * (len + wid) * h) - open;
                _m = [];

                final f = _calc(floorArea, _p(_fL.text), _p(_fW.text), _p(_fJ.text), _p(_fR.text), _p(_fP.text));
                if (f.count > 0) {
                  _resFloor = 'Площадь пола: ${floorArea.toStringAsFixed(2)} м²\n'
                      'Плиток: ${f.count.toStringAsFixed(0)} шт\n'
                      'Упаковок: ${f.packs.toStringAsFixed(0)}';
                  _layoutFloor = _layoutInfo(len, wid, _p(_fL.text), _p(_fW.text), _p(_fJ.text), 'пол');
                  _m.add(MaterialItem(name: 'Плитка (пол)', qty: f.count, unit: 'шт'));
                  if (f.packs > 0) _m.add(MaterialItem(name: 'Упаковки (пол)', qty: f.packs, unit: 'уп'));
                } else {
                  _resFloor = 'Проверьте размеры плитки для пола';
                  _layoutFloor = '';
                }

                final w = _calc(wallArea, _p(_wL.text), _p(_wW.text), _p(_wJ.text), _p(_wR.text), _p(_wP.text));
                if (w.count > 0) {
                  _resWall = 'Площадь стен: ${wallArea.toStringAsFixed(2)} м²\n'
                      'Плиток: ${w.count.toStringAsFixed(0)} шт\n'
                      'Упаковок: ${w.packs.toStringAsFixed(0)}';
                  _layoutWall = _layoutInfo(2 * (len + wid) * h, _p(_wW.text), _p(_wL.text), _p(_wW.text), _p(_wJ.text), 'стены (упрощённо)');
                  _m.add(MaterialItem(name: 'Плитка (стены)', qty: w.count, unit: 'шт'));
                  if (w.packs > 0) _m.add(MaterialItem(name: 'Упаковки (стены)', qty: w.packs, unit: 'уп'));
                } else {
                  _resWall = 'Проверьте размеры плитки для стен';
                  _layoutWall = '';
                }

                final totalArea = (f.count > 0 ? floorArea : 0) + (w.count > 0 ? wallArea : 0);
                if (totalArea > 0) {
                  _m.add(MaterialItem(name: 'Клей для плитки', qty: totalArea * 4.5, unit: 'кг'));
                }
              }),
              child: const Text('Рассчитать'),
            ),

            if (_resFloor.isNotEmpty || _resWall.isNotEmpty) ...[
              const SizedBox(height: 20),
              if (_resFloor.isNotEmpty)
                Card(
                  elevation: 0,
                  color: blueTint,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: blueBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Пол', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(_resFloor),
                      if (_layoutFloor.isNotEmpty) ...[
                        const Divider(height: 16),
                        Text(_layoutFloor, style: const TextStyle(fontSize: 12)),
                      ],
                    ]),
                  ),
                ),
              const SizedBox(height: 10),
              if (_resWall.isNotEmpty)
                Card(
                  elevation: 0,
                  color: greenTint,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: greenBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Стены', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(_resWall),
                      if (_layoutWall.isNotEmpty) ...[
                        const Divider(height: 16),
                        Text(_layoutWall, style: const TextStyle(fontSize: 12)),
                      ],
                    ]),
                  ),
                ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Сохранить'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
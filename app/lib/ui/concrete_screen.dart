import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class ConcreteScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const ConcreteScreen({super.key, this.roomId, this.editItem});
  @override
  State<ConcreteScreen> createState() => _ConcreteScreenState();
}

class _ConcreteScreenState extends State<ConcreteScreen> {
  int _currentStep = 0;
  late TextEditingController _l, _w, _h, _reserve, _rebarCell, _rebarLayers;

  double _v = 0, _vRes = 0, _sand = 0, _gravel = 0, _rebarLength = 0, _formwork = 0,
      _formworkBoards = 0, _wire = 0, _geotextile = 0, _nails = 0, _screws = 0;
  String _exactRes = '';
  List<MaterialItem> _materials = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _l = TextEditingController(text: d['l'] ?? '10');
    _w = TextEditingController(text: d['w'] ?? '10');
    _h = TextEditingController(text: d['h'] ?? '0.3');
    _reserve = TextEditingController(text: d['reserve'] ?? '10');
    _rebarCell = TextEditingController(text: d['rebarCell'] ?? '200');
    _rebarLayers = TextEditingController(text: d['rebarLayers'] ?? '2');

    if (widget.editItem != null) _calculate();
  }

  void _calculate() {
    double l = parseNum(_l.text);
    double w = parseNum(_w.text);
    double h = parseNum(_h.text);
    double resP = parseNum(_reserve.text);

    _v = l * w * h;
    _vRes = _v * (1 + resP / 100);
    _sand = _vRes * 0.5;
    _gravel = _vRes * 0.8;

    double cell = parseNum(_rebarCell.text) / 1000;
    int layers = int.tryParse(_rebarLayers.text) ?? 1;
    if (cell > 0) {
      int barsX = (w / cell).ceil() + 1;
      int barsY = (l / cell).ceil() + 1;
      _rebarLength = (barsX * l + barsY * w) * layers;
    }

    _wire = _rebarLength * 0.01;
    _geotextile = l * w * 1.1;

    _formwork = (l + w) * 2 * h;
    _formworkBoards = ((_formwork * 1.5) / 0.9).ceilToDouble();
    _nails = _formwork * 30;
    _screws = _formwork * 20;

    _exactRes = 'Бетон: ${_vRes.toStringAsFixed(2)} м³';

    _materials = [
      MaterialItem(name: 'Бетон М300', qty: _vRes, unit: 'м³'),
      MaterialItem(name: 'Арматура', qty: _rebarLength, unit: 'м.п.'),
      MaterialItem(name: 'Песок', qty: _sand, unit: 'м³'),
      MaterialItem(name: 'Щебень', qty: _gravel, unit: 'м³'),
      MaterialItem(name: 'Вязальная проволока', qty: _wire, unit: 'кг'),
      MaterialItem(name: 'Геотекстиль', qty: _geotextile, unit: 'м²'),
      MaterialItem(name: 'Доска опалубки 40х150 (6м)', qty: _formworkBoards, unit: 'шт'),
      MaterialItem(name: 'Гвозди 3.5х90 (опалубка)', qty: _nails, unit: 'шт'),
      MaterialItem(name: 'Саморезы 4.2х75 (опалубка)', qty: _screws, unit: 'шт'),
    ];
  }

  void _save() async {
    final Map<String, dynamic> inputs = {
      'l': _l.text,
      'w': _w.text,
      'h': _h.text,
      'reserve': _reserve.text,
      'rebarCell': _rebarCell.text,
      'rebarLayers': _rebarLayers.text
    };

    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(),
        roomId: widget.roomId!,
        calculatorName: 'Бетон+Фундамент',
        resultText: _exactRes,
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _materials,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сохранено!')));
        Navigator.pop(context);
      }
    } else {
      showSaveDialog(context, 'Бетон+Фундамент', _exactRes, inputs, _materials);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Расчет фундамента')),
      body: Stepper(
        currentStep: _currentStep,
        onStepTapped: (int step) {
          setState(() => _currentStep = step);
          if (step == 2) _calculate();
        },
        onStepContinue: () {
          if (_currentStep < 2) {
            setState(() => _currentStep += 1);
            if (_currentStep == 2) _calculate();
          } else {
            _save();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) setState(() => _currentStep -= 1);
        },
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  onPressed: details.onStepContinue,
                  child: Text(_currentStep == 2 ? 'Подтвердить и сохранить' : 'Далее'),
                ),
                const SizedBox(width: 10),
                if (_currentStep > 0)
                  TextButton(onPressed: details.onStepCancel, child: const Text('Назад'))
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('Геометрия'),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
            content: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  TextField(controller: _l, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Длина (м)')),
                  const SizedBox(height: 16),
                  TextField(controller: _w, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ширина (м)')),
                  const SizedBox(height: 16),
                  TextField(controller: _h, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Толщина (м)')),
                  const SizedBox(height: 16),
                  TextField(controller: _reserve, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Запас (%)')),
                ],
              ),
            ),
          ),
          Step(
            title: const Text('Армирование'),
            isActive: _currentStep >= 1,
            state: _currentStep > 1 ? StepState.complete : StepState.indexed,
            content: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  TextField(controller: _rebarCell, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ячейка (мм)')),
                  const SizedBox(height: 16),
                  TextField(controller: _rebarLayers, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Слоев')),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: adaptTint(context, Colors.orange),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: adaptTintBorder(context, Colors.orange)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning, color: adaptOnTint(context, Colors.orange)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Не забудьте про коммуникации!',
                            style: TextStyle(color: adaptOnTint(context, Colors.orange)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Step(
            title: const Text('Проверка и Результат'),
            isActive: _currentStep >= 2,
            state: _currentStep == 2 ? StepState.editing : StepState.indexed,
            content: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  const Text('Проверьте введенные данные:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  Text('Размеры: ${_l.text} x ${_w.text} x ${_h.text} м'),
                  Text('Запас: ${_reserve.text}%'),
                  Text('Армирование: ${_rebarCell.text} мм, ${_rebarLayers.text} слоя'),
                  const Divider(height: 30),
                  const Text('Итоговые материалы:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  ..._materials.map((m) => _buildResultCard(context, m.name, '${m.qty.toStringAsFixed(2)} ${m.unit}')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(BuildContext context, String title, String value) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: adaptNeutralBorder(context)),
      ),
      child: ListTile(
        title: Text(title),
        trailing: Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: adaptOnTint(context, Colors.blue),
          ),
        ),
      ),
    );
  }
}
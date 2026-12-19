import 'package:flutter/material.dart';
import '../storage.dart';
import '../utils.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});
  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  Map<String, double> _prices = {};
  double _markup = 0.0;
  String _query = '';
  String _category = 'Все';
  late TextEditingController _markupCtrl;

  static const _categories = <String, List<String>>{
    'Все': [],
    'Бетон и основание': ['Бетон', 'Цемент', 'Песок', 'Щебень', 'Арматура', 'Вязальная проволока', 'Геотекстиль', 'Арм. сетка', 'Доска опалубки', 'Гвозди', 'Саморезы'],
    'Стены и ГКЛ': ['Кирпич', 'Раствор', 'ГКЛ', 'Профиль', 'Подвесы', 'Крепёж', 'Крепеж', 'Утеплитель', 'Мембрана', 'Пароизоляция'],
    'Отделка': ['Плитка', 'Клей для плитки', 'Затирка', 'Обои', 'Клей для обоев', 'Ламинат', 'Подложка', 'Плинтус', 'Шпаклёвка', 'Грунтовка'],
    'Кровля': ['Металлочерепица', 'Профнастил', 'Конек', 'Торцевая', 'Карнизная', 'Снегозадержатель', 'Обрешетка', 'Вентбрусок'],
  };

  final Map<String, double> _standardPrices = {
    'Бетон М300': 5500.0,
    'Арматура': 95.0,
    'Песок': 1200.0,
    'Щебень': 1500.0,
    'Вязальная проволока': 120.0,
    'Геотекстиль': 50.0,
    'Доска опалубки 40х150 (6м)': 600.0,
    'Гвозди 3.5х90 (опалубка)': 2.0,
    'Саморезы 4.2х75 (опалубка)': 3.0,
    'Кирпич': 25.0,
    'Раствор': 3000.0,
    'Плитка (пол)': 800.0,
    'Плитка (стены)': 800.0,
    'Клей для плитки': 15.0,
    'Затирка': 60.0,
    'Обои': 1500.0,
    'Клей для обоев': 300.0,
    'Ламинат': 1200.0,
    'Подложка': 500.0,
    'Плинтус': 200.0,
    'ГКЛ': 400.0,
    'Профиль ПН': 150.0,
    'Профиль ПС/ПП': 180.0,
    'Подвесы': 15.0,
    'Крепёж ГКЛ': 2.0,
    'Крепеж каркаса': 1.0,
    'Шпаклёвка старт': 30.0,
    'Шпаклёвка финиш': 45.0,
    'Грунтовка': 150.0,
    'Утеплитель': 300.0,
    'Мембрана': 50.0,
    'Пароизоляция': 60.0,
    'Цемент': 8.0,
    'Арм. сетка': 150.0,
    'Профнастил М20': 600.0,
    'Металлочерепица Монтеррей': 700.0,
  };

  @override
  void initState() {
    super.initState();
    _markupCtrl = TextEditingController();
    _loadData();
  }

  @override
  void dispose() {
    _markupCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final p = await Storage.getMaterialPrices();
    final m = await Storage.getMarkup();
    if (mounted) {
      setState(() {
        _markup = m;
        _markupCtrl.text = m > 0 ? m.toStringAsFixed(1) : '0';
        if (p.isEmpty) {
          _prices = Map.from(_standardPrices);
          Storage.saveMaterialPrices(_prices);
        } else {
          _prices = p;
        }
      });
    }
  }

  bool _matchesCategory(String name, String cat) {
    if (cat == 'Все') return true;
    final keys = _categories[cat] ?? [];
    return keys.any((k) => name.toLowerCase().contains(k.toLowerCase()));
  }

  List<String> _filteredKeys() {
    return _prices.keys.where((name) {
      if (!_matchesCategory(name, _category)) return false;
      if (_query.isEmpty) return true;
      return name.toLowerCase().contains(_query.toLowerCase());
    }).toList();
  }

  Future<void> _addMaterial() async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Новый материал'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Название (как в калькуляторе)')),
          const SizedBox(height: 10),
          TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Цена (₽)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && (double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0) > 0) Navigator.pop(c, true);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );

    if (added == true) {
      _prices[nameCtrl.text.trim()] = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0;
      await Storage.saveMaterialPrices(_prices);
      if (mounted) setState(() {});
    }
  }

  Future<void> _editPrice(String material) async {
    final ctrl = TextEditingController(text: (_prices[material] ?? 0).toString());
    final newPrice = await showDialog<double>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(material),
        content: TextField(controller: ctrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Цена в ₽')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, double.tryParse(ctrl.text.replaceAll(',', '.')) ?? 0.0), child: const Text('Сохранить')),
        ],
      ),
    );
    if (newPrice != null) {
      _prices[material] = newPrice;
      await Storage.saveMaterialPrices(_prices);
      if (mounted) setState(() {});
    }
  }

  Future<void> _removeMaterial(String mat) async {
    final oldPrice = _prices[mat];
    _prices.remove(mat);
    await Storage.saveMaterialPrices(_prices);
    if (mounted) setState(() {});
    if (mounted && oldPrice != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Материал «$mat» удалён'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              _prices[mat] = oldPrice;
              await Storage.saveMaterialPrices(_prices);
              if (mounted) setState(() {});
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keys = _filteredKeys();
    return Scaffold(
      appBar: AppBar(
        title: const Text('База цен и наценок'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: 'Сбросить к стандартным',
            onPressed: () async {
              _prices = Map.from(_standardPrices);
              await Storage.saveMaterialPrices(_prices);
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addMaterial,
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Поиск материала',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.keys.map((cat) {
                  final selected = _category == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        cat,
                        style: TextStyle(
                          color: selected ? adaptOnTint(context, Colors.blue) : null,
                        ),
                      ),
                      selected: selected,
                      selectedColor: adaptTint(context, Colors.blue),
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: adaptTint(context, Colors.blue),
            child: Row(
              children: [
                Icon(Icons.trending_up, color: adaptOnTint(context, Colors.blue)),
                const SizedBox(width: 10),
                Text(
                  'Наценка (%):',
                  style: TextStyle(fontWeight: FontWeight.bold, color: adaptOnTint(context, Colors.blue)),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _markupCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: adaptTintBorder(context, Colors.blue)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: adaptTintBorder(context, Colors.blue)),
                      ),
                    ),
                    onSubmitted: (v) async {
                      final val = double.tryParse(v.replaceAll(',', '.')) ?? 0.0;
                      await Storage.saveMarkup(val);
                      setState(() => _markup = val);
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: keys.isEmpty
                ? Center(
                    child: Text(_prices.isEmpty
                        ? 'Список пуст. Нажмите + чтобы добавить.'
                        : 'Ничего не найдено'),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    children: keys.map((mat) {
                      final basePrice = _prices[mat] ?? 0.0;
                      final finalPrice = basePrice * (1 + _markup / 100);
                      return Dismissible(
                        key: ValueKey(mat),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => _removeMaterial(mat),
                        child: Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: adaptNeutralBorder(context)),
                          ),
                          child: ListTile(
                            leading: Icon(Icons.inventory_2, color: adaptOnTint(context, Colors.blue), size: 28),
                            title: Text(mat, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              _markup > 0
                                  ? 'Закуп: ${basePrice.toStringAsFixed(0)} ₽ | Продажа: ${finalPrice.toStringAsFixed(0)} ₽'
                                  : 'Цена: ${basePrice.toStringAsFixed(0)} ₽',
                              style: TextStyle(color: adaptGreen(context)),
                            ),
                            trailing: IconButton(
                              icon: Icon(Icons.edit, color: adaptNeutralFg(context)),
                              onPressed: () => _editPrice(mat),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
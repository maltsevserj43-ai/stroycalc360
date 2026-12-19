import 'package:flutter/material.dart';
import '../storage.dart';
import '../utils.dart';

class WorksScreen extends StatefulWidget {
  const WorksScreen({super.key});
  @override
  State<WorksScreen> createState() => _WorksScreenState();
}

class _WorksScreenState extends State<WorksScreen> {
  Map<String, dynamic> _works = {};
  String _query = '';

  final Map<String, dynamic> _defaultWorks = {
    'Укладка плитки (м²)': {'price': 800.0, 'qty': 1.0},
    'Поклейка обоев (м²)': {'price': 300.0, 'qty': 1.0},
    'Монтаж ГКЛ (м²)': {'price': 500.0, 'qty': 1.0},
    'Стяжка пола (м²)': {'price': 600.0, 'qty': 1.0},
    'Монтаж стропил (м²)': {'price': 1000.0, 'qty': 1.0},
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final w = await Storage.getWorks();
    if (mounted) {
      setState(() {
        if (w.isEmpty) {
          _works = Map.from(_defaultWorks);
          Storage.saveWorks(_works);
        } else {
          _works = w;
        }
      });
    }
  }

  Future<void> _addWork() async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');

    final added = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Новая работа'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Название (с ед. изм.)')),
          const SizedBox(height: 10),
          TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Цена за ед. (₽)')),
          const SizedBox(height: 10),
          TextField(controller: qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Объем / Кол-во')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty) Navigator.pop(c, true);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );

    if (added == true) {
      _works[nameCtrl.text.trim()] = {
        'price': double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0,
        'qty': double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1.0,
      };
      await Storage.saveWorks(_works);
      if (mounted) setState(() {});
    }
  }

  Future<void> _editWork(String work) async {
    final current = _works[work];
    final priceCtrl = TextEditingController(text: (current['price'] ?? 0).toString());
    final qtyCtrl = TextEditingController(text: (current['qty'] ?? 1).toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(work),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Цена за ед. (₽)')),
          const SizedBox(height: 10),
          TextField(controller: qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Объем / Кол-во')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Сохранить')),
        ],
      ),
    );

    if (saved == true) {
      _works[work] = {
        'price': double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0,
        'qty': double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1.0,
      };
      await Storage.saveWorks(_works);
      if (mounted) setState(() {});
    }
  }

  Future<void> _removeWork(String work) async {
    final oldData = _works[work];
    _works.remove(work);
    await Storage.saveWorks(_works);
    if (mounted) setState(() {});
    if (mounted && oldData != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Работа «$work» удалена'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              _works[work] = oldData;
              await Storage.saveWorks(_works);
              if (mounted) setState(() {});
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keys = _works.keys
        .where((w) => _query.isEmpty || w.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final orangeIcon = adaptOnTint(context, Colors.orange);
    final orangeTint = adaptTint(context, Colors.orange);

    return Scaffold(
      appBar: AppBar(title: const Text('Справочник работ')),
      floatingActionButton: FloatingActionButton(
        onPressed: _addWork,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Поиск работы',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadData,
              child: keys.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 200),
                        Center(child: Text('Ничего не найдено')),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                      children: keys.map((work) {
                        final data = _works[work];
                        final price = (data['price'] as num?)?.toDouble() ?? 0.0;
                        final qty = (data['qty'] as num?)?.toDouble() ?? 1.0;
                        final total = price * qty;

                        return Dismissible(
                          key: ValueKey(work),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: Colors.red,
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) => _removeWork(work),
                          child: Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: adaptNeutralBorder(context)),
                            ),
                            child: ListTile(
                              leading: Icon(Icons.handyman, color: orangeIcon, size: 28),
                              title: Text(work, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '$price ₽ × $qty = ${total.toStringAsFixed(0)} ₽',
                                style: TextStyle(color: adaptGreen(context)),
                              ),
                              trailing: IconButton(
                                icon: Icon(Icons.edit, color: adaptNeutralFg(context)),
                                onPressed: () => _editWork(work),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../pdf_service.dart';
import '../utils.dart';

class SummaryScreen extends StatefulWidget {
  final Project project;
  const SummaryScreen({super.key, required this.project});
  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  List<HistoryItem> _history = [];
  List<Room> _rooms = [];
  bool _isPro = false;
  double _deliveryCost = 0.0;
  late TextEditingController _deliveryCtrl;
  
  Map<String, double> _prices = {};
  double _markup = 0.0;
  Map<String, dynamic> _globalWorks = {};
  List<Map<String, dynamic>> _projectWorks = [];
  List<SavedEstimate> _savedEstimates = [];

  @override
  void initState() {
    super.initState();
    _deliveryCtrl = TextEditingController();
    _loadData();
  }

  Future<void> _loadData() async {
    final r = await Storage.getRooms(widget.project.id);
    final h = await Storage.getAllHistoryForProject(widget.project.id);
    final p = await Storage.getIsPro();
    final prices = await Storage.getMaterialPrices();
    final markup = await Storage.getMarkup();
    final gWorks = await Storage.getWorks();
    final pWorks = await Storage.getProjectWorks(widget.project.id);
    final dCost = await Storage.getDeliveryCost(widget.project.id);
    final savedEst = await Storage.getSavedEstimates(widget.project.id);

    if (mounted) {
      setState(() {
        _rooms = r; _history = h; _isPro = p; _prices = prices;
        _markup = markup; _globalWorks = gWorks; _projectWorks = pWorks;
        _deliveryCost = dCost; _deliveryCtrl.text = dCost > 0 ? dCost.toString() : '';
        _savedEstimates = savedEst;
      });
    }
  }

  Future<void> _addWork() async {
    bool isManual = false;
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');

    final added = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Добавить работу'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('Ввести вручную (с поиском)'),
                    value: isManual,
                    onChanged: (v) => setDialogState(() => isManual = v),
                  ),
                  if (!isManual)
                    DropdownButtonFormField<String>(
                      value: null,
                      decoration: const InputDecoration(labelText: 'Выбрать из справочника'),
                      items: _globalWorks.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() {
                            nameCtrl.text = v;
                            priceCtrl.text = (_globalWorks[v]['price'] ?? 0).toString();
                          });
                        }
                      },
                    )
                  else
                    DropdownMenu<String>(
                      controller: nameCtrl,
                      requestFocusOnTap: true,
                      expandedInsets: EdgeInsets.zero,
                      label: const Text('Название (с ед. изм.)'),
                      onSelected: (String? value) {
                        if (value != null) {
                          nameCtrl.text = value;
                          priceCtrl.text = (_globalWorks[value]['price'] ?? 0).toString();
                        }
                      },
                      dropdownMenuEntries: _globalWorks.keys.map<DropdownMenuEntry<String>>((String value) {
                        return DropdownMenuEntry<String>(value: value, label: value);
                      }).toList(),
                    ),
                  const SizedBox(height: 10),
                  TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Цена за ед. (₽)')),
                  const SizedBox(height: 10),
                  TextField(controller: qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Объем / Кол-во')),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
              ElevatedButton(onPressed: () { if (nameCtrl.text.trim().isNotEmpty) Navigator.pop(c, true); }, child: const Text('Добавить')),
            ],
          );
        }
      ),
    );

    if (added == true) {
      final name = nameCtrl.text.trim();
      final price = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1.0;
      
      _projectWorks.add({'name': name, 'price': price, 'qty': qty});
      await Storage.saveProjectWorks(widget.project.id, _projectWorks);

      if (!_globalWorks.containsKey(name)) {
        _globalWorks[name] = {'price': price, 'qty': 1.0};
        await Storage.saveWorks(_globalWorks);
      }
      if (mounted) setState(() {});
    }
  }

  Future<void> _saveSnapshot(double totalAmount, double matTotal, double workTotal) async {
    final est = SavedEstimate(
      id: const Uuid().v4(),
      projectId: widget.project.id,
      date: DateTime.now().toString().substring(0, 16),
      totalAmount: totalAmount,
      deliveryCost: _deliveryCost,
      materialsTotal: matTotal,
      worksTotal: workTotal,
      history: _history,
      projectWorks: _projectWorks,
    );
    await Storage.saveEstimate(widget.project.id, est);
    _loadData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Смета сохранена в историю!')));
  }

  void _showEstimateDetails(SavedEstimate est) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            Text('Смета от ${est.date}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Материалы:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ...est.history.expand((h) => h.materials).map((m) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text('• ${m.name}: ${m.qty.toStringAsFixed(2)} ${m.unit}'),
            )),
            if (est.projectWorks.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Работы:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ...est.projectWorks.map((w) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• ${w['name']}: ${w['qty']} x ${w['price']} ₽'),
              )),
            ],
            const SizedBox(height: 20),
            const Divider(),
            Text('Итого к оплате: ${formatNum(est.totalAmount)} ₽', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _restoreEstimate(est, widget.project.id),
              icon: const Icon(Icons.restore),
              label: const Text('Восстановить в текущий объект'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _copyToAnotherProject(est),
              icon: const Icon(Icons.copy),
              label: const Text('Скопировать в другой объект'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restoreEstimate(SavedEstimate est, String targetProjectId) async {
    final newRoom = Room(id: const Uuid().v4(), projectId: targetProjectId, name: 'Копия сметы ${est.date}');
    await Storage.addRoom(newRoom);

    for (var item in est.history) {
      final newItem = HistoryItem(
        id: const Uuid().v4(), roomId: newRoom.id,
        calculatorName: item.calculatorName, resultText: item.resultText,
        date: DateTime.now().toString().substring(0, 16), inputs: item.inputs, materials: item.materials,
      );
      await Storage.saveHistory(newItem);
    }

    if (est.projectWorks.isNotEmpty) {
      if (targetProjectId == widget.project.id) {
        _projectWorks.addAll(est.projectWorks);
        await Storage.saveProjectWorks(targetProjectId, _projectWorks);
      } else {
        final existingWorks = await Storage.getProjectWorks(targetProjectId);
        existingWorks.addAll(est.projectWorks);
        await Storage.saveProjectWorks(targetProjectId, existingWorks);
      }
    }

    if (mounted) Navigator.pop(context); 
    if (targetProjectId == widget.project.id) _loadData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Смета успешно восстановлена!')));
  }

  Future<void> _copyToAnotherProject(SavedEstimate est) async {
    final allProjects = await Storage.getProjects();
    final otherProjects = allProjects.where((p) => p.id != widget.project.id).toList();

    if (otherProjects.isEmpty) {
      final nameCtrl = TextEditingController();
      final create = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Нет других объектов'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('У вас пока только один объект. Хотите создать новый для копирования сметы?'),
              const SizedBox(height: 10),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Название нового объекта')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
            ElevatedButton(
              onPressed: () { if (nameCtrl.text.trim().isNotEmpty) Navigator.pop(c, true); },
              child: const Text('Создать и скопировать'),
            ),
          ],
        ),
      );

      if (create == true) {
        final newProject = Project(
          id: const Uuid().v4(),
          name: nameCtrl.text.trim(),
          clientName: 'Не указан',
          address: 'Не указан',
          phone: 'Не указан',
        );
        await Storage.addProject(newProject);
        if (mounted) Navigator.pop(context); 
        await _restoreEstimate(est, newProject.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Смета успешно скопирована в новый объект!')));
        }
      }
      return;
    }

    final targetProject = await showDialog<Project>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Куда скопировать смету?'),
        children: otherProjects.map((p) => SimpleDialogOption(
          onPressed: () => Navigator.pop(c, p),
          child: Text(p.name),
        )).toList(),
      ),
    );

    if (targetProject != null) {
      await _restoreEstimate(est, targetProject.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    double matBaseCost = 0;
    double matSellCost = 0;
    
    for (var item in _history) {
      for (var mat in item.materials) {
        final base = _prices[mat.name] ?? 0.0;
        final sell = base * (1 + _markup / 100);
        matBaseCost += base * mat.qty;
        matSellCost += sell * mat.qty;
      }
    }
    final matProfit = matSellCost - matBaseCost;
    double worksTotal = 0;
    for (var w in _projectWorks) { worksTotal += (w['price'] as double) * (w['qty'] as double); }
    final totalAmount = matSellCost + worksTotal + _deliveryCost;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Смета по объекту'),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.save, color: Colors.green),
              tooltip: 'Сохранить смету в историю',
              onPressed: () => _saveSnapshot(totalAmount, matSellCost, worksTotal),
            ),
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.list_alt, color: Colors.blue),
              tooltip: 'Заявка на материалы (без цен)',
              onPressed: () async {
                try { await PdfService.generateMaterialRequest(widget.project, _history, _rooms); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e'))); }
              },
            ),
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
              tooltip: 'КП (с ценами)',
              onPressed: () async {
                if (!_isPro) { showDialog(context: context, builder: (c) => AlertDialog(title: const Text('PDF доступен в Pro'), content: const Text('Включите Pro в настройках.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('ОК'))])); return; }
                try { await PdfService.generatePurchaseRequest(widget.project, _history, _rooms, _deliveryCost); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e'))); }
              },
            )
        ],
      ),
      body: _history.isEmpty 
        ? const Center(child: Text('В этом проекте еще нет расчетов.'))
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _deliveryCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Стоимость доставки (₽)',
                  prefixIcon: Icon(Icons.local_shipping),
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) {
                  final val = double.tryParse(v.replaceAll(',', '.')) ?? 0.0;
                  setState(() => _deliveryCost = val);
                  Storage.saveDeliveryCost(widget.project.id, val);
                },
              ),
              const SizedBox(height: 20),

              ..._rooms.map((room) {
                final roomHistory = _history.where((h) => h.roomId == room.id).toList();
                if (roomHistory.isEmpty) return const SizedBox.shrink();
                return Card(
                  elevation: 0, margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade300)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                        child: Row(children: [const Icon(Icons.layers, color: Colors.blue), const SizedBox(width: 8), Text(room.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue))]),
                      ),
                      ...roomHistory.map((h) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.check_circle, color: Colors.green),
                              title: Text(h.calculatorName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(h.date, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: h.materials.map((m) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                    Text('• ${m.name}', style: const TextStyle(fontSize: 14)),
                                    Text('${m.qty.toStringAsFixed(2)} ${m.unit}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ]),
                                )).toList(),
                              ),
                            ),
                            const Divider(),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                );
              }),

              Card(
                elevation: 0, color: Colors.orange.shade50,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.orange.shade200)),
                child: Column(
                  children: [
                    ListTile(title: const Text('Работы на объекте', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)), trailing: IconButton(icon: const Icon(Icons.add_circle, color: Colors.orange), onPressed: _addWork)),
                    if (_projectWorks.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Нет добавленных работ'))
                    else ..._projectWorks.asMap().entries.map((entry) {
                        final idx = entry.key; final w = entry.value;
                        final total = (w['price'] as double) * (w['qty'] as double);
                        return ListTile(
                          leading: const Icon(Icons.handyman, color: Colors.orange),
                          title: Text(w['name']),
                          subtitle: Text('${formatNum(w['price'])} ₽ × ${w['qty']} = ${formatNum(total)} ₽'),
                          trailing: IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.grey), onPressed: () async {
                            _projectWorks.removeAt(idx); await Storage.saveProjectWorks(widget.project.id, _projectWorks); if (mounted) setState(() {});
                          }),
                        );
                      }).toList(),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Card(
                elevation: 0, color: Colors.grey.shade100,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade400)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(children: [Icon(Icons.lock, size: 16, color: Colors.grey), SizedBox(width: 8), Text('Ваша прибыль (не попадет в PDF)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))]),
                      const Divider(),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Закуп материалов:'), Text('${formatNum(matBaseCost)} ₽')]),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Продажа материалов (с наценкой):'), Text('${formatNum(matSellCost)} ₽')]),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Прибыль с материалов:', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)), Text('+${formatNum(matProfit)} ₽', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))]),
                      const Divider(),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Работы (клиенту):'), Text('${formatNum(worksTotal)} ₽')]),
                      const SizedBox(height: 10),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('ИТОГО К ОПЛАТЕ КЛИЕНТОМ:', style: TextStyle(fontWeight: FontWeight.bold)), Text('${formatNum(totalAmount)} ₽', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue))]),
                    ],
                  ),
                ),
              ),
              
              if (_savedEstimates.isNotEmpty) ...[
                const SizedBox(height: 30),
                const Text('История сохраненных смет', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ..._savedEstimates.reversed.map((est) => Dismissible(
                  key: ValueKey(est.id),
                  direction: DismissDirection.endToStart,
                  background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), color: Colors.red, child: const Icon(Icons.delete, color: Colors.white)),
                  onDismissed: (_) async {
                    await Storage.deleteEstimate(widget.project.id, est.id);
                    if (mounted) _loadData();
                  },
                  child: Card(
                    elevation: 0, margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                    child: ListTile(
                      onTap: () {
                        if (est.history.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Эта смета пустая (сохранена в старой версии). Удалите её свайпом влево.')));
                          return;
                        }
                        _showEstimateDetails(est);
                      },
                      leading: const Icon(Icons.history, color: Colors.blue),
                      title: Text('Смета от ${est.date}'),
                      subtitle: Text('Материалы: ${formatNum(est.materialsTotal)} ₽ + Работы: ${formatNum(est.worksTotal)} ₽'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${formatNum(est.totalAmount)} ₽', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 16)),
                          const SizedBox(width: 5),
                          const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                )),
              ],
              const SizedBox(height: 40),
            ],
          ),
    );
  }
}
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../pdf_service.dart';
import '../utils.dart';

class PdfPreviewScreen extends StatelessWidget {
  final Uint8List bytes;
  final String filename;
  const PdfPreviewScreen({super.key, required this.bytes, required this.filename});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Предпросмотр PDF'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Отправить',
            onPressed: () async {
              await Printing.sharePdf(bytes: bytes, filename: filename);
            },
          )
        ],
      ),
      body: PdfPreview(
        build: (format) async => bytes,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        useActions: false,
      ),
    );
  }
}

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
  late TextEditingController _markupCtrl;

  Map<String, dynamic> _globalWorks = {};
  List<Map<String, dynamic>> _projectWorks = [];
  List<SavedEstimate> _savedEstimates = [];

  @override
  void initState() {
    super.initState();
    _deliveryCtrl = TextEditingController();
    _markupCtrl = TextEditingController();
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
        _rooms = r;
        _history = h;
        _isPro = p;
        _prices = prices;
        _markup = markup;
        _markupCtrl.text = markup > 0 ? markup.toStringAsFixed(1) : '0';
        _globalWorks = gWorks;
        _projectWorks = pWorks;
        _deliveryCost = dCost;
        _deliveryCtrl.text = dCost > 0 ? dCost.toString() : '';
        _savedEstimates = savedEst;
      });
    }
  }

  double _clientPriceFor(String materialName) {
    final base = _prices[materialName] ?? 0.0;
    return base * (1 + _markup / 100);
  }

  Future<void> _addWork() async {
    bool isManual = false;
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');

    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Добавить работу', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ввести вручную (с поиском)'),
                    value: isManual,
                    onChanged: (v) => setSheetState(() => isManual = v),
                  ),
                  if (!isManual)
                    DropdownButtonFormField<String>(
                      value: null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Выбрать из справочника'),
                      items: _globalWorks.keys
                          .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setSheetState(() {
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
                      dropdownMenuEntries: _globalWorks.keys
                          .map<DropdownMenuEntry<String>>((String value) => DropdownMenuEntry(value: value, label: value))
                          .toList(),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Цена за ед. (₽)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Объем / Кол-во'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Объём указывайте в тех же единицах, что в названии работы.',
                    style: TextStyle(fontSize: 11, color: adaptSecondaryText(context)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(sheetCtx, false), child: const Text('Отмена')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (nameCtrl.text.trim().isNotEmpty) Navigator.pop(sheetCtx, true);
                        },
                        child: const Text('Добавить'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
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

  Future<void> _editWork(int index) async {
    final w = _projectWorks[index];
    final nameCtrl = TextEditingController(text: w['name'].toString());
    final priceCtrl = TextEditingController(text: (w['price'] as num?)?.toString() ?? '0');
    final qtyCtrl = TextEditingController(text: (w['qty'] as num?)?.toString() ?? '1');

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Редактировать работу'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, readOnly: true, decoration: const InputDecoration(labelText: 'Название работы')),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Цена за ед. (₽)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Количество / Объем'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Сохранить')),
        ],
      ),
    );

    if (saved == true) {
      _projectWorks[index] = {
        'name': w['name'],
        'price': double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0,
        'qty': double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1.0,
      };
      await Storage.saveProjectWorks(widget.project.id, _projectWorks);
      if (mounted) setState(() {});
    }
  }

  Future<void> _removeWork(int index) async {
    final removed = _projectWorks[index];
    _projectWorks.removeAt(index);
    await Storage.saveProjectWorks(widget.project.id, _projectWorks);
    if (mounted) setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Работа «${removed['name']}» удалена'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              _projectWorks.insert(index, removed);
              await Storage.saveProjectWorks(widget.project.id, _projectWorks);
              if (mounted) setState(() {});
            },
          ),
        ),
      );
    }
  }

  Future<void> _editMaterial(HistoryItem h, MaterialItem m) async {
    final qtyCtrl = TextEditingController(text: m.qty.toString());
    final currentClientPrice = _clientPriceFor(m.name);
    final priceCtrl = TextEditingController(text: currentClientPrice.toStringAsFixed(2));

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(m.name),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: TextEditingController(text: m.name), readOnly: true, decoration: const InputDecoration(labelText: 'Материал')),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Количество (${m.unit})'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Цена для клиента за ед. (₽)'),
              ),
              const SizedBox(height: 8),
              const Text('Изменение цены влияет на все расчёты с этим материалом.', style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Сохранить')),
        ],
      ),
    );

    if (saved == true) {
      final newQty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? m.qty;
      final newClientPrice = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? currentClientPrice;

      if (newClientPrice != currentClientPrice) {
        final newBase = _markup != 0 ? newClientPrice / (1 + _markup / 100) : newClientPrice;
        _prices[m.name] = newBase;
        await Storage.saveMaterialPrices(_prices);
      }

      final newMaterials = h.materials.map((e) {
        if (e.name == m.name && e.unit == m.unit) return MaterialItem(name: e.name, qty: newQty, unit: e.unit);
        return e;
      }).toList();

      final newItem = HistoryItem(
        id: h.id,
        roomId: h.roomId,
        calculatorName: h.calculatorName,
        resultText: h.resultText,
        date: h.date,
        inputs: h.inputs,
        materials: newMaterials,
      );
      await Storage.saveHistory(newItem);
      if (mounted) _loadData();
    }
  }

  Future<void> _addMaterialToHistory(HistoryItem h) async {
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'шт');
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();

    final added = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Добавить материал в расчёт'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Название материала')),
              const SizedBox(height: 10),
              TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Ед. измерения (шт, м², кг...)')),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Количество'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Цена для клиента за ед. (₽)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) Navigator.pop(c, true);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );

    if (added == true) {
      final name = nameCtrl.text.trim();
      final unit = unitCtrl.text.trim().isEmpty ? 'шт' : unitCtrl.text.trim();
      final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1.0;
      final clientPrice = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0.0;

      if (!_prices.containsKey(name) || _prices[name] == 0) {
        final base = _markup != 0 ? clientPrice / (1 + _markup / 100) : clientPrice;
        _prices[name] = base;
        await Storage.saveMaterialPrices(_prices);
      }

      final newMaterials = [...h.materials, MaterialItem(name: name, qty: qty, unit: unit)];
      final newItem = HistoryItem(
        id: h.id,
        roomId: h.roomId,
        calculatorName: h.calculatorName,
        resultText: h.resultText,
        date: h.date,
        inputs: h.inputs,
        materials: newMaterials,
      );
      await Storage.saveHistory(newItem);
      if (mounted) _loadData();
    }
  }

  Future<void> _removeMaterial(HistoryItem h, MaterialItem m) async {
    final oldMaterials = List<MaterialItem>.from(h.materials);
    final newMaterials = h.materials.where((e) => !(e.name == m.name && e.unit == m.unit)).toList();
    final newItem = HistoryItem(
      id: h.id,
      roomId: h.roomId,
      calculatorName: h.calculatorName,
      resultText: h.resultText,
      date: h.date,
      inputs: h.inputs,
      materials: newMaterials,
    );
    await Storage.saveHistory(newItem);
    if (mounted) _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Материал «${m.name}» удалён'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              final restored = HistoryItem(
                id: h.id,
                roomId: h.roomId,
                calculatorName: h.calculatorName,
                resultText: h.resultText,
                date: h.date,
                inputs: h.inputs,
                materials: oldMaterials,
              );
              await Storage.saveHistory(restored);
              if (mounted) _loadData();
            },
          ),
        ),
      );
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
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Смета сохранена в историю!')),
      );
    }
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
            Text(
              'Итого к оплате: ${formatNum(est.totalAmount)} ₽',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: adaptOnTint(context, Colors.blue)),
            ),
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
        id: const Uuid().v4(),
        roomId: newRoom.id,
        calculatorName: item.calculatorName,
        resultText: item.resultText,
        date: DateTime.now().toString().substring(0, 16),
        inputs: item.inputs,
        materials: item.materials,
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
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) Navigator.pop(c, true);
              },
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
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Смета успешно скопирована в новый объект!')));
      }
      return;
    }

    final targetProject = await showDialog<Project>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Куда скопировать смету?'),
        children: otherProjects.map((p) => SimpleDialogOption(onPressed: () => Navigator.pop(c, p), child: Text(p.name))).toList(),
      ),
    );

    if (targetProject != null) await _restoreEstimate(est, targetProject.id);
  }

  Future<void> _generatePdfWithCheck() async {
    final issues = <String>[];
    for (var item in _history) {
      for (var mat in item.materials) {
        final base = _prices[mat.name] ?? 0.0;
        if (base == 0) issues.add('Материал «${mat.name}»: цена 0');
        if (mat.qty == 0) issues.add('Материал «${mat.name}»: количество 0');
      }
    }
    for (var w in _projectWorks) {
      final price = (w['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (w['qty'] as num?)?.toDouble() ?? 0.0;
      if (price == 0) issues.add('Работа «${w['name']}»: цена 0');
      if (qty == 0) issues.add('Работа «${w['name']}»: количество 0');
    }
    if (_markup == 0) issues.add('Наценка на материалы 0%');

    if (issues.isEmpty) {
      await _generatePdf();
      return;
    }

    final proceed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Есть нулевые значения'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Перед формированием КП проверьте и исправьте (цены видны прямо в списке):'),
              const SizedBox(height: 8),
              ...issues.map((e) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $e'))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Исправить')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Всё равно сформировать')),
        ],
      ),
    );
    if (proceed == true) await _generatePdf();
  }

  Future<void> _generatePdf() async {
    if (!_isPro) {
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('PDF доступен в Pro'),
          content: const Text('Включите Pro в настройках.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('ОК'))],
        ),
      );
      return;
    }
    try {
      final bytes = await PdfService.generatePurchaseRequestBytes(widget.project, _history, _rooms, _deliveryCost);
      final safeName = widget.project.clientName.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
      final fileName = safeName.isNotEmpty ? 'КП_$safeName.pdf' : 'КП_${widget.project.name}.pdf';
      if (mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => PdfPreviewScreen(bytes: bytes, filename: fileName)));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  Future<void> _previewMaterialRequest() async {
    try {
      final bytes = await PdfService.generateMaterialRequestBytes(widget.project, _history, _rooms);
      final safeName = widget.project.name.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
      final fileName = safeName.isNotEmpty ? 'Заявка_$safeName.pdf' : 'Заявка_на_материалы.pdf';
      if (mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => PdfPreviewScreen(bytes: bytes, filename: fileName)));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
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
    for (var w in _projectWorks) {
      worksTotal += (w['price'] as double) * (w['qty'] as double);
    }
    final totalAmount = matSellCost + worksTotal + _deliveryCost;
    final marginPercent = totalAmount > 0 ? (matProfit / totalAmount * 100) : 0.0;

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
              onPressed: _previewMaterialRequest,
            ),
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
              tooltip: 'КП (с ценами)',
              onPressed: _generatePdfWithCheck,
            ),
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
                  ),
                  onChanged: (v) {
                    final val = double.tryParse(v.replaceAll(',', '.')) ?? 0.0;
                    setState(() => _deliveryCost = val);
                    Storage.saveDeliveryCost(widget.project.id, val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _markupCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Наценка на материалы (%)',
                    prefixIcon: Icon(Icons.trending_up),
                  ),
                  onChanged: (v) {
                    final val = double.tryParse(v.replaceAll(',', '.')) ?? 0.0;
                    setState(() => _markup = val);
                    Storage.saveMarkup(val);
                  },
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: adaptTint(context, Colors.blue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: adaptTintBorder(context, Colors.blue)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Сводка по объекту',
                          style: TextStyle(fontWeight: FontWeight.bold, color: adaptOnTint(context, Colors.blue)),
                        ),
                        const SizedBox(height: 6),
                        _summaryRow(context, 'Материалы (продажа)', '${formatNum(matSellCost)} ₽'),
                        _summaryRow(context, 'Работы', '${formatNum(worksTotal)} ₽'),
                        _summaryRow(context, 'Доставка', '${formatNum(_deliveryCost)} ₽'),
                        _summaryRow(context, 'Наценка', '${_markup.toStringAsFixed(1)}%'),
                        _summaryRow(context, 'Маржа с материалов', '${marginPercent.toStringAsFixed(1)}%'),
                        Divider(color: adaptTintBorder(context, Colors.blue)),
                        _summaryRow(context, 'ИТОГО', '${formatNum(totalAmount)} ₽', bold: true),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                ..._rooms.map((room) {
                  final roomHistory = _history.where((h) => h.roomId == room.id).toList();
                  if (roomHistory.isEmpty) return const SizedBox.shrink();
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: adaptTintBorder(context, Colors.blue)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16.0),
                          decoration: BoxDecoration(
                            color: adaptTint(context, Colors.blue),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          child: Row(children: [
                            Icon(Icons.layers, color: adaptOnTint(context, Colors.blue)),
                            const SizedBox(width: 8),
                            Text(
                              room.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: adaptOnTint(context, Colors.blue),
                              ),
                            ),
                          ]),
                        ),
                        ...roomHistory.map((h) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.check_circle, color: Colors.green),
                                title: Text(h.calculatorName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(h.date, style: TextStyle(fontSize: 10, color: adaptSecondaryText(context))),
                                trailing: IconButton(
                                  icon: Icon(Icons.add, color: adaptOnTint(context, Colors.blue)),
                                  tooltip: 'Добавить материал',
                                  onPressed: () => _addMaterialToHistory(h),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: h.materials.map((m) {
                                    final price = _clientPriceFor(m.name);
                                    final sum = price * m.qty;
                                    final isZero = price == 0 || m.qty == 0;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('• ${m.name}', style: const TextStyle(fontSize: 14)),
                                                Text(
                                                  isZero
                                                      ? 'Цена 0 ₽ × ${m.qty.toStringAsFixed(2)} ${m.unit} = ${formatNum(sum)} ₽'
                                                      : '${formatNum(price)} ₽ × ${m.qty.toStringAsFixed(2)} ${m.unit} = ${formatNum(sum)} ₽',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: isZero ? Colors.red : adaptSecondaryText(context),
                                                    fontWeight: isZero ? FontWeight.bold : FontWeight.normal,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.edit, size: 18, color: Colors.blue),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _editMaterial(h, m),
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _removeMaterial(h, m),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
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
                  elevation: 0,
                  color: adaptTint(context, Colors.orange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: adaptTintBorder(context, Colors.orange)),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(
                          'Работы на объекте',
                          style: TextStyle(fontWeight: FontWeight.bold, color: adaptOnTint(context, Colors.orange)),
                        ),
                        trailing: IconButton(
                          icon: Icon(Icons.add_circle, color: adaptOnTint(context, Colors.orange)),
                          onPressed: _addWork,
                        ),
                      ),
                      if (_projectWorks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('Нет добавленных работ', style: TextStyle(color: adaptSecondaryText(context))),
                        )
                      else
                        ..._projectWorks.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final w = entry.value;
                          final total = (w['price'] as double) * (w['qty'] as double);
                          return ListTile(
                            leading: Icon(Icons.handyman, color: adaptOnTint(context, Colors.orange)),
                            title: Text(w['name']),
                            subtitle: Text('${formatNum(w['price'])} ₽ × ${w['qty']} = ${formatNum(total)} ₽'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                  onPressed: () => _editWork(idx),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, size: 20, color: Colors.grey),
                                  onPressed: () => _removeWork(idx),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Card(
                  elevation: 0,
                  color: adaptNeutralBg(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: adaptNeutralBorder(context)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.lock, size: 16, color: adaptNeutralFg(context)),
                          const SizedBox(width: 8),
                          Text(
                            'Ваша прибыль (не попадет в PDF)',
                            style: TextStyle(fontWeight: FontWeight.bold, color: adaptNeutralFg(context)),
                          ),
                        ]),
                        const Divider(),
                        _summaryRow(context, 'Закуп материалов:', '${formatNum(matBaseCost)} ₽'),
                        _summaryRow(context, 'Продажа материалов (с наценкой):', '${formatNum(matSellCost)} ₽'),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Прибыль с материалов:',
                              style: TextStyle(color: adaptGreen(context), fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '+${formatNum(matProfit)} ₽',
                              style: TextStyle(color: adaptGreen(context), fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const Divider(),
                        _summaryRow(context, 'Работы (клиенту):', '${formatNum(worksTotal)} ₽'),
                        _summaryRow(context, 'Доставка:', '${formatNum(_deliveryCost)} ₽'),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('ИТОГО К ОПЛАТЕ КЛИЕНТОМ:', style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(
                              '${formatNum(totalAmount)} ₽',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: adaptOnTint(context, Colors.blue)),
                            ),
                          ],
                        ),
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
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) async {
                          await Storage.deleteEstimate(widget.project.id, est.id);
                          if (mounted) _loadData();
                        },
                        child: Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: adaptNeutralBorder(context)),
                          ),
                          child: ListTile(
                            onTap: () {
                              if (est.history.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Эта смета пустая. Удалите её свайпом влево.')));
                                return;
                              }
                              _showEstimateDetails(est);
                            },
                            leading: Icon(Icons.history, color: adaptOnTint(context, Colors.blue)),
                            title: Text('Смета от ${est.date}'),
                            subtitle: Text('Материалы: ${formatNum(est.materialsTotal)} ₽ + Работы: ${formatNum(est.worksTotal)} ₽'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${formatNum(est.totalAmount)} ₽',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: adaptOnTint(context, Colors.blue), fontSize: 16),
                                ),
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

  Widget _summaryRow(BuildContext context, String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal))),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
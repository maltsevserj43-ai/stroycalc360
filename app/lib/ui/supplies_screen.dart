import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'supply_calendar_screen.dart';

class SuppliesScreen extends StatefulWidget {
  final Project project;
  const SuppliesScreen({super.key, required this.project});
  @override
  State<SuppliesScreen> createState() => _SuppliesScreenState();
}

class _SuppliesScreenState extends State<SuppliesScreen> {
  List<SupplyItem> _items = [];
  bool _isPro = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await Storage.getIsPro();
    final items = await Storage.syncSuppliesWithEstimate(widget.project.id);
    if (mounted) {
      setState(() {
        _isPro = p;
        _items = items;
        _loading = false;
      });
    }
  }

  Future<void> _requirePro() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Доступно в Pro'),
        content: const Text('Контроль поставок доступен в Pro-версии.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно')),
        ],
      ),
    );
  }

  Future<void> _editItem(SupplyItem item) async {
    if (!_isPro) { await _requirePro(); return; }
    final orderedCtrl = TextEditingController(
        text: item.ordered == 0 ? '' : item.ordered.toStringAsFixed(2));
    final deliveredCtrl = TextEditingController(
        text: item.delivered == 0 ? '' : item.delivered.toStringAsFixed(2));
    final dateCtrl = TextEditingController(text: item.deliveryDate ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(item.materialName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Нужно: ${item.need.toStringAsFixed(2)} ${item.unit}',
                  style: TextStyle(color: adaptSecondaryText(c), fontSize: 12)),
              const SizedBox(height: 12),
              TextField(
                controller: orderedCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Заказано (${item.unit})',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: deliveredCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Доставлено (${item.unit})',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dateCtrl,
                decoration: const InputDecoration(
                  labelText: 'Дата поставки (дд.мм.гггг, опционально)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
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
    if (saved != true) return;

    final ordered = double.tryParse(orderedCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final delivered = double.tryParse(deliveredCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final date = dateCtrl.text.trim().isEmpty ? null : dateCtrl.text.trim();

    await Storage.saveSupply(item.copyWith(
      ordered: ordered,
      delivered: delivered,
      deliveryDate: date,
      clearDate: date == null,
    ));
    _load();
  }

  String _summary() {
    final needItems = _items.where((s) => s.need > 0).toList();
    if (needItems.isEmpty) return 'Нет позиций для поставки';
    final done = needItems.where((s) => s.isDelivered).length;
    final notOrdered = needItems
        .where((s) => s.ordered == 0 && s.delivered < s.need && !s.isInTransit)
        .length;
    final inTransit = needItems.where((s) => s.isInTransit).length;
    final partial = needItems
        .where((s) => !s.isDelivered && !s.isInTransit && s.ordered > 0)
        .length;
    if (done == needItems.length) return 'Все позиции доставлены. Замечаний нет.';
    final parts = <String>[];
    if (notOrdered > 0) parts.add('не заказано: $notOrdered');
    if (inTransit > 0) parts.add('в пути: $inTransit');
    if (partial > 0) parts.add('недовоз: $partial');
    return 'Обратите внимание: ${parts.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final needItems = _items.where((s) => s.need > 0).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Поставки по объекту'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Календарь поставок',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SupplyCalendarScreen(projectId: widget.project.id),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Обновить из сметы',
            onPressed: _load,
          ),
        ],
      ),
      body: needItems.isEmpty
          ? Center(
              child: Text(
                'Нет материалов в смете.\nСначала добавьте расчёты.',
                textAlign: TextAlign.center,
                style: TextStyle(color: secondary),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _summaryCard(context),
                const SizedBox(height: 16),
                ...needItems.map((item) => _itemCard(context, item)),
              ],
            ),
    );
  }

  Widget _summaryCard(BuildContext context) {
    final text = _summary();
    final isOk = text.startsWith('Все позиции доставлены');
    final base = isOk ? Colors.green : Colors.orange;
    final tint = adaptTint(context, base);
    final border = adaptTintBorder(context, base);
    final fg = adaptOnTint(context, base);
    final icon = isOk ? Icons.check_circle_outline : Icons.info_outline;
    return Card(
      elevation: 0,
      color: tint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: TextStyle(color: fg, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(BuildContext context, SupplyItem item) {
    MaterialColor statusColor;
    String statusLabel;
    if (item.isDelivered) {
      statusColor = Colors.green;
      statusLabel = 'Доставлено';
    } else if (item.isInTransit) {
      statusColor = Colors.orange;
      statusLabel = 'В пути';
    } else if (item.ordered > 0) {
      statusColor = Colors.blue;
      statusLabel = 'Заказано частично';
    } else {
      statusColor = Colors.grey;
      statusLabel = 'Не заказано';
    }
    final fg = adaptOnTint(context, statusColor);
    final secondary = adaptSecondaryText(context);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: adaptNeutralBorder(context)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _editItem(item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(item.materialName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: adaptTint(context, statusColor),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: adaptTintBorder(context, statusColor)),
                    ),
                    child: Text(statusLabel,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: fg)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _metric(context, 'Нужно', '${item.need.toStringAsFixed(2)} ${item.unit}')),
                  Expanded(child: _metric(context, 'Заказано', item.ordered > 0 ? '${item.ordered.toStringAsFixed(2)}' : '—')),
                  Expanded(child: _metric(context, 'Доставлено', item.delivered > 0 ? '${item.delivered.toStringAsFixed(2)}' : '—')),
                ],
              ),
              if (item.deliveryDate != null && item.deliveryDate!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.event, size: 14, color: secondary),
                    const SizedBox(width: 4),
                    Text('План. дата: ${item.deliveryDate}',
                        style: TextStyle(fontSize: 12, color: secondary)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    final secondary = adaptSecondaryText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: secondary)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';

class PaymentsScreen extends StatefulWidget {
  final Project project;
  const PaymentsScreen({super.key, required this.project});
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<ClientPayment> _payments = [];
  double _toPay = 0.0;
  bool _isPro = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await Storage.getIsPro();
    final payments = await Storage.getPayments(widget.project.id);
    final sum = await _computeToPay();
    if (mounted) {
      setState(() {
        _isPro = p;
        _payments = payments;
        _toPay = sum;
        _loading = false;
      });
    }
  }

  Future<double> _computeToPay() async {
    final saved = await Storage.getSavedEstimates(widget.project.id);
    if (saved.isNotEmpty) {
      saved.sort((a, b) => b.version.compareTo(a.version));
      return saved.first.totalAmount;
    }
    final history = await Storage.getAllHistoryForProject(widget.project.id);
    final prices = await Storage.getMaterialPrices();
    final markup = await Storage.getMarkup();
    final works = await Storage.getProjectWorks(widget.project.id);
    final delivery = await Storage.getDeliveryCost(widget.project.id);
    double mat = 0;
    for (var h in history) {
      for (var m in h.materials) {
        final base = prices[m.name] ?? 0.0;
        mat += base * (1 + markup / 100) * m.qty;
      }
    }
    double wrk = 0;
    for (var w in works) {
      wrk += ((w['price'] as num?)?.toDouble() ?? 0) * ((w['qty'] as num?)?.toDouble() ?? 1);
    }
    return mat + wrk + delivery;
  }

  Future<void> _requirePro() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Доступно в Pro'),
        content: const Text('Контроль поступлений от заказчика доступен в Pro-версии.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно')),
        ],
      ),
    );
  }

  Future<void> _addPayment() async {
    if (!_isPro) { await _requirePro(); return; }
    final amountCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
        text: '${DateTime.now().day.toString().padLeft(2, '0')}.${DateTime.now().month.toString().padLeft(2, '0')}.${DateTime.now().year}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Новое поступление'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Сумма (₽)', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dateCtrl,
              decoration: const InputDecoration(
                labelText: 'Дата (опционально)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(amountCtrl.text.replaceAll(',', '.')) ?? 0;
              if (val > 0) Navigator.pop(c, true);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final amount = double.tryParse(amountCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final date = dateCtrl.text.trim().isEmpty ? null : dateCtrl.text.trim();

    await Storage.savePayment(ClientPayment(
      id: const Uuid().v4(),
      projectId: widget.project.id,
      amount: amount,
      date: date,
    ));
    _load();
  }

  Future<void> _deletePayment(ClientPayment p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Удалить поступление?'),
        content: Text('Сумма ${formatNum(p.amount)} ₽ будет удалена.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await Storage.deletePayment(p.id);
    _load();
  }

  String _summary(double received, double remaining) {
    if (_toPay <= 0) return 'Сумма к оплате не задана. Сохраните смету или добавьте расчёты.';
    if (remaining <= 0) return 'Всё оплачено. Замечаний нет.';
    return 'Осталось получить ${formatNum(remaining)} ₽';
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final received = _payments.fold<double>(0, (s, p) => s + p.amount);
    final remaining = _toPay - received;
    final isOk = _toPay > 0 && remaining <= 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Поступления от заказчика')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPayment,
        backgroundColor: Colors.blue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Поступление'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Card(
            elevation: 0,
            color: adaptTint(context, Colors.blue),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: adaptTintBorder(context, Colors.blue)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('К оплате клиентом: ${formatNum(_toPay)} ₽',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: adaptOnTint(context, Colors.blue))),
                  const SizedBox(height: 6),
                  Text('Получено: ${formatNum(received)} ₽',
                      style: TextStyle(color: adaptOnTint(context, Colors.blue))),
                  const SizedBox(height: 6),
                  Text(
                    'Осталось получить: ${formatNum(remaining > 0 ? remaining : 0)} ₽',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: adaptOnTint(context, Colors.blue)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: adaptTint(context, isOk ? Colors.green : Colors.orange),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: adaptTintBorder(context, isOk ? Colors.green : Colors.orange)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(isOk ? Icons.check_circle_outline : Icons.info_outline,
                      color: adaptOnTint(context, isOk ? Colors.green : Colors.orange)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _summary(received, remaining),
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: adaptOnTint(context, isOk ? Colors.green : Colors.orange)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_payments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Поступлений ещё нет. Нажмите «Поступление», чтобы внести оплату.',
                style: TextStyle(color: secondary),
              ),
            )
          else
            ..._payments.map((p) => Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: adaptNeutralBorder(context)),
                  ),
                  child: ListTile(
                    leading: Icon(Icons.payments_outlined, color: adaptOnTint(context, Colors.blue)),
                    title: Text('${formatNum(p.amount)} ₽',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: p.date != null && p.date!.isNotEmpty
                        ? Text(p.date!, style: TextStyle(fontSize: 12, color: secondary))
                        : null,
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, color: adaptNeutralFg(context)),
                      onPressed: () => _deletePayment(p),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
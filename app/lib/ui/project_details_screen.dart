import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import '../pdf_service.dart';
import 'calculator_selector.dart';
import 'room_details_screen.dart';
import 'summary_screen.dart';
import 'acts_screen.dart';
import 'supplies_screen.dart';
import 'payments_screen.dart';

class ProjectDetailsScreen extends StatefulWidget {
  final Project project;
  const ProjectDetailsScreen({super.key, required this.project});
  @override
  State<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  List<Room> _rooms = [];
  late Project _currentProject;
  bool _isPro = false;

  @override
  void initState() {
    super.initState();
    _currentProject = widget.project;
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.getRooms(_currentProject.id);
    final p = await Storage.getIsPro();
    if (mounted) {
      setState(() {
        _rooms = r;
        _isPro = p;
      });
    }
  }

  Future<void> _reloadRooms() async {
    final r = await Storage.getRooms(_currentProject.id);
    if (mounted) setState(() => _rooms = r);
  }

  Future<void> _requirePro() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Доступно в Pro'),
        content: const Text('Эта функция доступна в Pro-версии. В период бета-теста включите Pro-переключатель в настройках.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно')),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  Future<void> _editProject() async {
    final name = TextEditingController(text: _currentProject.name);
    final client = TextEditingController(text: _currentProject.clientName);
    final address = TextEditingController(text: _currentProject.address);
    final phone = TextEditingController(text: _currentProject.phone);
    final clientInn = TextEditingController(text: _currentProject.clientInn);
    final passportSeries = TextEditingController(text: _currentProject.clientPassportSeries);
    final passportNumber = TextEditingController(text: _currentProject.clientPassportNumber);
    final passportIssuedBy = TextEditingController(text: _currentProject.clientPassportIssuedBy);
    final passportIssueDate = TextEditingController(text: _currentProject.clientPassportIssueDate);
    final regAddress = TextEditingController(text: _currentProject.clientRegistrationAddress);
    final clientEmail = TextEditingController(text: _currentProject.clientEmail);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать объект'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: 8),
              TextField(controller: client, decoration: const InputDecoration(labelText: 'Заказчик')),
              const SizedBox(height: 8),
              TextField(controller: address, decoration: const InputDecoration(labelText: 'Адрес')),
              const SizedBox(height: 8),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Телефон')),
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Реквизиты заказчика (для договора/акта)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 8),
              TextField(controller: clientInn, decoration: const InputDecoration(labelText: 'ИНН заказчика')),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: passportSeries, decoration: const InputDecoration(labelText: 'Серия паспорта'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: passportNumber, decoration: const InputDecoration(labelText: 'Номер паспорта'))),
              ]),
              const SizedBox(height: 8),
              TextField(controller: passportIssuedBy, decoration: const InputDecoration(labelText: 'Кем выдан')),
              const SizedBox(height: 8),
              TextField(controller: passportIssueDate, decoration: const InputDecoration(labelText: 'Дата выдачи')),
              const SizedBox(height: 8),
              TextField(controller: regAddress, decoration: const InputDecoration(labelText: 'Адрес регистрации')),
              const SizedBox(height: 8),
              TextField(controller: clientEmail, decoration: const InputDecoration(labelText: 'Email заказчика')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () async {
              final updated = _currentProject.copyWith(
                name: name.text,
                clientName: client.text,
                address: address.text,
                phone: phone.text,
                clientInn: clientInn.text,
                clientPassportSeries: passportSeries.text,
                clientPassportNumber: passportNumber.text,
                clientPassportIssuedBy: passportIssuedBy.text,
                clientPassportIssueDate: passportIssueDate.text,
                clientRegistrationAddress: regAddress.text,
                clientEmail: clientEmail.text,
              );
              await Storage.updateProject(updated);
              if (mounted) setState(() => _currentProject = updated);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAsTemplate() async {
    if (!_isPro) { await _requirePro(); return; }
    final nameCtrl = TextEditingController(text: _currentProject.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Сохранить как шаблон'),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Название шаблона')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Сохранить')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await Storage.saveProjectAsTemplate(nameCtrl.text.trim(), _currentProject);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Шаблон сохранён!')));
      }
    }
  }

  Future<void> _openMap() async {
    final query = Uri.encodeComponent('${_currentProject.address} ${_currentProject.name}'.trim());
    final url = Uri.parse('https://yandex.ru/maps/?text=$query');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Не удалось открыть карту')));
      }
    }
  }

  Future<void> _createContract() async {
    if (!_isPro) { await _requirePro(); return; }
    final saved = await Storage.getSavedEstimates(_currentProject.id);
    double sum = 0;
    if (saved.isNotEmpty) {
      saved.sort((a, b) => b.version.compareTo(a.version));
      sum = saved.first.totalAmount;
    } else {
      final history = await Storage.getAllHistoryForProject(_currentProject.id);
      final prices = await Storage.getMaterialPrices();
      final markup = await Storage.getMarkup();
      final works = await Storage.getProjectWorks(_currentProject.id);
      final delivery = await Storage.getDeliveryCost(_currentProject.id);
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
      sum = mat + wrk + delivery;
    }

    final terms = await Storage.getContractTerms(_currentProject.id);

    final numberCtrl = TextEditingController(
        text: _currentProject.contractNumber.isNotEmpty
            ? _currentProject.contractNumber
            : await Storage.nextContractNumber(_currentProject.id));
    final dateCtrl = TextEditingController(
        text: _currentProject.contractDate.isNotEmpty
            ? _currentProject.contractDate
            : _fmtDate(DateTime.now()));
    final objectNameCtrl = TextEditingController(text: terms.objectName);
    final objectAddressCtrl = TextEditingController(text: terms.objectAddress);
    final workDaysCtrl = TextEditingController(text: terms.workDays.toString());
    final warrantyCtrl = TextEditingController(text: terms.warrantyMonths.toString());
    final penaltyCtrl = TextEditingController(text: terms.penaltyPercent.toString());
    final penaltyMaxCtrl = TextEditingController(text: terms.penaltyMaxPercent.toString());
    final actSignCtrl = TextEditingController(text: terms.actSignDays.toString());
    final defectFixCtrl = TextEditingController(text: terms.defectFixDays.toString());
    final paymentCtrl = TextEditingController(text: terms.paymentTerms);

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Договор подряда'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: numberCtrl, decoration: const InputDecoration(labelText: 'Номер договора', isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Дата договора', isDense: true)),
              const SizedBox(height: 12),
              Text('Сумма по договору: ${formatNum(sum)} ₽', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('Объект', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(controller: objectNameCtrl, decoration: const InputDecoration(labelText: 'Наименование объекта', isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: objectAddressCtrl, decoration: const InputDecoration(labelText: 'Адрес объекта', isDense: true)),
              const SizedBox(height: 12),
              const Text('Существенные условия', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: TextField(controller: workDaysCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Срок работ, дней', isDense: true))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: warrantyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Гарантия, мес.', isDense: true))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: actSignCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Подписание акта, раб. дн.', isDense: true))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: defectFixCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Устранение замечаний, раб. дн.', isDense: true))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: penaltyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Неустойка, %/день', isDense: true))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: penaltyMaxCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Макс. неустойка, %', isDense: true))),
              ]),
              const SizedBox(height: 8),
              TextField(controller: paymentCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Порядок расчётов', isDense: true)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Сформировать')),
        ],
      ),
    );
    if (ok != true) return;

    final updatedTerms = ContractTerms(
      projectId: _currentProject.id,
      objectName: objectNameCtrl.text.trim(),
      objectAddress: objectAddressCtrl.text.trim(),
      workDays: int.tryParse(workDaysCtrl.text) ?? 30,
      warrantyMonths: int.tryParse(warrantyCtrl.text) ?? 12,
      penaltyPercent: double.tryParse(penaltyCtrl.text.replaceAll(',', '.')) ?? 0.1,
      penaltyMaxPercent: double.tryParse(penaltyMaxCtrl.text.replaceAll(',', '.')) ?? 10,
      actSignDays: int.tryParse(actSignCtrl.text) ?? 5,
      defectFixDays: int.tryParse(defectFixCtrl.text) ?? 10,
      paymentTerms: paymentCtrl.text.trim(),
    );
    await Storage.saveContractTerms(updatedTerms);

    final updated = _currentProject.copyWith(
      contractNumber: numberCtrl.text.trim(),
      contractDate: dateCtrl.text.trim(),
    );
    await Storage.updateProject(updated);
    if (mounted) setState(() => _currentProject = updated);

    try {
      final bytes = await PdfService.generateContractBytes(
        updated, numberCtrl.text.trim(), dateCtrl.text.trim(), sum, updatedTerms);
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(
              bytes: bytes,
              filename: 'Договор_${numberCtrl.text.trim().replaceAll(RegExp(r"[^\w\s]+"), '')}.pdf',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  Future<void> _createAppendix() async {
    if (!_isPro) { await _requirePro(); return; }
    if (_currentProject.contractNumber.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Сначала сформируйте договор (номер и дата)')),
        );
      }
      return;
    }
    try {
      final history = await Storage.getAllHistoryForProject(_currentProject.id);
      final rooms = await Storage.getRooms(_currentProject.id);
      final delivery = await Storage.getDeliveryCost(_currentProject.id);
      final bytes = await PdfService.generateContractAppendixBytes(
        _currentProject,
        _currentProject.contractNumber,
        _currentProject.contractDate,
        history,
        rooms,
        delivery,
      );
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(
              bytes: bytes,
              filename: 'Приложение_${_currentProject.contractNumber.replaceAll(RegExp(r"[^\w\s]+"), '')}.pdf',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  Future<void> _openActs() async {
    if (!_isPro) { await _requirePro(); return; }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ActsScreen(project: _currentProject)),
    );
    _load();
  }

  Future<void> _openSupplies() async {
    if (!_isPro) { await _requirePro(); return; }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SuppliesScreen(project: _currentProject)),
    );
    _load();
  }

  Future<void> _openPayments() async {
    if (!_isPro) { await _requirePro(); return; }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentsScreen(project: _currentProject)),
    );
    _load();
  }

  IconData _getIconForRoom(String name) {
    final n = name.toLowerCase();
    if (n.contains('фундамент')) return Icons.foundation;
    if (n.contains('стен') || n.contains('кладк')) return Icons.grid_on;
    if (n.contains('крыш') || n.contains('кровл')) return Icons.roofing;
    if (n.contains('пол') || n.contains('стяжк')) return Icons.layers;
    if (n.contains('туалет') || n.contains('с/у') || n.contains('ванн')) return Icons.bathtub;
    return Icons.square_foot;
  }

  Future<void> _addRoomAndCalculate() async {
    final name = TextEditingController();
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Новый этап'),
        content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Название (Фундамент, Стены...)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              if (name.text.isNotEmpty) {
                final newRoom = Room(id: const Uuid().v4(), projectId: _currentProject.id, name: name.text);
                await Storage.addRoom(newRoom);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  await showCalculatorSelector(context, newRoom.id);
                  if (mounted) _reloadRooms();
                }
              }
            },
            child: const Text('Добавить', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickRoomPhoto(Room room, {required bool before}) async {
    if (!_isPro) { await _requirePro(); return; }
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final newPath = '${dir.path}/room_${room.id}_${before ? "before" : "after"}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(newPath);
      final updated = before
          ? room.copyWith(photoBeforePath: newPath)
          : room.copyWith(photoAfterPath: newPath);
      await Storage.updateRoom(updated);
      _reloadRooms();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  Future<void> _deleteRoom(Room room, int index) async {
    await Storage.deleteRoom(room.id);
    _reloadRooms();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Этап «${room.name}» удалён'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              await Storage.addRoom(room);
              _reloadRooms();
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tint = adaptTint(context, Colors.blue);
    final onTint = adaptOnTint(context, Colors.blue);
    final tintBorder = adaptTintBorder(context, Colors.blue);

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentProject.name),
        actions: [
          IconButton(onPressed: _editProject, icon: const Icon(Icons.edit)),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'contract': await _createContract(); break;
                case 'appendix': await _createAppendix(); break;
                case 'acts': await _openActs(); break;
                case 'supplies': await _openSupplies(); break;
                case 'payments': await _openPayments(); break;
                case 'map': await _openMap(); break;
                case 'template': await _saveAsTemplate(); break;
              }
            },
            itemBuilder: (c) => const [
              PopupMenuItem(value: 'contract', child: Text('Договор подряда')),
              PopupMenuItem(value: 'appendix', child: Text('Приложение №1 (смета)')),
              PopupMenuItem(value: 'acts', child: Text('Акты выполненных работ (КС-2)')),
              PopupMenuItem(value: 'supplies', child: Text('Поставки по объекту')),
              PopupMenuItem(value: 'payments', child: Text('Поступления от заказчика')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'map', child: Text('Показать на карте')),
              PopupMenuItem(value: 'template', child: Text('Сохранить как шаблон')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 0,
              color: tint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: tintBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.person, size: 16, color: onTint),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Заказчик: ${_currentProject.clientName}', style: TextStyle(color: onTint))),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(Icons.location_on, size: 16, color: onTint),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Адрес: ${_currentProject.address}', style: TextStyle(color: onTint))),
                      TextButton.icon(
                        onPressed: _openMap,
                        icon: Icon(Icons.map_outlined, size: 18, color: onTint),
                        label: Text('Карта', style: TextStyle(color: onTint)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(Icons.phone, size: 16, color: onTint),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Телефон: ${_currentProject.phone}', style: TextStyle(color: onTint))),
                    ]),
                    if (_currentProject.contractNumber.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Icon(Icons.description_outlined, size: 16, color: onTint),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Договор № ${_currentProject.contractNumber}${_currentProject.contractDate.isNotEmpty ? ' от ${_currentProject.contractDate}' : ''}',
                            style: TextStyle(color: onTint),
                          ),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.analytics),
              label: const Text('Сформировать смету', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (c) => SummaryScreen(project: _currentProject)),
              ),
            ),
          ),

          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              children: [
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _createContract,
                      icon: const Icon(Icons.description_outlined),
                      label: const Text('Договор'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _createAppendix,
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Смета-приложение'),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openActs,
                      icon: const Icon(Icons.assignment_turned_in_outlined),
                      label: const Text('Акты КС-2'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openSupplies,
                      icon: const Icon(Icons.local_shipping_outlined),
                      label: const Text('Поставки'),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openPayments,
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Поступления'),
                    ),
                  ),
                ]),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Этапы работ:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton.icon(onPressed: _addRoomAndCalculate, icon: const Icon(Icons.add), label: const Text('Добавить')),
              ],
            ),
          ),

          Expanded(
            child: _rooms.isEmpty
                ? const Center(child: Text('Добавьте первый этап'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _rooms.length,
                    itemBuilder: (context, index) {
                      final room = _rooms[index];
                      final hasBefore = room.photoBeforePath != null && File(room.photoBeforePath!).existsSync();
                      final hasAfter = room.photoAfterPath != null && File(room.photoAfterPath!).existsSync();
                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: adaptNeutralBorder(context)),
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: Icon(_getIconForRoom(room.name), color: Colors.orange),
                              title: Text(room.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.delete_outline, color: adaptNeutralFg(context)),
                                    tooltip: 'Удалить этап',
                                    onPressed: () => _deleteRoom(room, index),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, size: 14),
                                ],
                              ),
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(
                                    builder: (context) => RoomDetailsScreen(
                                      room: room,
                                      projectName: _currentProject.name,
                                    ),
                                  ))
                                  .then((_) => _reloadRooms()),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Row(children: [
                                _photoSlot(context, label: 'До', path: hasBefore ? room.photoBeforePath : null, onTap: () => _pickRoomPhoto(room, before: true)),
                                const SizedBox(width: 8),
                                _photoSlot(context, label: 'После', path: hasAfter ? room.photoAfterPath : null, onTap: () => _pickRoomPhoto(room, before: false)),
                              ]),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          )
        ],
      ),
    );
  }

  Widget _photoSlot(BuildContext context, {required String label, String? path, required VoidCallback onTap}) {
    final fg = adaptNeutralFg(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: adaptNeutralBg(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: adaptNeutralBorder(context)),
          image: path != null ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover) : null,
        ),
        alignment: Alignment.center,
        child: path == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, size: 18, color: fg),
                  Text(label, style: TextStyle(fontSize: 10, color: fg)),
                ],
              )
            : null,
      ),
    );
  }
}
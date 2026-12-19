import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import '../pdf_service.dart';
import 'summary_screen.dart';

class ActsScreen extends StatefulWidget {
  final Project project;
  const ActsScreen({super.key, required this.project});
  @override
  State<ActsScreen> createState() => _ActsScreenState();
}

class _ActsScreenState extends State<ActsScreen> {
  List<WorkAct> _acts = [];
  List<Map<String, dynamic>> _projectWorks = [];
  bool _isPro = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final acts = await Storage.getActs(widget.project.id);
    final works = await Storage.getProjectWorks(widget.project.id);
    final p = await Storage.getIsPro();
    if (mounted) {
      setState(() {
        _acts = acts;
        _projectWorks = works;
        _isPro = p;
      });
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  double _workSum(Map<String, dynamic> w) {
    final price = (w['price'] as num?)?.toDouble() ?? 0.0;
    final qty = (w['qty'] as num?)?.toDouble() ?? 0.0;
    return price * qty;
  }

  // Работы, ещё не вошедшие в подписанные акты
  List<Map<String, dynamic>> _availableWorks() {
    final signedNames = <String>{};
    for (var a in _acts.where((a) => a.isSigned)) {
      for (var w in a.works) {
        signedNames.add(w['name'].toString());
      }
    }
    return _projectWorks
        .where((w) => !signedNames.contains(w['name'].toString()))
        .toList();
  }

  Future<void> _requirePro() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Доступно в Pro'),
        content: const Text('Акты КС-2 доступны в Pro-версии. Включите Pro-переключатель в настройках.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно'))],
      ),
    );
  }

  Future<void> _createAct() async {
    if (!_isPro) { await _requirePro(); return; }
    final available = _availableWorks();
    if (available.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Нет доступных работ: либо работы не заданы в смете, либо все уже подписаны')),
        );
      }
      return;
    }

    final selected = <Map<String, dynamic>>[];
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Выберите работы для акта'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: available.map((w) {
                final isChecked = selected.contains(w);
                final sum = _workSum(w);
                return CheckboxListTile(
                  value: isChecked,
                  title: Text(w['name'].toString()),
                  subtitle: Text('${formatNum((w['price'] as num?)?.toDouble() ?? 0)} ₽ × ${(w['qty'] as num?)?.toDouble() ?? 0} = ${formatNum(sum)} ₽'),
                  onChanged: (v) {
                    setStateDialog(() {
                      if (v == true) {
                        selected.add(w);
                      } else {
                        selected.remove(w);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
            ElevatedButton(
              onPressed: selected.isEmpty ? null : () => Navigator.pop(c, true),
              child: const Text('Создать акт'),
            ),
          ],
        ),
      ),
    );
    if (result != true || selected.isEmpty) return;

    final number = await Storage.nextActNumber(widget.project.id);
    final date = _fmtDate(DateTime.now());
    final total = selected.fold<double>(0, (s, w) => s + _workSum(w));
    final act = WorkAct(
      id: const Uuid().v4(),
      projectId: widget.project.id,
      number: number,
      date: date,
      works: selected,
      totalAmount: total,
    );
    await Storage.saveAct(act);
    await _load();

    // Проверка превышения суммы договора
    final saved = await Storage.getSavedEstimates(widget.project.id);
    double contractSum = 0;
    if (saved.isNotEmpty) {
      saved.sort((a, b) => b.version.compareTo(a.version));
      contractSum = saved.first.totalAmount;
    }
    final allActsSum = _acts.fold<double>(0, (s, a) => s + a.totalAmount);
    if (contractSum > 0 && allActsSum > contractSum && mounted) {
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Сумма актов превышает договор'),
          content: const Text(
              'Сумма всех актов превышает сумму договора/сметы. Если появились дополнительные работы — подпишите дополнительное соглашение к договору или заключите новый договор.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно'))],
        ),
      );
    }
  }

  Future<void> _toggleSigned(WorkAct act) async {
    await Storage.saveAct(act.copyWith(isSigned: !act.isSigned));
    await _load();
  }

  Future<void> _attachScan(WorkAct act) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 2000);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/act_${act.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(path);
      await Storage.saveAct(act.copyWith(attachmentPath: path));
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  Future<void> _openPdf(WorkAct act) async {
    try {
      final bytes = await PdfService.generateActBytes(widget.project, act.number, act.date, act.works, act.totalAmount);
      final safe = act.number.replaceAll(RegExp(r'[^\w\s]+'), '');
      if (mounted) {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => PdfPreviewScreen(bytes: bytes, filename: 'Акт_$safe.pdf'),
        ));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  Future<void> _deleteAct(WorkAct act) async {
    await Storage.deleteAct(act.id);
    await _load();
  }

  void _showActMenu(WorkAct act) {
    final hasAttach = act.attachmentPath != null && File(act.attachmentPath!).existsSync();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('PDF (форма КС-2)'),
              onTap: () { Navigator.pop(ctx); _openPdf(act); },
            ),
            ListTile(
              leading: Icon(act.isSigned ? Icons.undo : Icons.check_circle_outline),
              title: Text(act.isSigned ? 'Снять отметку «Подписан»' : 'Отметить «Подписан»'),
              onTap: () { Navigator.pop(ctx); _toggleSigned(act); },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: Text(hasAttach ? 'Заменить скан' : 'Прикрепить скан/фото подписанного акта'),
              onTap: () { Navigator.pop(ctx); _attachScan(act); },
            ),
            if (hasAttach)
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Посмотреть вложение'),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (c) => Dialog(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.file(File(act.attachmentPath!)),
                          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть')),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Удалить акт', style: TextStyle(color: Colors.red)),
              onTap: () { Navigator.pop(ctx); _deleteAct(act); },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    final onBlue = adaptOnTint(context, Colors.blue);
    final greenFg = adaptGreen(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Акты выполненных работ (КС-2)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createAct,
        backgroundColor: Colors.blue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Новый акт'),
      ),
      body: _acts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Актов ещё нет. Нажмите «Новый акт», чтобы выбрать работы из сметы.',
                  style: TextStyle(color: secondary),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: _acts.length,
              itemBuilder: (context, index) {
                final act = _acts[index];
                final hasAttach = act.attachmentPath != null && File(act.attachmentPath!).existsSync();
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: adaptNeutralBorder(context)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showActMenu(act),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(Icons.description_outlined, color: onBlue),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Акт № ${act.number}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text('от ${act.date}', style: TextStyle(fontSize: 12, color: secondary)),
                                const SizedBox(height: 2),
                                Text('Сумма: ${formatNum(act.totalAmount)} ₽', style: TextStyle(fontSize: 12, color: greenFg)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: act.isSigned ? adaptTint(context, Colors.green) : adaptNeutralBg(context),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: act.isSigned ? adaptTintBorder(context, Colors.green) : adaptNeutralBorder(context),
                                  ),
                                ),
                                child: Text(
                                  act.isSigned ? 'Подписан' : 'Не подписан',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: act.isSigned ? adaptOnTint(context, Colors.green) : adaptNeutralFg(context),
                                  ),
                                ),
                              ),
                              if (hasAttach) ...[
                                const SizedBox(height: 4),
                                Icon(Icons.attach_file, size: 16, color: secondary),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
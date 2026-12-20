import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'project_details_screen.dart';
import 'templates_screen.dart';
import 'supply_calendar_screen.dart';

class ProjectsScreen extends StatefulWidget {
  final VoidCallback onUpdate;
  const ProjectsScreen({super.key, required this.onUpdate});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  List<Project> _projects = [];
  Map<String, _SupplyStatus> _supplyStatus = {};
  String _query = '';
  String _statusFilter = 'all';

  static const Map<String, String> _statuses = {
    'new': 'Новый',
    'inProgress': 'В работе',
    'done': 'Сдан',
    'archived': 'Архив',
  };

  static const Map<String, MaterialColor> _statusColors = {
    'new': Colors.blue,
    'inProgress': Colors.orange,
    'done': Colors.green,
    'archived': Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final p = await Storage.getProjects();
    final status = <String, _SupplyStatus>{};
    for (var pr in p) {
      final items = await Storage.getSupplies(pr.id);
      final needItems = items.where((s) => s.need > 0).toList();
      if (needItems.isEmpty) continue;
      final done = needItems.where((s) => s.isDelivered).length;
      final problem = needItems.any((s) =>
          !s.isDelivered &&
          ((s.ordered == 0) || (s.ordered > 0 && (s.ordered + s.delivered) < s.need)));
      status[pr.id] = _SupplyStatus(total: needItems.length, done: done, hasProblem: problem);
    }
    if (mounted) {
      setState(() {
        _projects = p;
        _supplyStatus = status;
      });
      widget.onUpdate();
    }
  }

  List<Project> _filtered() {
    return _projects.where((p) {
      if (_statusFilter != 'all' && p.status != _statusFilter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.clientName.toLowerCase().contains(q) ||
          p.address.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _addProject() async {
    String mode = 'blank';
    final name = TextEditingController();
    final client = TextEditingController();
    final address = TextEditingController();
    final phone = TextEditingController();

    List<ProjectTemplate> templates = [];
    try {
      templates = await Storage.getTemplates();
    } catch (_) {}

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Новый объект'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'blank', label: Text('С нуля')),
                    ButtonSegment(value: 'template', label: Text('Из шаблона')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) => setDialogState(() => mode = s.first),
                ),
                const SizedBox(height: 12),
                if (mode == 'template' && templates.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Шаблон'),
                    items: templates
                        .map((t) => DropdownMenuItem(
                              value: t.id,
                              child: Text(t.name, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        final tpl = templates.firstWhere((t) => t.id == v);
                        if (name.text.isEmpty) name.text = tpl.name;
                      }
                    },
                  ),
                const SizedBox(height: 10),
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')),
                const SizedBox(height: 10),
                TextField(controller: client, decoration: const InputDecoration(labelText: 'Заказчик')),
                const SizedBox(height: 10),
                TextField(controller: address, decoration: const InputDecoration(labelText: 'Адрес')),
                const SizedBox(height: 10),
                TextField(controller: phone, decoration: const InputDecoration(labelText: 'Телефон заказчика')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Отмена')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
              onPressed: () async {
                if (name.text.isEmpty) return;
                if (mode == 'template' && templates.isNotEmpty) {
                  final tpl = templates.first;
                  await Storage.createProjectFromTemplate(
                    tpl,
                    name: name.text,
                    clientName: client.text,
                    address: address.text,
                    phone: phone.text,
                  );
                } else {
                  await Storage.addProject(Project(
                    id: const Uuid().v4(),
                    name: name.text,
                    clientName: client.text,
                    address: address.text,
                    phone: phone.text,
                  ));
                }
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
              },
              child: const Text('Создать'),
            ),
          ],
        ),
      ),
    );
    _loadData();
  }

  Future<void> _changeStatus(Project project) async {
    final newStatus = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Статус проекта'),
        children: _statuses.entries
            .map((e) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, e.key),
                  child: Row(
                    children: [
                      Icon(
                        project.status == e.key ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 20,
                        color: project.status == e.key
                            ? adaptOnTint(c, _statusColors[e.key] ?? Colors.grey)
                            : adaptNeutralFg(c),
                      ),
                      const SizedBox(width: 8),
                      Text(e.value),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
    if (newStatus != null) {
      await Storage.updateProject(project.copyWith(status: newStatus));
      _loadData();
    }
  }

  Future<void> _pickCover(Project project) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final newPath = '${dir.path}/cover_${project.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(newPath);
      await Storage.updateProject(project.copyWith(coverPhotoPath: newPath));
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  Future<void> _openMap(Project project) async {
    final query = Uri.encodeComponent('${project.address} ${project.name}'.trim());
    final url = Uri.parse('https://yandex.ru/maps/?text=$query');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть карту')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered();
    final secondary = adaptSecondaryText(context);
    final primaryIcon = adaptOnTint(context, Colors.blue);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои проекты', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'templates') {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TemplatesScreen()),
                );
                _loadData();
              } else if (v == 'supply_calendar') {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SupplyCalendarScreen()),
                );
                _loadData();
              }
            },
            itemBuilder: (c) => const [
              PopupMenuItem(
                value: 'supply_calendar',
                child: ListTile(
                  leading: Icon(Icons.calendar_month_outlined),
                  title: Text('Календарь поставок'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'templates',
                child: ListTile(
                  leading: Icon(Icons.description_outlined),
                  title: Text('Шаблоны проектов'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: _addProject,
            icon: Icon(Icons.add_circle, color: primaryIcon, size: 30),
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Поиск: название, заказчик, адрес',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text('Фильтр:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip(context, 'all', 'Все'),
                        _filterChip(context, 'new', 'Новый'),
                        _filterChip(context, 'inProgress', 'В работе'),
                        _filterChip(context, 'done', 'Сдан'),
                        _filterChip(context, 'archived', 'Архив'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(_projects.isEmpty
                        ? 'Нет проектов. Нажмите + чтобы создать.'
                        : 'Ничего не найдено'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final project = filtered[index];
                      final statusColor = _statusColors[project.status] ?? Colors.grey;
                      final statusFg = adaptOnTint(context, statusColor);
                      final supStatus = _supplyStatus[project.id];
                      return Dismissible(
                        key: ValueKey(project.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          return await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Удалить объект?'),
                                  content: Text('Проект «${project.name}» и все его расчеты будут удалены.'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
                                    TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Удалить', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              ) ??
                              false;
                        },
                        onDismissed: (_) async {
                          await Storage.deleteProject(project.id);
                          _loadData();
                        },
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          margin: const EdgeInsets.only(bottom: 16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(
                                    builder: (context) => ProjectDetailsScreen(project: project)))
                                .then((_) => _loadData()),
                            onLongPress: () => _changeStatus(project),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _pickCover(project),
                                    child: Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: adaptTint(context, Colors.blue),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: adaptTintBorder(context, Colors.blue)),
                                        image: project.coverPhotoPath != null &&
                                                File(project.coverPhotoPath!).existsSync()
                                            ? DecorationImage(
                                                image: FileImage(File(project.coverPhotoPath!)),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child: project.coverPhotoPath == null ||
                                              !File(project.coverPhotoPath!).existsSync()
                                          ? Icon(Icons.home, color: adaptOnTint(context, Colors.blue), size: 30)
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                project.name,
                                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Tooltip(
                                              message: 'Нажмите, чтобы изменить статус',
                                              child: InkWell(
                                                borderRadius: BorderRadius.circular(8),
                                                onTap: () => _changeStatus(project),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: adaptTint(context, statusColor),
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: adaptTintBorder(context, statusColor)),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        _statuses[project.status] ?? 'Новый',
                                                        style: TextStyle(fontSize: 11, color: statusFg, fontWeight: FontWeight.bold),
                                                      ),
                                                      Icon(Icons.arrow_drop_down, size: 16, color: statusFg),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          project.address,
                                          style: TextStyle(color: secondary, fontSize: 14),
                                        ),
                                        if (supStatus != null) ...[
                                          const SizedBox(height: 6),
                                          _supplyBadge(context, supStatus),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      IconButton(
                                        icon: Icon(Icons.map_outlined, color: adaptOnTint(context, Colors.blue)),
                                        tooltip: 'Карта',
                                        onPressed: () => _openMap(project),
                                      ),
                                      const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _supplyBadge(BuildContext context, _SupplyStatus s) {
    final allDone = s.done >= s.total;
    final color = allDone ? Colors.green : (s.hasProblem ? Colors.orange : Colors.blue);
    final fg = adaptOnTint(context, color);
    final label = allDone
        ? 'Поставки: всё доставлено'
        : 'Поставки: ${s.done}/${s.total} доставлено';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: adaptTint(context, color),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: adaptTintBorder(context, color)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(allDone ? Icons.local_shipping : Icons.local_shipping_outlined,
              size: 14, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }

  Widget _filterChip(BuildContext context, String value, String label) {
    final selected = _statusFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        showCheckmark: true,
        selectedColor: adaptTint(context, Colors.blue),
        checkmarkColor: adaptOnTint(context, Colors.blue),
        labelStyle: TextStyle(
          color: selected ? adaptOnTint(context, Colors.blue) : null,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(
          color: selected ? adaptTintBorder(context, Colors.blue) : adaptNeutralBorder(context),
        ),
        onSelected: (_) => setState(() => _statusFilter = value),
      ),
    );
  }
}

class _SupplyStatus {
  final int total;
  final int done;
  final bool hasProblem;
  _SupplyStatus({required this.total, required this.done, required this.hasProblem});
}
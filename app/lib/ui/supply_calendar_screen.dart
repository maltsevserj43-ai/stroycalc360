import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'supplies_screen.dart';

class SupplyCalendarScreen extends StatefulWidget {
  final String? projectId;
  const SupplyCalendarScreen({super.key, this.projectId});
  @override
  State<SupplyCalendarScreen> createState() => _SupplyCalendarScreenState();
}

class _CalendarEntry {
  final Project project;
  final SupplyItem item;
  _CalendarEntry(this.project, this.item);
}

class _SupplyCalendarScreenState extends State<SupplyCalendarScreen> {
  List<Project> _projects = [];
  Map<String, List<_CalendarEntry>> _byDate = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final allProjects = await Storage.getProjects();
    final projects = widget.projectId != null
        ? allProjects.where((p) => p.id == widget.projectId).toList()
        : allProjects;

    final byDate = <String, List<_CalendarEntry>>{};
    for (var p in projects) {
      final items = await Storage.getSupplies(p.id);
      for (var item in items) {
        if (item.need <= 0) continue;
        final date = (item.deliveryDate != null && item.deliveryDate!.isNotEmpty)
            ? item.deliveryDate!
            : '__none__';
        byDate.putIfAbsent(date, () => []).add(_CalendarEntry(p, item));
      }
    }

    if (mounted) {
      setState(() {
        _projects = projects;
        _byDate = byDate;
        _loading = false;
      });
    }
  }

  List<String> _sortedDates() {
    final dates = _byDate.keys.where((d) => d != '__none__').toList();
    dates.sort((a, b) => a.compareTo(b));
    if (_byDate.containsKey('__none__')) dates.add('__none__');
    return dates;
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    final isProjectView = widget.projectId != null;
    final projectName =
        isProjectView && _projects.isNotEmpty ? _projects.first.name : null;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final dates = _sortedDates();

    return Scaffold(
      appBar: AppBar(
        title: Text(isProjectView ? 'Календарь: $projectName' : 'Календарь поставок'),
      ),
      body: dates.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Поставок с датами пока нет.\nУкажите дату поставки в позиции — и она появится в календаре.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: secondary),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...dates.expand((date) {
                  final entries = _byDate[date]!;
                  final isNone = date == '__none__';
                  final headColor = adaptOnTint(context, Colors.blue);
                  return [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Row(
                        children: [
                          Icon(isNone ? Icons.event_busy : Icons.event,
                              size: 18, color: headColor),
                          const SizedBox(width: 6),
                          Text(
                            isNone ? 'Без даты' : date,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: headColor),
                          ),
                          const SizedBox(width: 6),
                          Text('(${entries.length})',
                              style: TextStyle(fontSize: 13, color: secondary)),
                        ],
                      ),
                    ),
                    ...entries.map((e) =>
                        _entryCard(context, e, showProject: !isProjectView)),
                  ];
                }),
              ],
            ),
    );
  }

  Widget _entryCard(BuildContext context, _CalendarEntry e,
      {required bool showProject}) {
    final item = e.item;
    MaterialColor statusColor;
    if (item.isDelivered) {
      statusColor = Colors.green;
    } else if (item.isInTransit) {
      statusColor = Colors.orange;
    } else if (item.ordered > 0) {
      statusColor = Colors.blue;
    } else {
      statusColor = Colors.grey;
    }
    final secondary = adaptSecondaryText(context);
    final fg = adaptOnTint(context, statusColor);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: adaptNeutralBorder(context)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: showProject
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SuppliesScreen(project: e.project),
                  ),
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 40,
                decoration: BoxDecoration(
                  color: fg,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showProject)
                      Text(e.project.name,
                          style: TextStyle(
                              fontSize: 11,
                              color: secondary,
                              fontWeight: FontWeight.w600)),
                    Text(item.materialName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      'Нужно: ${item.need.toStringAsFixed(2)} ${item.unit}'
                      '${item.delivered > 0 ? ' • Доставлено: ${item.delivered.toStringAsFixed(2)}' : ''}',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                  ],
                ),
              ),
              if (showProject) Icon(Icons.chevron_right, color: secondary),
            ],
          ),
        ),
      ),
    );
  }
}
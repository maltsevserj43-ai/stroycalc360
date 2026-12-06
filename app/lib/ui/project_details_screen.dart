import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';
import 'room_details_screen.dart';
import 'summary_screen.dart';
import 'calculator_selector.dart';

class ProjectDetailsScreen extends StatefulWidget {
  final Project project;
  const ProjectDetailsScreen({super.key, required this.project});
  @override
  State<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  List<Room> _rooms = [];
  late Project _currentProject;

  @override
  void initState() {
    super.initState();
    _currentProject = widget.project;
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    final r = await Storage.getRooms(_currentProject.id);
    if (mounted) setState(() { _rooms = r; });
  }

  Future<void> _editProject() async {
    final name = TextEditingController(text: _currentProject.name);
    final client = TextEditingController(text: _currentProject.clientName);
    final address = TextEditingController(text: _currentProject.address);
    final phone = TextEditingController(text: _currentProject.phone);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать объект'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: 10),
              TextField(controller: client, decoration: const InputDecoration(labelText: 'Заказчик')),
              const SizedBox(height: 10),
              TextField(controller: address, decoration: const InputDecoration(labelText: 'Адрес')),
              const SizedBox(height: 10),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Телефон')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () async {
              final updated = Project(
                id: _currentProject.id,
                name: name.text,
                clientName: client.text,
                address: address.text,
                phone: phone.text,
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
                  if (mounted) _loadRooms();
                }
              }
            }, 
            child: const Text('Добавить', style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentProject.name),
        actions: [
          IconButton(onPressed: _editProject, icon: const Icon(Icons.edit)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 0,
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [const Icon(Icons.person, size: 16, color: Colors.blue), const SizedBox(width: 8), Text('Заказчик: ${_currentProject.clientName}')]),
                    const SizedBox(height: 8),
                    Row(children: [const Icon(Icons.location_on, size: 16, color: Colors.blue), const SizedBox(width: 8), Text('Адрес: ${_currentProject.address}')]),
                    const SizedBox(height: 8),
                    Row(children: [const Icon(Icons.phone, size: 16, color: Colors.blue), const SizedBox(width: 8), Text('Телефон: ${_currentProject.phone}')]),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
              ),
              icon: const Icon(Icons.analytics),
              label: const Text('Сформировать смету', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (c) => SummaryScreen(project: _currentProject))),
            ),
          ),
          
          const SizedBox(height: 20),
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
                    return Dismissible(
                      key: ValueKey(room.id),
                      direction: DismissDirection.endToStart,
                      background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), color: Colors.red, child: const Icon(Icons.delete, color: Colors.white)),
                      confirmDismiss: (_) async {
                        return await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Удалить этап?'),
                            content: Text('«${room.name}» и все его расчёты будут удалены.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
                              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Удалить', style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        ) ?? false;
                      },
                      onDismissed: (_) async {
                        await Storage.deleteRoom(room.id);
                        if (mounted) _loadRooms();
                      },
                      child: Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                        child: ListTile(
                          leading: Icon(_getIconForRoom(room.name), color: Colors.orange),
                          title: Text(room.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => RoomDetailsScreen(room: room, projectName: _currentProject.name))
                          ).then((_) => _loadRooms()),
                        ),
                      ),
                    );
                  },
                ),
          )
        ],
      ),
    );
  }
}
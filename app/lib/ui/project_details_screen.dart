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

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    final r = await Storage.getRooms(widget.project.id);
    if (mounted) setState(() { _rooms = r; });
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
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Новый этап'),
        content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Название (Фундамент, Стены...)', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              if (name.text.isNotEmpty) {
                final newRoom = Room(id: const Uuid().v4(), projectId: widget.project.id, name: name.text);
                await Storage.addRoom(newRoom);
                if (context.mounted) {
                  Navigator.pop(context);
                  await showCalculatorSelector(context, newRoom.id);
                  _loadRooms();
                }
              }
            }, 
            child: const Text('Добавить и Рассчитать', style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.name)),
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
                    Row(children: [const Icon(Icons.person, size: 16, color: Colors.blue), const SizedBox(width: 8), Text('Заказчик: ${widget.project.clientName}')]),
                    const SizedBox(height: 8),
                    Row(children: [const Icon(Icons.location_on, size: 16, color: Colors.blue), const SizedBox(width: 8), Text('Адрес: ${widget.project.address}')]),
                    const SizedBox(height: 8),
                    Row(children: [const Icon(Icons.phone, size: 16, color: Colors.blue), const SizedBox(width: 8), Text('Телефон: ${widget.project.phone}')]),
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
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (c) => SummaryScreen(project: widget.project))),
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
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                      child: ListTile(
                        leading: Icon(_getIconForRoom(room.name), color: Colors.orange),
                        title: Text(room.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => RoomDetailsScreen(room: room, projectName: widget.project.name))
                        ).then((_) => _loadRooms()),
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
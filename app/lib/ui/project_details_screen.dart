import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'calculator_selector.dart';
import 'room_details_screen.dart';
import 'summary_screen.dart';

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
    if (mounted) setState(() => _rooms = r);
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
              final updated = _currentProject.copyWith(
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

  Future<void> _saveAsTemplate() async {
    final nameCtrl = TextEditingController(text: _currentProject.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Сохранить как шаблон'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Название шаблона'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Сохранить')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await Storage.saveProjectAsTemplate(nameCtrl.text.trim(), _currentProject);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Шаблон сохранён!')),
        );
      }
    }
  }

  Future<void> _openMap() async {
    final query = Uri.encodeComponent('${_currentProject.address} ${_currentProject.name}'.trim());
    final url = Uri.parse('https://yandex.ru/maps/?text=$query');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть карту')),
        );
      }
    }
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
        content: TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Название (Фундамент, Стены...)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              if (name.text.isNotEmpty) {
                final newRoom = Room(
                  id: const Uuid().v4(),
                  projectId: _currentProject.id,
                  name: name.text,
                );
                await Storage.addRoom(newRoom);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  await showCalculatorSelector(context, newRoom.id);
                  if (mounted) _loadRooms();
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
      _loadRooms();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  Future<void> _deleteRoom(Room room, int index) async {
    await Storage.deleteRoom(room.id);
    _loadRooms();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Этап «${room.name}» удалён'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              await Storage.addRoom(room);
              _loadRooms();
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
            onSelected: (v) {
              if (v == 'map') _openMap();
              if (v == 'template') _saveAsTemplate();
            },
            itemBuilder: (c) => const [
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
                      Expanded(
                        child: Text(
                          'Заказчик: ${_currentProject.clientName}',
                          style: TextStyle(color: onTint),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(Icons.location_on, size: 16, color: onTint),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Адрес: ${_currentProject.address}',
                          style: TextStyle(color: onTint),
                        ),
                      ),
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
                      Expanded(
                        child: Text(
                          'Телефон: ${_currentProject.phone}',
                          style: TextStyle(color: onTint),
                        ),
                      ),
                    ]),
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

          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Этапы работ:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: _addRoomAndCalculate,
                  icon: const Icon(Icons.add),
                  label: const Text('Добавить'),
                ),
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
                                  .then((_) => _loadRooms()),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Row(
                                children: [
                                  _photoSlot(
                                    context,
                                    label: 'До',
                                    path: hasBefore ? room.photoBeforePath : null,
                                    onTap: () => _pickRoomPhoto(room, before: true),
                                  ),
                                  const SizedBox(width: 8),
                                  _photoSlot(
                                    context,
                                    label: 'После',
                                    path: hasAfter ? room.photoAfterPath : null,
                                    onTap: () => _pickRoomPhoto(room, before: false),
                                  ),
                                ],
                              ),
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
          image: path != null
              ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover)
              : null,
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
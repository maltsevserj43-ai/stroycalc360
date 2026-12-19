import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'calculator_selector.dart';

class RoomDetailsScreen extends StatefulWidget {
  final Room room;
  final String projectName;
  const RoomDetailsScreen({super.key, required this.room, required this.projectName});
  @override
  State<RoomDetailsScreen> createState() => _RoomDetailsScreenState();
}

class _RoomDetailsScreenState extends State<RoomDetailsScreen> {
  late Room _room;
  List<HistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _room = widget.room;
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final h = await Storage.getHistory(_room.id);
    if (mounted) setState(() => _history = h);
  }

  Future<void> _pickPhoto({required bool before}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final newPath =
          '${dir.path}/room_${_room.id}_${before ? "before" : "after"}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(newPath);
      final updated = before
          ? _room.copyWith(photoBeforePath: newPath)
          : _room.copyWith(photoAfterPath: newPath);
      await Storage.updateRoom(updated);
      if (mounted) setState(() => _room = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  Future<void> _removeHistory(HistoryItem item) async {
    await Storage.deleteHistory(item.id);
    _loadHistory();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Расчёт «${item.calculatorName}» удалён'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () async {
              await Storage.saveHistory(item);
              _loadHistory();
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasBefore = _room.photoBeforePath != null && File(_room.photoBeforePath!).existsSync();
    final hasAfter = _room.photoAfterPath != null && File(_room.photoAfterPath!).existsSync();
    final secondary = adaptSecondaryText(context);

    return Scaffold(
      appBar: AppBar(title: Text(_room.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await showCalculatorSelector(context, _room.id);
          _loadHistory();
        },
        backgroundColor: Colors.blue,
        icon: const Icon(Icons.add),
        label: const Text('Новый расчет'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _photoSlot(
                  context,
                  label: 'До',
                  path: hasBefore ? _room.photoBeforePath : null,
                  onTap: () => _pickPhoto(before: true),
                ),
                const SizedBox(width: 8),
                _photoSlot(
                  context,
                  label: 'После',
                  path: hasAfter ? _room.photoAfterPath : null,
                  onTap: () => _pickPhoto(before: false),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Фото этапа «до/после» — нажмите на слот, чтобы выбрать из галереи.',
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _history.isEmpty
                ? const Center(child: Text('Нет расчетов'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _history.length,
                    itemBuilder: (context, index) {
                      final item = _history[index];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => _removeHistory(item),
                        child: Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: adaptNeutralBorder(context)),
                          ),
                          child: ListTile(
                            leading: Icon(Icons.calculate, color: adaptOnTint(context, Colors.blue)),
                            title: Text(
                              item.calculatorName,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              item.resultText,
                              style: TextStyle(color: adaptGreen(context), fontWeight: FontWeight.w600),
                            ),
                            trailing: Icon(Icons.edit, size: 18, color: adaptNeutralFg(context)),
                            onTap: () async {
                              await showCalculatorSelector(context, _room.id, editItem: item);
                              _loadHistory();
                            },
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
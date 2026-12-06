import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import 'calculator_selector.dart';

class RoomDetailsScreen extends StatefulWidget {
  final Room room;
  final String projectName;
  const RoomDetailsScreen({super.key, required this.room, required this.projectName});
  @override
  State<RoomDetailsScreen> createState() => _RoomDetailsScreenState();
}

class _RoomDetailsScreenState extends State<RoomDetailsScreen> {
  List<HistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final h = await Storage.getHistory(widget.room.id);
    if (mounted) setState(() { _history = h; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.room.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await showCalculatorSelector(context, widget.room.id);
          _loadHistory();
        },
        backgroundColor: Colors.blue,
        icon: const Icon(Icons.add),
        label: const Text('Новый расчет'),
      ),
      body: _history.isEmpty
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
                confirmDismiss: (_) async {
                  return await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Удалить расчет?'),
                      content: Text('Расчет «${item.calculatorName}» будет удален.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Удалить', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ) ?? false;
                },
                onDismissed: (_) async {
                  await Storage.deleteHistory(item.id);
                  _loadHistory();
                },
                child: Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                  child: ListTile(
                    leading: const Icon(Icons.calculate, color: Colors.blue),
                    title: Text(item.calculatorName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(item.resultText, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.edit, size: 18, color: Colors.grey),
                    onTap: () async {
                      await showCalculatorSelector(context, widget.room.id, editItem: item);
                      _loadHistory(); 
                    },
                  ),
                ),
              );
            },
          ),
    );
  }
}

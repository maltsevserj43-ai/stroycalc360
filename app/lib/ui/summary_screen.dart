import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import '../pdf_service.dart';

class SummaryScreen extends StatefulWidget {
  final Project project;
  const SummaryScreen({super.key, required this.project});
  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  List<HistoryItem> _history = [];
  List<Room> _rooms = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final r = await Storage.getRooms(widget.project.id);
    final h = await Storage.getAllHistoryForProject(widget.project.id); // ИСПРАВЛЕНО
    if (mounted) setState(() { _rooms = r; _history = h; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Смета по объекту'),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
              tooltip: 'Выгрузить в PDF',
              // ИСПРАВЛЕНО: добавлен аргумент _rooms
              onPressed: () => PdfService.generatePurchaseRequest(widget.project, _history, _rooms), 
            )
        ],
      ),
      body: _history.isEmpty 
        ? const Center(child: Text('В этом проекте еще нет расчетов.'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _rooms.length,
            itemBuilder: (context, index) {
              final room = _rooms[index];
              final roomHistory = _history.where((h) => h.roomId == room.id).toList();
              if (roomHistory.isEmpty) return const SizedBox.shrink();

              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade300)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                      child: Row(
                        children: [
                          const Icon(Icons.layers, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(room.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
                        ],
                      ),
                    ),
                    ...roomHistory.map((h) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.check_circle, color: Colors.green),
                            title: Text(h.calculatorName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(h.date, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: h.materials.map((m) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('• ${m.name}', style: const TextStyle(fontSize: 14)),
                                    Text('${m.qty.toStringAsFixed(2)} ${m.unit}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              )).toList(),
                            ),
                          ),
                          const Divider(),
                        ],
                      );
                    }).toList(),
                  ],
                ),
              );
            },
          ),
    );
  }
}
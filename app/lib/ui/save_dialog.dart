import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'package:uuid/uuid.dart';

Future<void> showSaveDialog(
  BuildContext context,
  String calcName,
  String resultText,
  Map<String, dynamic> inputs,
  List<MaterialItem> materials,
) async {
  final projects = await Storage.getProjects();
  if (projects.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала создайте проект!')),
      );
    }
    return;
  }

  if (!context.mounted) return;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Выберите проект'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: projects
              .map((p) => ListTile(
                    leading: Icon(Icons.folder, color: adaptOnTint(ctx, Colors.blue)),
                    title: Text(p.name),
                    onTap: () async {
                      final rooms = await Storage.getRooms(p.id);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (rooms.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('В этом проекте нет этапов!')),
                        );
                        return;
                      }

                      if (!context.mounted) return;
                      showDialog(
                        context: context,
                        builder: (c2) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          title: const Text('Выберите этап'),
                          content: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: rooms
                                  .map((r) => ListTile(
                                        leading: Icon(Icons.layers, color: adaptOnTint(c2, Colors.green)),
                                        title: Text(r.name),
                                        onTap: () {
                                          Storage.saveHistory(HistoryItem(
                                            id: const Uuid().v4(),
                                            roomId: r.id,
                                            calculatorName: calcName,
                                            resultText: resultText,
                                            date: DateTime.now().toString().substring(0, 16),
                                            inputs: inputs,
                                            materials: materials,
                                          ));
                                          Navigator.pop(c2);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Сохранено!')),
                                          );
                                        },
                                      ))
                                  .toList(),
                            ),
                          ),
                        ),
                      );
                    },
                  ))
              .toList(),
        ),
      ),
    ),
  );
}
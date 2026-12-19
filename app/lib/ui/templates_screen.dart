import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});
  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  List<ProjectTemplate> _templates = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await Storage.getTemplates();
    if (mounted) setState(() => _templates = list);
  }

  Future<void> _delete(ProjectTemplate tpl) async {
    if (tpl.id.startsWith('builtin_')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Встроенный шаблон нельзя удалить')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Удалить шаблон?'),
        content: Text('Шаблон «${tpl.name}» будет удалён.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await Storage.deleteTemplate(tpl.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    final orangeIcon = adaptOnTint(context, Colors.orange);
    final blueIcon = adaptOnTint(context, Colors.blue);

    return Scaffold(
      appBar: AppBar(title: const Text('Шаблоны проектов')),
      body: _templates.isEmpty
          ? const Center(
              child: Text('Нет шаблонов. Сохраните проект как шаблон в его меню.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _templates.length,
              itemBuilder: (context, index) {
                final tpl = _templates[index];
                final isBuiltIn = tpl.id.startsWith('builtin_');
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: adaptNeutralBorder(context)),
                  ),
                  child: ListTile(
                    leading: Icon(
                      isBuiltIn ? Icons.auto_awesome : Icons.description_outlined,
                      color: isBuiltIn ? orangeIcon : blueIcon,
                      size: 28,
                    ),
                    title: Text(tpl.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      'Этапов: ${tpl.stages.length}'
                      '${isBuiltIn ? " • встроенный" : " • пользовательский"}',
                      style: TextStyle(color: secondary),
                    ),
                    trailing: isBuiltIn
                        ? null
                        : IconButton(
                            icon: Icon(Icons.delete_outline, color: adaptNeutralFg(context)),
                            onPressed: () => _delete(tpl),
                          ),
                  ),
                );
              },
            ),
    );
  }
}
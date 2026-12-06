import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';
import 'project_details_screen.dart';

class ProjectsScreen extends StatefulWidget {
  final VoidCallback onUpdate;
  const ProjectsScreen({super.key, required this.onUpdate});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  List<Project> _projects = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final p = await Storage.getProjects();
    if (mounted) {
      setState(() { _projects = p; });
      widget.onUpdate(); 
    }
  }

  Future<void> _addProject() async {
    final name = TextEditingController();
    final client = TextEditingController();
    final address = TextEditingController();
    final phone = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Новый объект'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: 16),
              TextField(controller: client, decoration: const InputDecoration(labelText: 'Заказчик')),
              const SizedBox(height: 16),
              TextField(controller: address, decoration: const InputDecoration(labelText: 'Адрес')),
              const SizedBox(height: 16),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Телефон заказчика')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            onPressed: () async {
              if (name.text.isNotEmpty) {
                await Storage.addProject(Project(id: const Uuid().v4(), name: name.text, clientName: client.text, address: address.text, phone: phone.text));
                if (context.mounted) Navigator.pop(context);
              }
            }, 
            child: const Text('Создать')
          ),
        ],
      ),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои проекты', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(onPressed: _addProject, icon: const Icon(Icons.add_circle, color: Colors.blue, size: 30))
        ],
      ),
      body: _projects.isEmpty 
        ? const Center(child: Text('Нет проектов. Нажмите + чтобы создать.'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _projects.length,
            itemBuilder: (context, index) {
              final project = _projects[index];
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
                  ) ?? false;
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
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => ProjectDetailsScreen(project: project))
                    ).then((_) => _loadData()),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Container(
                            width: 60, height: 60,
                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.home, color: Colors.blue, size: 30),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(project.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(project.address, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                              ],
                            ),
                          ),
                                                    const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }, // Закрываем itemBuilder
          ),   // Закрываем ListView.builder
    );         // Закрываем Scaffold
  }            // Закрываем метод build
}              // Закрываем класс _ProjectsScreenState
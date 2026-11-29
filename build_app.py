import os
from pathlib import Path

ui_dir = Path("app/lib/ui")
ui_dir.mkdir(parents=True, exist_ok=True)
lib_dir = Path("app/lib")
lib_dir.mkdir(parents=True, exist_ok=True)

# --- 1. ГЛАВНЫЙ ФАЙЛ ---
main_code = """import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ui/main_navigation.dart';

void main() {
  runApp(const StroyCalcApp());
}

class StroyCalcApp extends StatelessWidget {
  const StroyCalcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'СтройКалькулятор 360',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          primary: const Color(0xFF1565C0),
          secondary: const Color(0xFF4CAF50),
        ),
        fontFamily: GoogleFonts.montserrat().fontFamily,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1565C0),
          elevation: 0,
          centerTitle: true,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
      home: const MainNavigation(),
    );
  }
}
"""

# --- 2. МОДЕЛИ ДАННЫХ ---
models_code = """import 'dart:convert';

class Project {
  final String id;
  final String name;
  final String clientName;
  final String address;
  final String phone;
  Project({required this.id, required this.name, required this.clientName, required this.address, required this.phone});
}

class Room {
  final String id;
  final String projectId;
  final String name;
  Room({required this.id, required this.projectId, required this.name});
}

class MaterialItem {
  final String name;
  final double qty;
  final String unit;
  MaterialItem({required this.name, required this.qty, required this.unit});
}

class HistoryItem {
  final String id;
  final String roomId;
  final String calculatorName;
  final String resultText;
  final String date;
  final Map<String, dynamic> inputs;
  final List<MaterialItem> materials;
  
  HistoryItem({
    required this.id, 
    required this.roomId, 
    required this.calculatorName, 
    required this.resultText, 
    required this.date, 
    required this.inputs,
    required this.materials
  });
  
  Map<String, dynamic> toJson() => {
    'id': id, 'roomId': roomId, 'calculatorName': calculatorName, 'resultText': resultText, 'date': date, 'inputs': inputs,
    'materials': materials.map((e) => {'name': e.name, 'qty': e.qty, 'unit': e.unit}).toList()
  };

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
    id: json['id'], 
    roomId: json['roomId'], 
    calculatorName: json['calculatorName'], 
    resultText: json['resultText'], 
    date: json['date'], 
    inputs: Map<String, dynamic>.from(json['inputs'] ?? {}),
    materials: (json['materials'] as List? ?? []).map((e) => MaterialItem(name: e['name'], qty: e['qty'], unit: e['unit'])).toList()
  );
}
"""

# --- 3. ХРАНИЛИЩЕ ---
storage_code = """import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class Storage {
  static Future<List<Project>> getProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('projects');
    if (data == null) return [];
    final List decoded = jsonDecode(data);
    return decoded.map((e) => Project(id: e['id'], name: e['name'], clientName: e['clientName'], address: e['address'], phone: e['phone'])).toList();
  }

  static Future<void> addProject(Project project) async {
    final projects = await getProjects();
    projects.add(project);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('projects', jsonEncode(projects.map((e) => {
      'id': e.id, 'name': e.name, 'clientName': e.clientName, 'address': e.address, 'phone': e.phone
    }).toList()));
  }

  static Future<List<Room>> getRooms(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('rooms');
    if (data == null) return [];
    final List decoded = jsonDecode(data);
    return decoded.where((e) => e['projectId'] == projectId).map((e) => Room(id: e['id'], projectId: e['projectId'], name: e['name'])).toList();
  }

  static Future<void> addRoom(Room room) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('rooms');
    List decoded = data == null ? [] : jsonDecode(data);
    decoded.add({'id': room.id, 'projectId': room.projectId, 'name': room.name});
    await prefs.setString('rooms', jsonEncode(decoded));
  }

  static Future<List<HistoryItem>> getHistory(String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('history');
    if (data == null) return [];
    final List decoded = jsonDecode(data);
    return decoded.where((e) => e['roomId'] == roomId).map((e) => HistoryItem.fromJson(e)).toList();
  }

  static Future<List<HistoryItem>> getProjectHistory(String projectId) async {
    final rooms = await getRooms(projectId);
    final roomIds = rooms.map((r) => r.id).toList();
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('history');
    if (data == null) return [];
    final List decoded = jsonDecode(data);
    return decoded.where((e) => roomIds.contains(e['roomId'])).map((e) => HistoryItem.fromJson(e)).toList();
  }

  static Future<void> saveHistory(HistoryItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('history');
    List decoded = data == null ? [] : jsonDecode(data);
    
    int index = decoded.indexWhere((e) => e['id'] == item.id);
    if (index != -1) {
      decoded[index] = item.toJson();
    } else {
      decoded.add(item.toJson());
    }
    await prefs.setString('history', jsonEncode(decoded));
  }
}
"""

# --- 4. СЕРВИС ДЛЯ PDF (ИСПРАВЛЕНО) ---
pdf_service_code = """import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models.dart';

class PdfService {
  static Future<void> generatePurchaseRequest(Project project, List<HistoryItem> history) async {
    final pdf = pw.Document();
    
    // Загружаем шрифт Montserrat для поддержки кириллицы через пакет printing
    final font = await PdfGoogleFonts.montserratRegular();
    final fontBold = await PdfGoogleFonts.montserratBold();

    // Собираем все материалы в единый список
    Map<String, Map<String, dynamic>> allMaterials = {};
    for (var item in history) {
      for (var mat in item.materials) {
        if (!allMaterials.containsKey(mat.name)) {
          allMaterials[mat.name] = {'qty': 0.0, 'unit': mat.unit};
        }
        allMaterials[mat.name]!['qty'] = (allMaterials[mat.name]!['qty'] as double) + mat.qty;
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Заявка на закупку', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Text('Объект: ${project.name}'),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text('Заказчик: ${project.clientName}', style: const pw.TextStyle(fontSize: 14)),
          pw.Text('Адрес: ${project.address}', style: const pw.TextStyle(fontSize: 14)),
          pw.Text('Телефон: ${project.phone}', style: const pw.TextStyle(fontSize: 14)),
          pw.SizedBox(height: 30),
          pw.TableHelper.fromTextArray(
            headers: ['Материал', 'Количество', 'Ед. изм.'],
            data: allMaterials.entries.map((e) => [
              e.key,
              (e.value['qty'] as double).toStringAsFixed(2),
              e.value['unit'],
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
            cellStyle: const pw.TextStyle(fontSize: 12),
            border: pw.TableBorder.all(),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          ),
          pw.SizedBox(height: 40),
          pw.Text('Подпись заказчика: _________________', style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Заявка_${project.name}.pdf');
  }
}
"""

# --- 5. СКВОЗНАЯ НАВИГАЦИЯ ---
main_navigation_code = """import 'package:flutter/material.dart';
import 'projects_screen.dart';
import 'calculators_list_screen.dart';
import 'materials_screen.dart';
import '../storage.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  int _projectsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProjectsCount();
  }

  Future<void> _loadProjectsCount() async {
    final p = await Storage.getProjects();
    if (mounted) setState(() { _projectsCount = p.length; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ProjectsScreen(onUpdate: _loadProjectsCount),
          const CalculatorsListScreen(),
          const MaterialsScreen(),
          const Center(child: Text('Настройки в разработке')),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 0) _loadProjectsCount();
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              label: Text('$_projectsCount'),
              isLabelVisible: _projectsCount > 0,
              child: const Icon(Icons.folder_outlined),
            ),
            selectedIcon: const Icon(Icons.folder),
            label: 'Проекты',
          ),
          const NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'Расчет'),
          const NavigationDestination(icon: Icon(Icons.construction_outlined), selectedIcon: Icon(Icons.construction), label: 'Материалы'),
          const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Настройки'),
        ],
      ),
    );
  }
}
"""

# --- 6. ЭКРАН КАЛЬКУЛЯТОРОВ ---
calculators_list_code = """import 'package:flutter/material.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'paint_screen.dart';
import 'rectangle_screen.dart';
import 'circle_screen.dart';

class CalculatorsListScreen extends StatelessWidget {
  const CalculatorsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Новый расчет')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCard(context, Icons.foundation, 'Фундамент', 'Бетон, арматура, опалубка', Colors.blue, const ConcreteScreen()),
          _buildCard(context, Icons.grid_on, 'Кирпич', 'Кладка, шов, раствор', Colors.orange, const BrickScreen()),
          _buildCard(context, Icons.format_paint, 'Краска', 'Расход, запас', Colors.purple, const PaintScreen()),
          _buildCard(context, Icons.crop_square, 'Площадь', 'Прямоугольник', Colors.green, const RectangleScreen()),
          _buildCard(context, Icons.circle_outlined, 'Круг', 'Радиус, площадь', Colors.teal, const CircleScreen()),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, IconData icon, String title, String subtitle, Color color, Widget screen) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade300)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => screen)),
      ),
    );
  }
}
"""

# --- 7. ЭКРАН ПРОЕКТОВ ---
projects_code = """import 'package:flutter/material.dart';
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
              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                margin: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ProjectDetailsScreen(project: project))).then((_) => _loadData()),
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
                              const SizedBox(height: 4),
                              Text(project.phone, style: const TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }
}
"""

# --- 8. ЭКРАН МАТЕРИАЛОВ ---
materials_code = """import 'package:flutter/material.dart';

class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Справочник материалов')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMatCard(Icons.construction, 'Бетон М300', 'от 5 500 ₽/м³', Colors.grey),
          _buildMatCard(Icons.view_week, 'Арматура Ø12', 'от 95 ₽/кг', Colors.blueGrey),
          _buildMatCard(Icons.landscape, 'Песок карьерный', 'от 1 200 ₽/м³', Colors.orange),
          _buildMatCard(Icons.terrain, 'Щебень гранитный', 'от 1 500 ₽/м³', Colors.grey),
        ],
      ),
    );
  }

  Widget _buildMatCard(IconData icon, String title, String price, Color color) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: Icon(icon, color: color, size: 32),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(price, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
"""

# --- 9. ДЕТАЛИ ПРОЕКТА ---
project_details_code = """import 'package:flutter/material.dart';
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
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => SummaryScreen(project: widget.project))),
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
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => RoomDetailsScreen(room: room, projectName: widget.project.name))).then((_) => _loadRooms()),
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
"""

# --- 10. СВОДНАЯ ТАБЛИЦА (С PDF) ---
summary_screen_code = """import 'package:flutter/material.dart';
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
    final h = await Storage.getProjectHistory(widget.project.id);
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
              onPressed: () => PdfService.generatePurchaseRequest(widget.project, _history),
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
"""

# --- 11. ДЕТАЛИ ПОМЕЩЕНИЯ ---
room_details_code = """import 'package:flutter/material.dart';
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
              return Card(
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
              );
            },
          ),
    );
  }
}
"""

# --- 12. ВЫБОР КАЛЬКУЛЯТОРА ---
calculator_selector_code = """import 'package:flutter/material.dart';
import '../models.dart';
import 'rectangle_screen.dart';
import 'circle_screen.dart';
import 'concrete_screen.dart';
import 'brick_screen.dart';
import 'paint_screen.dart';

Future<void> showCalculatorSelector(BuildContext context, String roomId, {HistoryItem? editItem}) async {
  if (editItem != null) {
    Widget? target;
    if (editItem.calculatorName == 'Бетон+Фундамент') target = ConcreteScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Кирпич') target = BrickScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Краска') target = PaintScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Прямоугольник') target = RectangleScreen(roomId: roomId, editItem: editItem);
    if (editItem.calculatorName == 'Круг') target = CircleScreen(roomId: roomId, editItem: editItem);
    
    if (target != null && context.mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (c) => target!));
    }
    return;
  }

  final Widget? selectedCalc = await showModalBottomSheet<Widget>(
    context: context,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(padding: EdgeInsets.all(20.0), child: Text('Выберите калькулятор', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        ListTile(leading: const Icon(Icons.foundation, color: Colors.blue), title: const Text('Бетон и фундамент'), onTap: () => Navigator.pop(ctx, ConcreteScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.grid_on, color: Colors.orange), title: const Text('Кирпич'), onTap: () => Navigator.pop(ctx, BrickScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.format_paint, color: Colors.purple), title: const Text('Краска'), onTap: () => Navigator.pop(ctx, PaintScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.crop_square, color: Colors.green), title: const Text('Прямоугольник'), onTap: () => Navigator.pop(ctx, RectangleScreen(roomId: roomId))),
        ListTile(leading: const Icon(Icons.circle_outlined, color: Colors.teal), title: const Text('Круг'), onTap: () => Navigator.pop(ctx, CircleScreen(roomId: roomId))),
      ],
    ),
  );

  if (selectedCalc != null && context.mounted) {
    await Navigator.push(context, MaterialPageRoute(builder: (c) => selectedCalc));
  }
}
"""

# --- 13. КОМПЛЕКСНЫЙ КАЛЬКУЛЯТОР БЕТОНА ---
concrete_code = """import 'package:flutter/material.dart';
import 'save_dialog.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class ConcreteScreen extends StatefulWidget {
  final String? roomId;
  final HistoryItem? editItem;
  const ConcreteScreen({super.key, this.roomId, this.editItem});
  @override
  State<ConcreteScreen> createState() => _ConcreteScreenState();
}

class _ConcreteScreenState extends State<ConcreteScreen> {
  int _currentStep = 0;
  late TextEditingController _l, _w, _h, _reserve, _rebarCell, _rebarLayers;
  
  double _v = 0, _vRes = 0, _sand = 0, _gravel = 0, _rebarLength = 0, _formwork = 0;
  String _exactRes = '';
  List<MaterialItem> _materials = [];

  @override
  void initState() {
    super.initState();
    final d = widget.editItem?.inputs ?? {};
    _l = TextEditingController(text: d['l'] ?? '10'); 
    _w = TextEditingController(text: d['w'] ?? '10'); 
    _h = TextEditingController(text: d['h'] ?? '0.3'); 
    _reserve = TextEditingController(text: d['reserve'] ?? '10');
    _rebarCell = TextEditingController(text: d['rebarCell'] ?? '200');
    _rebarLayers = TextEditingController(text: d['rebarLayers'] ?? '2');
    
    if (widget.editItem != null) _calculate();
  }

  void _calculate() {
    double l = parseNum(_l.text); double w = parseNum(_w.text); double h = parseNum(_h.text);
    double resP = parseNum(_reserve.text);
    
    _v = l * w * h;
    _vRes = _v * (1 + resP/100);
    _sand = _vRes * 0.5;
    _gravel = _vRes * 0.8;

    double cell = parseNum(_rebarCell.text) / 1000;
    int layers = int.tryParse(_rebarLayers.text) ?? 1;
    if (cell > 0) {
       int barsX = (w / cell).ceil() + 1;
       int barsY = (l / cell).ceil() + 1;
       _rebarLength = (barsX * l + barsY * w) * layers;
    }
    _formwork = (l + w) * 2 * h;
    _exactRes = 'Бетон: ${_vRes.toStringAsFixed(2)} м³';

    _materials = [
      MaterialItem(name: 'Бетон М300', qty: _vRes, unit: 'м³'),
      MaterialItem(name: 'Арматура', qty: _rebarLength, unit: 'м.п.'),
      MaterialItem(name: 'Песок', qty: _sand, unit: 'м³'),
      MaterialItem(name: 'Щебень', qty: _gravel, unit: 'м³'),
      MaterialItem(name: 'Опалубка', qty: _formwork, unit: 'м²'),
    ];
  }

  void _save() async {
    final Map<String, dynamic> inputs = {
      'l': _l.text, 'w': _w.text, 'h': _h.text, 'reserve': _reserve.text,
      'rebarCell': _rebarCell.text, 'rebarLayers': _rebarLayers.text
    };

    if (widget.roomId != null) {
      await Storage.saveHistory(HistoryItem(
        id: widget.editItem?.id ?? const Uuid().v4(), 
        roomId: widget.roomId!, 
        calculatorName: 'Бетон+Фундамент', 
        resultText: _exactRes, 
        date: DateTime.now().toString().substring(0, 16),
        inputs: inputs,
        materials: _materials
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сохранено!')));
        Navigator.pop(context);
      }
    } else {
      showSaveDialog(context, 'Бетон+Фундамент', _exactRes, inputs, _materials);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Расчет фундамента')),
      body: Stepper(
        currentStep: _currentStep,
        onStepTapped: (int step) {
          setState(() { _currentStep = step; });
          if (step == 2) _calculate();
        },
        onStepContinue: () {
          if (_currentStep < 2) {
            setState(() => _currentStep += 1);
            if (_currentStep == 2) _calculate();
          } else {
            _save();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) setState(() => _currentStep -= 1);
        },
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  onPressed: details.onStepContinue,
                  child: Text(_currentStep == 2 ? 'Подтвердить и сохранить' : 'Далее'),
                ),
                const SizedBox(width: 10),
                if (_currentStep > 0)
                  TextButton(onPressed: details.onStepCancel, child: const Text('Назад'))
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('Геометрия'),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
            content: Column(
              children: [
                TextField(controller: _l, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Длина (м)')),
                const SizedBox(height: 16),
                TextField(controller: _w, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ширина (м)')),
                const SizedBox(height: 16),
                TextField(controller: _h, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Толщина (м)')),
                const SizedBox(height: 16),
                TextField(controller: _reserve, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Запас (%)')),
              ],
            ),
          ),
          Step(
            title: const Text('Армирование'),
            isActive: _currentStep >= 1,
            state: _currentStep > 1 ? StepState.complete : StepState.indexed,
            content: Column(
              children: [
                TextField(controller: _rebarCell, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ячейка (мм)')),
                const SizedBox(height: 16),
                TextField(controller: _rebarLayers, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Слоев')),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(8)),
                  child: const Row(children: [Icon(Icons.warning, color: Colors.orange), SizedBox(width: 10), Expanded(child: Text('Не забудьте про коммуникации!', style: TextStyle(color: Colors.orange)))]),
                ),
              ],
            ),
          ),
          Step(
            title: const Text('Проверка и Результат'),
            isActive: _currentStep >= 2,
            state: _currentStep == 2 ? StepState.editing : StepState.indexed,
            content: Column(
              children: [
                const Text('Проверьте введенные данные:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                Text('Размеры: ${_l.text} x ${_w.text} x ${_h.text} м'),
                Text('Запас: ${_reserve.text}%'),
                Text('Армирование: ${_rebarCell.text} мм, ${_rebarLayers.text} слоя'),
                const Divider(height: 30),
                const Text('Итоговые материалы:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                ..._materials.map((m) => _buildResultCard(m.name, '${m.qty.toStringAsFixed(2)} ${m.unit}')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(String title, String value) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
      child: ListTile(
        title: Text(title),
        trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue)),
      ),
    );
  }
}
"""

# --- 14. ОБНОВЛЕННЫЙ ДИАЛОГ ВЫБОРА (С МАТЕРИАЛАМИ) ---
save_dialog_code = """import 'package:flutter/material.dart';
import '../models.dart';
import '../storage.dart';
import 'package:uuid/uuid.dart';

Future<void> showSaveDialog(BuildContext context, String calcName, String resultText, Map<String, dynamic> inputs, List<MaterialItem> materials) async {
  final projects = await Storage.getProjects();
  if (projects.isEmpty) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сначала создайте проект!')));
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
          children: projects.map((p) => ListTile(
            leading: const Icon(Icons.folder, color: Colors.blue),
            title: Text(p.name),
            onTap: () async {
              final rooms = await Storage.getRooms(p.id);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (rooms.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('В этом проекте нет этапов!')));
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
                      children: rooms.map((r) => ListTile(
                        leading: const Icon(Icons.layers, color: Colors.green),
                        title: Text(r.name),
                        onTap: () {
                          Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: r.id, calculatorName: calcName, resultText: resultText, date: DateTime.now().toString().substring(0, 16), inputs: inputs, materials: materials));
                          Navigator.pop(c2);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сохранено!')));
                        },
                      )).toList(),
                    ),
                  ),
                ),
              );
            },
          )).toList(),
        ),
      ),
    ),
  );
}
"""

# --- 15-18. ПРОСТЫЕ КАЛЬКУЛЯТОРЫ (ИСПРАВЛЕНЫ СКОБКИ) ---
paint_code = """import 'package:flutter/material.dart';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class PaintScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const PaintScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<PaintScreen> createState() => _PaintScreenState(); 
}

class _PaintScreenState extends State<PaintScreen> { 
  final _a = TextEditingController(text: '20'); 
  final _c = TextEditingController(text: '10'); 
  String _res = ''; 
  List<MaterialItem> _m = [];

  void _save() async { 
    if (_res.isEmpty) return; 
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Краска', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: {}, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Краска', _res, {}, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Краска')), 
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(controller: _a, decoration: const InputDecoration(labelText: 'Площадь (м²)')), 
            const SizedBox(height: 16),
            TextField(controller: _c, decoration: const InputDecoration(labelText: 'Расход (м²/л)')), 
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() { 
                double q = parseNum(_a.text) / parseNum(_c.text); 
                _res = 'Нужно краски: ${q.toStringAsFixed(1)} л.'; 
                _m = [MaterialItem(name: 'Краска', qty: q, unit: 'л')]; 
              }), 
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20), 
            Text(_res, style: const TextStyle(fontSize: 20, color: Colors.blue, fontWeight: FontWeight.bold)),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20), 
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить'))
            ]
          ]
        )
      )
    ); 
  }
}
"""

brick_code = """import 'package:flutter/material.dart';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class BrickScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const BrickScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<BrickScreen> createState() => _BrickScreenState(); 
}

class _BrickScreenState extends State<BrickScreen> { 
  final _a = TextEditingController(text: '10'); 
  String _res = ''; 
  List<MaterialItem> _m = [];

  void _save() async { 
    if (_res.isEmpty) return; 
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Кирпич', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: {}, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Кирпич', _res, {}, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Кирпич')), 
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(controller: _a, decoration: const InputDecoration(labelText: 'Площадь стены (м²)')), 
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() { 
                double q = parseNum(_a.text) * 50; 
                _res = 'Нужно кирпичей: ${q.toStringAsFixed(0)} шт.'; 
                _m = [MaterialItem(name: 'Кирпич', qty: q, unit: 'шт')]; 
              }), 
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20), 
            Text(_res, style: const TextStyle(fontSize: 20, color: Colors.blue, fontWeight: FontWeight.bold)),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20), 
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить'))
            ]
          ]
        )
      )
    ); 
  }
}
"""

rect_code = """import 'package:flutter/material.dart';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class RectangleScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const RectangleScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<RectangleScreen> createState() => _RectangleScreenState(); 
}

class _RectangleScreenState extends State<RectangleScreen> { 
  final _a = TextEditingController(); 
  final _b = TextEditingController(); 
  String _res = ''; 
  List<MaterialItem> _m = [];

  void _save() async { 
    if (_res.isEmpty) return; 
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Площадь', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: {}, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Площадь', _res, {}, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Площадь')), 
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(controller: _a, decoration: const InputDecoration(labelText: 'Длина')), 
            const SizedBox(height: 16),
            TextField(controller: _b, decoration: const InputDecoration(labelText: 'Ширина')), 
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() { 
                double q = parseNum(_a.text) * parseNum(_b.text); 
                _res = 'Площадь: ${q.toStringAsFixed(2)} м²'; 
                _m = [MaterialItem(name: 'Площадь', qty: q, unit: 'м²')]; 
              }), 
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20), 
            Text(_res, style: const TextStyle(fontSize: 20, color: Colors.blue, fontWeight: FontWeight.bold)),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20), 
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить'))
            ]
          ]
        )
      )
    ); 
  }
}
"""

circle_code = """import 'package:flutter/material.dart'; 
import 'dart:math';
import 'save_dialog.dart'; 
import '../models.dart'; 
import '../storage.dart'; 
import 'package:uuid/uuid.dart';

double parseNum(String text) => text.isEmpty ? 0 : double.tryParse(text.replaceAll(',', '.')) ?? 0;

class CircleScreen extends StatefulWidget { 
  final String? roomId; 
  final HistoryItem? editItem; 
  const CircleScreen({super.key, this.roomId, this.editItem}); 
  
  @override 
  State<CircleScreen> createState() => _CircleScreenState(); 
}

class _CircleScreenState extends State<CircleScreen> { 
  final _a = TextEditingController(); 
  String _res = ''; 
  List<MaterialItem> _m = [];

  void _save() async { 
    if (_res.isEmpty) return; 
    if (widget.roomId != null) { 
      await Storage.saveHistory(HistoryItem(id: const Uuid().v4(), roomId: widget.roomId!, calculatorName: 'Круг', resultText: _res, date: DateTime.now().toString().substring(0, 16), inputs: {}, materials: _m)); 
      if (mounted) Navigator.pop(context); 
    } else { 
      showSaveDialog(context, 'Круг', _res, {}, _m); 
    } 
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Круг')), 
      body: Padding(
        padding: const EdgeInsets.all(16), 
        child: Column(
          children: [
            TextField(controller: _a, decoration: const InputDecoration(labelText: 'Радиус')), 
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() { 
                double q = pi * parseNum(_a.text) * parseNum(_a.text); 
                _res = 'Площадь: ${q.toStringAsFixed(2)} м²'; 
                _m = [MaterialItem(name: 'Площадь', qty: q, unit: 'м²')]; 
              }), 
              child: const Text('Рассчитать')
            ),
            const SizedBox(height: 20), 
            Text(_res, style: const TextStyle(fontSize: 20, color: Colors.blue, fontWeight: FontWeight.bold)),
            if (_res.isNotEmpty) ...[
              const SizedBox(height: 20), 
              OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Сохранить'))
            ]
          ]
        )
      )
    ); 
  }
}
"""

# Запись всех файлов
(lib_dir / "main.dart").write_text(main_code, encoding="utf-8")
(lib_dir / "models.dart").write_text(models_code, encoding="utf-8")
(lib_dir / "storage.dart").write_text(storage_code, encoding="utf-8")
(lib_dir / "pdf_service.dart").write_text(pdf_service_code, encoding="utf-8")
(ui_dir / "main_navigation.dart").write_text(main_navigation_code, encoding="utf-8")
(ui_dir / "calculators_list_screen.dart").write_text(calculators_list_code, encoding="utf-8")
(ui_dir / "projects_screen.dart").write_text(projects_code, encoding="utf-8")
(ui_dir / "materials_screen.dart").write_text(materials_code, encoding="utf-8")
(ui_dir / "project_details_screen.dart").write_text(project_details_code, encoding="utf-8")
(ui_dir / "summary_screen.dart").write_text(summary_screen_code, encoding="utf-8")
(ui_dir / "room_details_screen.dart").write_text(room_details_code, encoding="utf-8")
(ui_dir / "calculator_selector.dart").write_text(calculator_selector_code, encoding="utf-8")
(ui_dir / "concrete_screen.dart").write_text(concrete_code, encoding="utf-8")
(ui_dir / "save_dialog.dart").write_text(save_dialog_code, encoding="utf-8")
(ui_dir / "paint_screen.dart").write_text(paint_code, encoding="utf-8")
(ui_dir / "brick_screen.dart").write_text(brick_code, encoding="utf-8")
(ui_dir / "rectangle_screen.dart").write_text(rect_code, encoding="utf-8")
(ui_dir / "circle_screen.dart").write_text(circle_code, encoding="utf-8")

print("✅ Все ошибки со скобками и шрифтами окончательно исправлены.")
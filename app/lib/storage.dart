import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class Storage {
  static const _projectsKey = 'projects';
  static const _roomsKey = 'rooms';
  static const _historyKey = 'history';

  // --- ПРОЕКТЫ ---
  static Future<List<Project>> getProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_projectsKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => Project.fromJson(e)).toList();
  }

  static Future<void> addProject(Project project) async {
    final prefs = await SharedPreferences.getInstance();
    final projects = await getProjects();
    projects.add(project);
    await prefs.setString(_projectsKey, jsonEncode(projects.map((e) => e.toJson()).toList()));
  }

  static Future<void> updateProject(Project project) async {
    final prefs = await SharedPreferences.getInstance();
    final projects = await getProjects();
    final idx = projects.indexWhere((p) => p.id == project.id);
    if (idx >= 0) {
      projects[idx] = project;
      await prefs.setString(_projectsKey, jsonEncode(projects.map((e) => e.toJson()).toList()));
    }
  }

  static Future<void> deleteProject(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final pJson = prefs.getString(_projectsKey);
    if (pJson != null) {
      List p = jsonDecode(pJson);
      p.removeWhere((x) => x['id'] == projectId);
      await prefs.setString(_projectsKey, jsonEncode(p));
    }
    final rJson = prefs.getString(_roomsKey);
    if (rJson != null) {
      List r = jsonDecode(rJson);
      final roomIds = r.where((x) => x['projectId'] == projectId).map((x) => x['id']).toList();
      r.removeWhere((x) => x['projectId'] == projectId);
      await prefs.setString(_roomsKey, jsonEncode(r));

      final hJson = prefs.getString(_historyKey);
      if (hJson != null) {
        List h = jsonDecode(hJson);
        h.removeWhere((x) => roomIds.contains(x['roomId']));
        await prefs.setString(_historyKey, jsonEncode(h));
      }
    }
    await prefs.remove('project_works_$projectId');
    await prefs.remove('delivery_cost_$projectId');
    await prefs.remove('saved_estimates_$projectId');
  }

  // --- ЭТАПЫ (ROOMS) ---
  static Future<List<Room>> getRooms(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_roomsKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list
        .map((e) => Room.fromJson(e))
        .where((r) => r.projectId == projectId)
        .toList();
  }

  static Future<void> addRoom(Room room) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_roomsKey);
    List list = jsonStr != null ? jsonDecode(jsonStr) : [];
    list.add(room.toJson());
    await prefs.setString(_roomsKey, jsonEncode(list));
  }

  static Future<void> deleteRoom(String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    final roomsJson = prefs.getString(_roomsKey);
    if (roomsJson != null) {
      List rooms = jsonDecode(roomsJson);
      rooms.removeWhere((r) => r['id'] == roomId);
      await prefs.setString(_roomsKey, jsonEncode(rooms));
    }
    final histJson = prefs.getString(_historyKey);
    if (histJson != null) {
      List hist = jsonDecode(histJson);
      hist.removeWhere((h) => h['roomId'] == roomId);
      await prefs.setString(_historyKey, jsonEncode(hist));
    }
  }

  static Future<void> updateRoomName(String roomId, String newName) async {
    final prefs = await SharedPreferences.getInstance();
    final roomsJson = prefs.getString(_roomsKey);
    if (roomsJson == null) return;
    List rooms = jsonDecode(roomsJson);
    for (var r in rooms) {
      if (r['id'] == roomId) r['name'] = newName;
    }
    await prefs.setString(_roomsKey, jsonEncode(rooms));
  }

  // --- ИСТОРИЯ (РАСЧЕТЫ) ---
  static Future<List<HistoryItem>> getHistory(String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_historyKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list
        .map((e) => HistoryItem.fromJson(e))
        .where((h) => h.roomId == roomId)
        .toList();
  }

  static Future<void> saveHistory(HistoryItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_historyKey);
    List list = jsonStr != null ? jsonDecode(jsonStr) : [];
    
    final idx = list.indexWhere((h) => h['id'] == item.id);
    if (idx >= 0) {
      list[idx] = item.toJson();
    } else {
      list.add(item.toJson());
    }
    await prefs.setString(_historyKey, jsonEncode(list));
  }

  static Future<void> deleteHistory(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_historyKey);
    if (jsonStr == null) return;
    List list = jsonDecode(jsonStr);
    list.removeWhere((h) => h['id'] == id);
    await prefs.setString(_historyKey, jsonEncode(list));
  }

  static Future<List<HistoryItem>> getAllHistoryForProject(String projectId) async {
    final rooms = await getRooms(projectId);
    final roomIds = rooms.map((r) => r.id).toSet();
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_historyKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list
        .map((e) => HistoryItem.fromJson(e))
        .where((h) => roomIds.contains(h.roomId))
        .toList();
  }

  // --- PRO-ВЕРСИЯ ---
  static Future<bool> getIsPro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isPro') ?? false;
  }

  static Future<void> setIsPro(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isPro', val);
  }

  // --- БЕТА-ТЕСТ (ТАЙМЕР) ---
  static Future<void> initInstallDate() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('first_install_date')) {
      await prefs.setString('first_install_date', DateTime.now().toIso8601String());
    }
  }

  static Future<int> getDaysPassed() async {
    final prefs = await SharedPreferences.getInstance();
    final dateStr = prefs.getString('first_install_date');
    if (dateStr == null) return 0;
    final date = DateTime.parse(dateStr);
    return DateTime.now().difference(date).inDays;
  }

  // --- ДАННЫЕ КОМПАНИИ (ДЛЯ КП) ---
  static Future<Map<String, String>> getCompanyProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'name': prefs.getString('comp_name') ?? '',
      'phone': prefs.getString('comp_phone') ?? '',
      'email': prefs.getString('comp_email') ?? '',
      'site': prefs.getString('comp_site') ?? '',
    };
  }

  static Future<void> saveCompanyProfile(String name, String phone, String email, String site) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('comp_name', name);
    await prefs.setString('comp_phone', phone);
    await prefs.setString('comp_email', email);
    await prefs.setString('comp_site', site);
  }

  // --- ЦЕНЫ НА МАТЕРИАЛЫ И НАЦЕНКА ---
  static Future<Map<String, double>> getMaterialPrices() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('material_prices');
    if (jsonStr == null) return {};
    final Map<String, dynamic> map = jsonDecode(jsonStr);
    return map.map((key, value) => MapEntry(key, (value as num).toDouble()));
  }

  static Future<void> saveMaterialPrices(Map<String, double> prices) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('material_prices', jsonEncode(prices));
  }

  static Future<double> getMarkup() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('markup_percent') ?? 0.0;
  }

  static Future<void> saveMarkup(double markup) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('markup_percent', markup);
  }

  // --- СПРАВОЧНИК РАБОТ ---
  static Future<Map<String, dynamic>> getWorks() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('works_data');
    if (jsonStr == null) return {};
    return jsonDecode(jsonStr);
  }

  static Future<void> saveWorks(Map<String, dynamic> works) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('works_data', jsonEncode(works));
  }

  // --- РАБОТЫ ДЛЯ КОНКРЕТНОГО ПРОЕКТА ---
  static Future<List<Map<String, dynamic>>> getProjectWorks(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('project_works_$projectId');
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> saveProjectWorks(String projectId, List<Map<String, dynamic>> works) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('project_works_$projectId', jsonEncode(works));
  }

  // --- ДОСТАВКА И СОХРАНЕННЫЕ СМЕТЫ ---
  static Future<double> getDeliveryCost(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('delivery_cost_$projectId') ?? 0.0;
  }

  static Future<void> saveDeliveryCost(String projectId, double cost) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('delivery_cost_$projectId', cost);
  }

  static Future<List<SavedEstimate>> getSavedEstimates(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('saved_estimates_$projectId');
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => SavedEstimate.fromJson(e)).toList();
  }

  static Future<void> saveEstimate(String projectId, SavedEstimate est) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getSavedEstimates(projectId);
    list.add(est);
    await prefs.setString('saved_estimates_$projectId', jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  static Future<void> deleteEstimate(String projectId, String estId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getSavedEstimates(projectId);
    list.removeWhere((e) => e.id == estId);
    await prefs.setString('saved_estimates_$projectId', jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  // --- МИГРАЦИЯ БАЗЫ ДАННЫХ (АВТООБНОВЛЕНИЕ) ---
  static Future<void> checkAndMigrate() async {
    final prefs = await SharedPreferences.getInstance();
    final dbVersion = prefs.getInt('db_version') ?? 1;

    if (dbVersion < 2) {
      final currentPrices = await getMaterialPrices();
      final Map<String, double> newMaterials = {
        'Вязальная проволока': 120.0, 'Геотекстиль': 50.0, 'Доска опалубки 40х150 (6м)': 600.0,
        'Гвозди 3.5х90 (опалубка)': 2.0, 'Саморезы 4.2х75 (опалубка)': 3.0, 'Крепёж ГКЛ': 2.0,
        'Крепеж каркаса': 1.0, 'Утеплитель': 300.0, 'Мембрана': 50.0, 'Пароизоляция': 60.0,
        'Профнастил М20': 600.0, 'Металлочерепица Монтеррей': 700.0,
      };
      for (var entry in newMaterials.entries) {
        if (!currentPrices.containsKey(entry.key)) currentPrices[entry.key] = entry.value;
      }
      await saveMaterialPrices(currentPrices);
    }

    if (dbVersion < 3) {
      final keys = prefs.getKeys().where((k) => k.startsWith('saved_estimates_')).toList();
      for (var key in keys) {
        await prefs.remove(key);
      }
    }

    await prefs.setInt('db_version', 3); 
  }

  // --- РЕЗЕРВНОЕ КОПИРОВАНИЕ ---
  static Future<String> exportAllData() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> allData = {};
    for (String key in prefs.getKeys()) {
      final val = prefs.get(key);
      if (val != null) allData[key] = val;
    }
    return jsonEncode(allData);
  }

  static Future<bool> importAllData(String jsonStr) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      await prefs.clear(); 
      for (var entry in data.entries) {
        if (entry.value is bool) await prefs.setBool(entry.key, entry.value);
        else if (entry.value is int) await prefs.setInt(entry.key, entry.value);
        else if (entry.value is double) await prefs.setDouble(entry.key, entry.value);
        else if (entry.value is String) await prefs.setString(entry.key, entry.value);
      }
      return true;
    } catch (e) { return false; }
  }
}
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
static Future<void> deleteProject(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    // 1. Удаляем сам проект
    final pJson = prefs.getString(_projectsKey);
    if (pJson != null) {
      List p = jsonDecode(pJson);
      p.removeWhere((x) => x['id'] == projectId);
      await prefs.setString(_projectsKey, jsonEncode(p));
    }
    // 2. Находим и удаляем этапы этого проекта
    final rJson = prefs.getString(_roomsKey);
    if (rJson != null) {
      List r = jsonDecode(rJson);
      final roomIds = r.where((x) => x['projectId'] == projectId).map((x) => x['id']).toList();
      r.removeWhere((x) => x['projectId'] == projectId);
      await prefs.setString(_roomsKey, jsonEncode(r));

      // 3. Удаляем расчеты этих этапов
      final hJson = prefs.getString(_historyKey);
      if (hJson != null) {
        List h = jsonDecode(hJson);
        h.removeWhere((x) => roomIds.contains(x['roomId']));
        await prefs.setString(_historyKey, jsonEncode(h));
      }
    }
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
    // Удаляем этап
    final roomsJson = prefs.getString(_roomsKey);
    if (roomsJson != null) {
      List rooms = jsonDecode(roomsJson);
      rooms.removeWhere((r) => r['id'] == roomId);
      await prefs.setString(_roomsKey, jsonEncode(rooms));
    }
    // Удаляем расчеты этого этапа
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
}
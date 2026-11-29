import 'dart:convert';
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

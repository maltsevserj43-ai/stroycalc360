import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'models.dart';

class Storage {
  static const _projectsKey = 'projects';
  static const _roomsKey = 'rooms';
  static const _historyKey = 'history';
  static const _templatesKey = 'project_templates';
  static const _actsKey = 'work_acts';
  static const _suppliesKey = 'supplies';
  static const _paymentsKey = 'client_payments';

  // --- ПРОЕКТЫ ---
  static Future<List<Project>> getProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_projectsKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => Project.fromJson(Map<String, dynamic>.from(e))).toList();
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

    final actsJson = prefs.getString(_actsKey);
    if (actsJson != null) {
      List acts = jsonDecode(actsJson);
      acts.removeWhere((a) => a['projectId'] == projectId);
      await prefs.setString(_actsKey, jsonEncode(acts));
    }
    final supJson = prefs.getString(_suppliesKey);
    if (supJson != null) {
      List sup = jsonDecode(supJson);
      sup.removeWhere((s) => s['projectId'] == projectId);
      await prefs.setString(_suppliesKey, jsonEncode(sup));
    }
    final payJson = prefs.getString(_paymentsKey);
    if (payJson != null) {
      List pay = jsonDecode(payJson);
      pay.removeWhere((p) => p['projectId'] == projectId);
      await prefs.setString(_paymentsKey, jsonEncode(pay));
    }
  }

  // --- ЭТАПЫ ---
  static Future<List<Room>> getRooms(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_roomsKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => Room.fromJson(Map<String, dynamic>.from(e)))
        .where((r) => r.projectId == projectId).toList();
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

  static Future<void> updateRoom(Room room) async {
    final prefs = await SharedPreferences.getInstance();
    final roomsJson = prefs.getString(_roomsKey);
    if (roomsJson == null) return;
    List rooms = jsonDecode(roomsJson);
    final idx = rooms.indexWhere((r) => r['id'] == room.id);
    if (idx >= 0) {
      rooms[idx] = room.toJson();
      await prefs.setString(_roomsKey, jsonEncode(rooms));
    }
  }

  // --- ИСТОРИЯ ---
  static Future<List<HistoryItem>> getHistory(String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_historyKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e)))
        .where((h) => h.roomId == roomId).toList();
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
    return list.map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e)))
        .where((h) => roomIds.contains(h.roomId)).toList();
  }

  // --- PRO / ТАРИФ ---
  static Future<bool> getIsPro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isPro') ?? false;
  }

  static Future<void> setIsPro(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isPro', val);
  }

  // --- ТАЙМЕР ТРИАЛА ---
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

  // --- КОМПАНИЯ ---
  static Future<Map<String, String>> getCompanyProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'name': prefs.getString('comp_name') ?? '',
      'phone': prefs.getString('comp_phone') ?? '',
      'email': prefs.getString('comp_email') ?? '',
      'site': prefs.getString('comp_site') ?? '',
      'inn': prefs.getString('comp_inn') ?? '',
      'ogrn': prefs.getString('comp_ogrn') ?? '',
      'legal_address': prefs.getString('comp_legal_address') ?? '',
      'bank': prefs.getString('comp_bank') ?? '',
      'bik': prefs.getString('comp_bik') ?? '',
      'rs': prefs.getString('comp_rs') ?? '',
      'ks': prefs.getString('comp_ks') ?? '',
    };
  }

  static Future<void> saveCompanyProfile(
    String name, String phone, String email, String site, {
    String inn = '', String ogrn = '', String legalAddress = '',
    String bank = '', String bik = '', String rs = '', String ks = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('comp_name', name);
    await prefs.setString('comp_phone', phone);
    await prefs.setString('comp_email', email);
    await prefs.setString('comp_site', site);
    await prefs.setString('comp_inn', inn);
    await prefs.setString('comp_ogrn', ogrn);
    await prefs.setString('comp_legal_address', legalAddress);
    await prefs.setString('comp_bank', bank);
    await prefs.setString('comp_bik', bik);
    await prefs.setString('comp_rs', rs);
    await prefs.setString('comp_ks', ks);
  }

  // --- ЦЕНЫ / НАЦЕНКА ---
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

  // --- РАБОТЫ ---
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

  // --- ДОСТАВКА / ВЕРСИИ СМЕТ ---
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
    return list.map((e) => SavedEstimate.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<int> _nextEstimateVersion(String projectId) async {
    final list = await getSavedEstimates(projectId);
    int maxV = 0;
    for (var e in list) {
      if (e.version > maxV) maxV = e.version;
    }
    return maxV + 1;
  }

  static Future<SavedEstimate> saveEstimate(String projectId, SavedEstimate est) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getSavedEstimates(projectId);
    final version = await _nextEstimateVersion(projectId);
    final saved = est.copyWith(version: version);
    list.add(saved);
    await prefs.setString('saved_estimates_$projectId',
        jsonEncode(list.map((e) => e.toJson()).toList()));
    return saved;
  }

  static Future<void> updateEstimateMeta(String projectId, SavedEstimate est) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getSavedEstimates(projectId);
    final idx = list.indexWhere((e) => e.id == est.id);
    if (idx >= 0) {
      list[idx] = est;
      await prefs.setString('saved_estimates_$projectId',
          jsonEncode(list.map((e) => e.toJson()).toList()));
    }
  }

  static Future<void> deleteEstimate(String projectId, String estId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getSavedEstimates(projectId);
    list.removeWhere((e) => e.id == estId);
    await prefs.setString('saved_estimates_$projectId',
        jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  // --- АКТЫ КС-2 ---
  static Future<List<WorkAct>> getActs(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_actsKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list.map((e) => WorkAct.fromJson(Map<String, dynamic>.from(e)))
        .where((a) => a.projectId == projectId).toList();
  }

  static Future<String> nextActNumber(String projectId) async {
    final acts = await getActs(projectId);
    int maxNum = 0;
    final year = DateTime.now().year;
    final reg = RegExp(r'^А-(\d+)/');
    for (var a in acts) {
      final m = reg.firstMatch(a.number);
      if (m != null) {
        final n = int.tryParse(m.group(1) ?? '') ?? 0;
        if (n > maxNum) maxNum = n;
      }
    }
    final next = maxNum + 1;
    return 'А-${next.toString().padLeft(2, '0')}/$year/СК360';
  }

  static Future<String> nextContractNumber(String projectId) async {
    final year = DateTime.now().year;
    int maxNum = 0;
    final reg = RegExp(r'^Д-(\d+)/');
    final projects = await getProjects();
    for (var p in projects) {
      final m = reg.firstMatch(p.contractNumber);
      if (m != null) {
        final n = int.tryParse(m.group(1) ?? '') ?? 0;
        if (n > maxNum) maxNum = n;
      }
    }
    final next = maxNum + 1;
    return 'Д-${next.toString().padLeft(2, '0')}/$year/СК360';
  }

  static Future<void> saveAct(WorkAct act) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_actsKey);
    List list = jsonStr != null ? jsonDecode(jsonStr) : [];
    final idx = list.indexWhere((a) => a['id'] == act.id);
    if (idx >= 0) {
      list[idx] = act.toJson();
    } else {
      list.add(act.toJson());
    }
    await prefs.setString(_actsKey, jsonEncode(list));
  }

  static Future<void> deleteAct(String actId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_actsKey);
    if (jsonStr == null) return;
    List list = jsonDecode(jsonStr);
    list.removeWhere((a) => a['id'] == actId);
    await prefs.setString(_actsKey, jsonEncode(list));
  }

  // --- ПОСТАВКИ ---
  static Future<List<SupplyItem>> getSupplies(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_suppliesKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list
        .map((e) => SupplyItem.fromJson(Map<String, dynamic>.from(e)))
        .where((s) => s.projectId == projectId)
        .toList();
  }

  static Future<void> saveSupply(SupplyItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_suppliesKey);
    List list = jsonStr != null ? jsonDecode(jsonStr) : [];
    final idx = list.indexWhere((s) => s['id'] == item.id);
    if (idx >= 0) {
      list[idx] = item.toJson();
    } else {
      list.add(item.toJson());
    }
    await prefs.setString(_suppliesKey, jsonEncode(list));
  }

  static Future<void> deleteSupply(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_suppliesKey);
    if (jsonStr == null) return;
    List list = jsonDecode(jsonStr);
    list.removeWhere((s) => s['id'] == id);
    await prefs.setString(_suppliesKey, jsonEncode(list));
  }

  static Future<List<SupplyItem>> syncSuppliesWithEstimate(String projectId) async {
    final history = await getAllHistoryForProject(projectId);
    final existing = await getSupplies(projectId);

    final needMap = <String, double>{};
    final unitMap = <String, String>{};
    for (var h in history) {
      for (var m in h.materials) {
        needMap[m.name] = (needMap[m.name] ?? 0) + m.qty;
        unitMap[m.name] = m.unit;
      }
    }

    final updated = <SupplyItem>[];
    final used = <String>{};

    for (var s in existing) {
      if (needMap.containsKey(s.materialName) && !used.contains(s.materialName)) {
        updated.add(s.copyWith(need: needMap[s.materialName]!));
        used.add(s.materialName);
      } else {
        updated.add(s);
        used.add(s.materialName);
      }
    }

    for (var entry in needMap.entries) {
      if (!used.contains(entry.key)) {
        updated.add(SupplyItem(
          id: const Uuid().v4(),
          projectId: projectId,
          materialName: entry.key,
          unit: unitMap[entry.key] ?? '',
          need: entry.value,
        ));
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_suppliesKey);
    List all = jsonStr != null ? jsonDecode(jsonStr) : [];
    all.removeWhere((s) => s['projectId'] == projectId);
    all.addAll(updated.map((e) => e.toJson()));
    await prefs.setString(_suppliesKey, jsonEncode(all));

    return updated;
  }

  // --- ПОСТУПЛЕНИЯ ---
  static Future<List<ClientPayment>> getPayments(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_paymentsKey);
    if (jsonStr == null) return [];
    final List list = jsonDecode(jsonStr);
    return list
        .map((e) => ClientPayment.fromJson(Map<String, dynamic>.from(e)))
        .where((p) => p.projectId == projectId)
        .toList();
  }

  static Future<void> savePayment(ClientPayment payment) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_paymentsKey);
    List list = jsonStr != null ? jsonDecode(jsonStr) : [];
    final idx = list.indexWhere((p) => p['id'] == payment.id);
    if (idx >= 0) {
      list[idx] = payment.toJson();
    } else {
      list.add(payment.toJson());
    }
    await prefs.setString(_paymentsKey, jsonEncode(list));
  }

  static Future<void> deletePayment(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_paymentsKey);
    if (jsonStr == null) return;
    List list = jsonDecode(jsonStr);
    list.removeWhere((p) => p['id'] == id);
    await prefs.setString(_paymentsKey, jsonEncode(list));
  }

  // --- ВСТРОЕННЫЕ ШАБЛОНЫ (v1.3.1 — пересчитанные) ---
  static List<ProjectTemplate> _builtInTemplates() {
    return [
      // ================= ГАРАЖ 6×8 (48 м²) =================
      ProjectTemplate(
        id: 'builtin_garage',
        name: 'Гараж 6×8',
        stages: [
          TemplateStage(
            name: 'Фундамент',
            materials: [
              MaterialItem(name: 'Бетон М300', qty: 10.0, unit: 'м³'),
              MaterialItem(name: 'Арматура', qty: 600.0, unit: 'м.п.'),
              MaterialItem(name: 'Песок', qty: 5.0, unit: 'м³'),
              MaterialItem(name: 'Щебень', qty: 8.0, unit: 'м³'),
              MaterialItem(name: 'Геотекстиль', qty: 55.0, unit: 'м²'),
              MaterialItem(name: 'Доска опалубки 40х150 (6м)', qty: 20.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 3.5х90 (опалубка)', qty: 400.0, unit: 'шт'),
              MaterialItem(name: 'Саморезы 4.2х75 (опалубка)', qty: 250.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Земляные работы (м³)', 'price': 800.0, 'qty': 25.0},
              {'name': 'Заливка фундамента (м³)', 'price': 3000.0, 'qty': 10.0},
              {'name': 'Вязка арматуры (м.п.)', 'price': 30.0, 'qty': 600.0},
            ],
          ),
          TemplateStage(
            name: 'Стены',
            materials: [
              MaterialItem(name: 'Кирпич', qty: 8500.0, unit: 'шт'),
              MaterialItem(name: 'Раствор', qty: 5.0, unit: 'м³'),
            ],
            works: [
              {'name': 'Кладка стен (м³)', 'price': 2500.0, 'qty': 20.0},
            ],
          ),
          TemplateStage(
            name: 'Стропильная система',
            materials: [
              MaterialItem(name: 'Доска стропильная 50х200 (6м)', qty: 14.0, unit: 'шт'),
              MaterialItem(name: 'Мауэрлат 150х150', qty: 28.0, unit: 'м.п.'),
              MaterialItem(name: 'Брусок 50х50 (вентзазор, 3м)', qty: 23.0, unit: 'шт'),
              MaterialItem(name: 'Шпилька М20х500', qty: 28.0, unit: 'шт'),
              MaterialItem(name: 'Гайка М20', qty: 28.0, unit: 'шт'),
              MaterialItem(name: 'Шайба увел. М20', qty: 28.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 4х100', qty: 170.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 5х150', qty: 60.0, unit: 'шт'),
              MaterialItem(name: 'Анкер клиновой 10х100', qty: 36.0, unit: 'шт'),
              MaterialItem(name: 'Огнебиозащита (концентрат)', qty: 2.0, unit: 'л'),
              MaterialItem(name: 'Кисть макловица', qty: 2.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Монтаж стропильной системы (м²)', 'price': 1000.0, 'qty': 48.0},
            ],
          ),
          TemplateStage(
            name: 'Кровля',
            materials: [
              MaterialItem(name: 'Металлочерепица Монтеррей, лист 4.93 м (65.0 м²)', qty: 16.0, unit: 'шт'),
              MaterialItem(name: 'Обрешетка 25х100', qty: 200.0, unit: 'м.п.'),
              MaterialItem(name: 'Утеплитель 200мм', qty: 55.0, unit: 'м²'),
              MaterialItem(name: 'Мембрана', qty: 63.0, unit: 'м²'),
              MaterialItem(name: 'Пароизоляция', qty: 63.0, unit: 'м²'),
              MaterialItem(name: 'Конек 2м', qty: 6.0, unit: 'шт'),
              MaterialItem(name: 'Торцевая планка 2м', qty: 9.0, unit: 'шт'),
              MaterialItem(name: 'Карнизная планка 2м', qty: 11.0, unit: 'шт'),
              MaterialItem(name: 'Снегозадержатель 3м', qty: 4.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Монтаж кровли (м²)', 'price': 1200.0, 'qty': 65.0},
              {'name': 'Утепление кровли (м²)', 'price': 400.0, 'qty': 55.0},
            ],
          ),
          TemplateStage(
            name: 'Полы',
            materials: [
              MaterialItem(name: 'Бетон М300', qty: 4.0, unit: 'м³'),
              MaterialItem(name: 'Арм. сетка', qty: 55.0, unit: 'м²'),
            ],
            works: [
              {'name': 'Стяжка пола (м²)', 'price': 600.0, 'qty': 48.0},
            ],
          ),
        ],
      ),

      // ================= ХОЗБЛОК 3×6 (18 м²) =================
      ProjectTemplate(
        id: 'builtin_utility',
        name: 'Хозблок 3×6',
        stages: [
          TemplateStage(
            name: 'Фундамент',
            materials: [
              MaterialItem(name: 'Бетон М300', qty: 3.0, unit: 'м³'),
              MaterialItem(name: 'Арматура', qty: 200.0, unit: 'м.п.'),
              MaterialItem(name: 'Песок', qty: 2.0, unit: 'м³'),
              MaterialItem(name: 'Щебень', qty: 3.0, unit: 'м³'),
              MaterialItem(name: 'Геотекстиль', qty: 22.0, unit: 'м²'),
            ],
            works: [
              {'name': 'Земляные работы (м³)', 'price': 800.0, 'qty': 10.0},
              {'name': 'Заливка фундамента (м³)', 'price': 3000.0, 'qty': 3.0},
            ],
          ),
          TemplateStage(
            name: 'Стены',
            materials: [
              MaterialItem(name: 'Кирпич', qty: 5000.0, unit: 'шт'),
              MaterialItem(name: 'Раствор', qty: 3.0, unit: 'м³'),
            ],
            works: [
              {'name': 'Кладка стен (м³)', 'price': 2500.0, 'qty': 8.0},
            ],
          ),
          TemplateStage(
            name: 'Стропильная система',
            materials: [
              MaterialItem(name: 'Доска стропильная 50х200 (6м)', qty: 10.0, unit: 'шт'),
              MaterialItem(name: 'Мауэрлат 150х150', qty: 18.0, unit: 'м.п.'),
              MaterialItem(name: 'Брусок 50х50 (вентзазор, 3м)', qty: 8.0, unit: 'шт'),
              MaterialItem(name: 'Шпилька М20х500', qty: 18.0, unit: 'шт'),
              MaterialItem(name: 'Гайка М20', qty: 18.0, unit: 'шт'),
              MaterialItem(name: 'Шайба увел. М20', qty: 18.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 4х100', qty: 120.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 5х150', qty: 40.0, unit: 'шт'),
              MaterialItem(name: 'Анкер клиновой 10х100', qty: 24.0, unit: 'шт'),
              MaterialItem(name: 'Огнебиозащита (концентрат)', qty: 1.0, unit: 'л'),
              MaterialItem(name: 'Кисть макловица', qty: 1.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Монтаж стропильной системы (м²)', 'price': 1000.0, 'qty': 18.0},
            ],
          ),
          TemplateStage(
            name: 'Кровля',
            materials: [
              MaterialItem(name: 'Металлочерепица Монтеррей, лист 2.15 м (25.0 м²)', qty: 9.0, unit: 'шт'),
              MaterialItem(name: 'Обрешетка 25х100', qty: 80.0, unit: 'м.п.'),
              MaterialItem(name: 'Утеплитель 200мм', qty: 20.0, unit: 'м²'),
              MaterialItem(name: 'Мембрана', qty: 23.0, unit: 'м²'),
              MaterialItem(name: 'Пароизоляция', qty: 23.0, unit: 'м²'),
            ],
            works: [
              {'name': 'Монтаж кровли (м²)', 'price': 1200.0, 'qty': 25.0},
              {'name': 'Утепление кровли (м²)', 'price': 400.0, 'qty': 20.0},
            ],
          ),
          TemplateStage(
            name: 'Полы',
            materials: [
              MaterialItem(name: 'Бетон М300', qty: 1.5, unit: 'м³'),
              MaterialItem(name: 'Арм. сетка', qty: 20.0, unit: 'м²'),
            ],
            works: [
              {'name': 'Стяжка пола (м²)', 'price': 600.0, 'qty': 18.0},
            ],
          ),
        ],
      ),

      // ================= САДОВЫЙ ДОМ 6×9 (54 м²) =================
      ProjectTemplate(
        id: 'builtin_garden',
        name: 'Садовый дом 6×9',
        stages: [
          TemplateStage(
            name: 'Фундамент',
            materials: [
              MaterialItem(name: 'Бетон М300', qty: 12.0, unit: 'м³'),
              MaterialItem(name: 'Арматура', qty: 700.0, unit: 'м.п.'),
              MaterialItem(name: 'Песок', qty: 6.0, unit: 'м³'),
              MaterialItem(name: 'Щебень', qty: 10.0, unit: 'м³'),
              MaterialItem(name: 'Геотекстиль', qty: 60.0, unit: 'м²'),
              MaterialItem(name: 'Доска опалубки 40х150 (6м)', qty: 24.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 3.5х90 (опалубка)', qty: 450.0, unit: 'шт'),
              MaterialItem(name: 'Саморезы 4.2х75 (опалубка)', qty: 280.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Земляные работы (м³)', 'price': 800.0, 'qty': 30.0},
              {'name': 'Заливка фундамента (м³)', 'price': 3000.0, 'qty': 12.0},
              {'name': 'Вязка арматуры (м.п.)', 'price': 30.0, 'qty': 700.0},
            ],
          ),
          TemplateStage(
            name: 'Стены',
            materials: [
              MaterialItem(name: 'Кирпич', qty: 9500.0, unit: 'шт'),
              MaterialItem(name: 'Раствор', qty: 6.0, unit: 'м³'),
            ],
            works: [
              {'name': 'Кладка стен (м³)', 'price': 2500.0, 'qty': 24.0},
            ],
          ),
          TemplateStage(
            name: 'Стропильная система',
            materials: [
              MaterialItem(name: 'Доска стропильная 50х200 (6м)', qty: 15.0, unit: 'шт'),
              MaterialItem(name: 'Мауэрлат 150х150', qty: 30.0, unit: 'м.п.'),
              MaterialItem(name: 'Брусок 50х50 (вентзазор, 3м)', qty: 20.0, unit: 'шт'),
              MaterialItem(name: 'Шпилька М20х500', qty: 30.0, unit: 'шт'),
              MaterialItem(name: 'Гайка М20', qty: 30.0, unit: 'шт'),
              MaterialItem(name: 'Шайба увел. М20', qty: 30.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 4х100', qty: 180.0, unit: 'шт'),
              MaterialItem(name: 'Гвозди 5х150', qty: 60.0, unit: 'шт'),
              MaterialItem(name: 'Анкер клиновой 10х100', qty: 38.0, unit: 'шт'),
              MaterialItem(name: 'Огнебиозащита (концентрат)', qty: 2.5, unit: 'л'),
              MaterialItem(name: 'Кисть макловица', qty: 2.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Монтаж стропильной системы (м²)', 'price': 1000.0, 'qty': 54.0},
            ],
          ),
          TemplateStage(
            name: 'Кровля',
            materials: [
              MaterialItem(name: 'Металлочерепица Монтеррей, лист 3.81 м (80.0 м²)', qty: 18.0, unit: 'шт'),
              MaterialItem(name: 'Обрешетка 25х100', qty: 250.0, unit: 'м.п.'),
              MaterialItem(name: 'Утеплитель 200мм', qty: 65.0, unit: 'м²'),
              MaterialItem(name: 'Мембрана', qty: 75.0, unit: 'м²'),
              MaterialItem(name: 'Пароизоляция', qty: 75.0, unit: 'м²'),
              MaterialItem(name: 'Конек 2м', qty: 8.0, unit: 'шт'),
              MaterialItem(name: 'Торцевая планка 2м', qty: 10.0, unit: 'шт'),
              MaterialItem(name: 'Карнизная планка 2м', qty: 12.0, unit: 'шт'),
              MaterialItem(name: 'Снегозадержатель 3м', qty: 5.0, unit: 'шт'),
            ],
            works: [
              {'name': 'Монтаж кровли (м²)', 'price': 1200.0, 'qty': 80.0},
              {'name': 'Утепление кровли (м²)', 'price': 400.0, 'qty': 65.0},
            ],
          ),
          TemplateStage(
            name: 'Полы',
            materials: [
              MaterialItem(name: 'Бетон М300', qty: 5.0, unit: 'м³'),
              MaterialItem(name: 'Арм. сетка', qty: 60.0, unit: 'м²'),
            ],
            works: [
              {'name': 'Стяжка пола (м²)', 'price': 600.0, 'qty': 54.0},
            ],
          ),
          TemplateStage(
            name: 'Отделка',
            materials: [
              MaterialItem(name: 'ГКЛ', qty: 40.0, unit: 'шт'),
              MaterialItem(name: 'Шпаклёвка старт', qty: 200.0, unit: 'кг'),
              MaterialItem(name: 'Шпаклёвка финиш', qty: 150.0, unit: 'кг'),
              MaterialItem(name: 'Грунтовка', qty: 40.0, unit: 'л'),
              MaterialItem(name: 'Плитка (стены)', qty: 20.0, unit: 'м²'),
            ],
            works: [
              {'name': 'Монтаж ГКЛ (м²)', 'price': 500.0, 'qty': 54.0},
              {'name': 'Укладка плитки (м²)', 'price': 800.0, 'qty': 20.0},
            ],
          ),
        ],
      ),
    ];
  }

  static Future<List<ProjectTemplate>> getTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_templatesKey);
    final builtIn = _builtInTemplates();
    if (jsonStr == null) {
      await prefs.setString(_templatesKey, jsonEncode(builtIn.map((e) => e.toJson()).toList()));
      return builtIn;
    }
    final List list = jsonDecode(jsonStr);
    final stored = list.map((e) => ProjectTemplate.fromJson(Map<String, dynamic>.from(e))).toList();
    final storedIds = stored.map((t) => t.id).toSet();
    final userTemplates = stored.where((t) => !t.id.startsWith('builtin_')).toList();
    final merged = <ProjectTemplate>[...builtIn, ...userTemplates];
    final mergedIds = merged.map((t) => t.id).toSet();
    if (stored.length != merged.length || !storedIds.containsAll(mergedIds)) {
      await _saveTemplatesRaw(merged);
    }
    return merged;
  }

  static Future<void> _saveTemplatesRaw(List<ProjectTemplate> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_templatesKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  static Future<void> saveTemplate(ProjectTemplate template) async {
    final list = await getTemplates();
    list.add(template);
    await _saveTemplatesRaw(list);
  }

  static Future<void> updateTemplate(ProjectTemplate template) async {
    final list = await getTemplates();
    final idx = list.indexWhere((e) => e.id == template.id);
    if (idx >= 0) {
      list[idx] = template;
      await _saveTemplatesRaw(list);
    }
  }

  static Future<void> deleteTemplate(String id) async {
    final list = await getTemplates();
    list.removeWhere((e) => e.id == id);
    await _saveTemplatesRaw(list);
  }

  static Future<ProjectTemplate> saveProjectAsTemplate(String templateName, Project project) async {
    final rooms = await getRooms(project.id);
    final projectWorks = await getProjectWorks(project.id);
    final stages = <TemplateStage>[];
    for (var room in rooms) {
      final hist = await getHistory(room.id);
      final materials = <MaterialItem>[];
      for (var h in hist) {
        materials.addAll(h.materials);
      }
      if (materials.isNotEmpty) {
        stages.add(TemplateStage(name: room.name, materials: materials, works: []));
      }
    }
    if (projectWorks.isNotEmpty) {
      stages.add(TemplateStage(name: 'Работы', materials: [], works: projectWorks));
    }
    final tpl = ProjectTemplate(id: const Uuid().v4(), name: templateName, stages: stages);
    await saveTemplate(tpl);
    return tpl;
  }

  static Future<Project> createProjectFromTemplate(
    ProjectTemplate template, {
    required String name, required String clientName,
    required String address, required String phone,
  }) async {
    final projectId = const Uuid().v4();
    final project = Project(id: projectId, name: name, clientName: clientName, address: address, phone: phone);
    await addProject(project);

    final allWorks = <Map<String, dynamic>>[];
    for (var stage in template.stages) {
      final room = Room(id: const Uuid().v4(), projectId: projectId, name: stage.name);
      await addRoom(room);
      if (stage.materials.isNotEmpty) {
        await saveHistory(HistoryItem(
          id: const Uuid().v4(), roomId: room.id,
          calculatorName: 'Из шаблона',
          resultText: 'Материалы из шаблона «${template.name}»',
          date: DateTime.now().toString().substring(0, 16),
          inputs: {}, materials: stage.materials,
        ));
      }
      allWorks.addAll(stage.works);
    }
    if (allWorks.isNotEmpty) {
      await saveProjectWorks(projectId, allWorks);
    }
    return project;
  }

  // --- МИГРАЦИЯ ---
  static Future<void> checkAndMigrate() async {
    final prefs = await SharedPreferences.getInstance();
    final dbVersion = prefs.getInt('db_version') ?? 1;

    if (dbVersion < 2) {
      final currentPrices = await getMaterialPrices();
      final Map<String, double> newMaterials = {
        'Вязальная проволока': 120.0, 'Геотекстиль': 50.0,
        'Доска опалубки 40х150 (6м)': 600.0, 'Гвозди 3.5х90 (опалубка)': 2.0,
        'Саморезы 4.2х75 (опалубка)': 3.0, 'Крепёж ГКЛ': 2.0,
        'Крепеж каркаса': 1.0, 'Утеплитель': 300.0, 'Мембрана': 50.0,
        'Пароизоляция': 60.0, 'Профнастил М20': 600.0,
        'Металлочерепица Монтеррей': 700.0,
      };
      for (var entry in newMaterials.entries) {
        if (!currentPrices.containsKey(entry.key)) currentPrices[entry.key] = entry.value;
      }
      await saveMaterialPrices(currentPrices);
    }

    if (dbVersion < 3) {
      final keys = prefs.getKeys().where((k) => k.startsWith('saved_estimates_')).toList();
      for (var key in keys) { await prefs.remove(key); }
    }

    if (dbVersion < 4) {
      final keys = prefs.getKeys().where((k) => k.startsWith('project_templates')).toList();
      for (var key in keys) { await prefs.remove(key); }
    }

    if (dbVersion < 6) {
      final currentPrices = await getMaterialPrices();
      final Map<String, double> newMaterials = {
        'Доска стропильная 50х200 (6м)': 900.0,
        'Мауэрлат 150х150': 1000.0,
        'Брусок 50х50 (вентзазор, 3м)': 250.0,
        'Шпилька М20х500': 150.0,
        'Гайка М20': 30.0,
        'Шайба увел. М20': 20.0,
        'Гвозди 4х100': 3.0,
        'Гвозди 5х150': 5.0,
        'Анкер клиновой 10х100': 60.0,
        'Огнебиозащита (концентрат)': 500.0,
        'Кисть макловица': 300.0,
        'Обрешетка 25х100': 150.0,
        'Металлочерепица Монтеррей, лист 4.93 м (65.0 м²)': 4000.0,
        'Металлочерепица Монтеррей, лист 2.15 м (25.0 м²)': 1800.0,
        'Металлочерепица Монтеррей, лист 3.81 м (80.0 м²)': 3200.0,
        'Утеплитель 200мм': 300.0,
        'Конек 2м': 600.0,
        'Торцевая планка 2м': 500.0,
        'Карнизная планка 2м': 500.0,
        'Снегозадержатель 3м': 1500.0,
      };
      for (var entry in newMaterials.entries) {
        if (!currentPrices.containsKey(entry.key)) currentPrices[entry.key] = entry.value;
      }
      await saveMaterialPrices(currentPrices);
    }

    await prefs.setInt('db_version', 6);
  }

  // --- БЭКАП ---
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
        if (entry.value is bool) {
          await prefs.setBool(entry.key, entry.value);
        } else if (entry.value is int) {
          await prefs.setInt(entry.key, entry.value);
        } else if (entry.value is double) {
          await prefs.setDouble(entry.key, entry.value);
        } else if (entry.value is String) {
          await prefs.setString(entry.key, entry.value);
        }
      }
      return true;
    } catch (e) {
      return false;
    }
  }
}
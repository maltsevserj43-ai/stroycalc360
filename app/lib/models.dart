import 'dart:convert';

class Project {
  final String id;
  final String name;
  final String clientName;
  final String address;
  final String phone;
  
  Project({required this.id, required this.name, required this.clientName, required this.address, required this.phone});

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'clientName': clientName, 'address': address, 'phone': phone
  };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
    id: json['id'], name: json['name'], clientName: json['clientName'], address: json['address'], phone: json['phone']
  );
}

class Room {
  final String id;
  final String projectId;
  final String name;
  
  Room({required this.id, required this.projectId, required this.name});

  Map<String, dynamic> toJson() => {
    'id': id, 'projectId': projectId, 'name': name
  };

  factory Room.fromJson(Map<String, dynamic> json) => Room(
    id: json['id'], projectId: json['projectId'], name: json['name']
  );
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
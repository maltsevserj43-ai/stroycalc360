import 'dart:convert';

class Project {
  final String id;
  final String name;
  final String clientName;
  final String address;
  final String phone;
  final String status;
  final String? coverPhotoPath;

  final String clientInn;
  final String clientPassportSeries;
  final String clientPassportNumber;
  final String clientPassportIssuedBy;
  final String clientPassportIssueDate;
  final String clientRegistrationAddress;
  final String clientEmail;

  final String contractNumber;
  final String contractDate;

  Project({
    required this.id,
    required this.name,
    required this.clientName,
    required this.address,
    required this.phone,
    this.status = 'new',
    this.coverPhotoPath,
    this.clientInn = '',
    this.clientPassportSeries = '',
    this.clientPassportNumber = '',
    this.clientPassportIssuedBy = '',
    this.clientPassportIssueDate = '',
    this.clientRegistrationAddress = '',
    this.clientEmail = '',
    this.contractNumber = '',
    this.contractDate = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'clientName': clientName, 'address': address,
        'phone': phone, 'status': status, 'coverPhotoPath': coverPhotoPath,
        'clientInn': clientInn, 'clientPassportSeries': clientPassportSeries,
        'clientPassportNumber': clientPassportNumber,
        'clientPassportIssuedBy': clientPassportIssuedBy,
        'clientPassportIssueDate': clientPassportIssueDate,
        'clientRegistrationAddress': clientRegistrationAddress,
        'clientEmail': clientEmail,
        'contractNumber': contractNumber, 'contractDate': contractDate,
      };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        clientName: json['clientName'] ?? '',
        address: json['address'] ?? '',
        phone: json['phone'] ?? '',
        status: (json['status'] as String?) ?? 'new',
        coverPhotoPath: json['coverPhotoPath'] as String?,
        clientInn: json['clientInn'] ?? '',
        clientPassportSeries: json['clientPassportSeries'] ?? '',
        clientPassportNumber: json['clientPassportNumber'] ?? '',
        clientPassportIssuedBy: json['clientPassportIssuedBy'] ?? '',
        clientPassportIssueDate: json['clientPassportIssueDate'] ?? '',
        clientRegistrationAddress: json['clientRegistrationAddress'] ?? '',
        clientEmail: json['clientEmail'] ?? '',
        contractNumber: json['contractNumber'] ?? '',
        contractDate: json['contractDate'] ?? '',
      );

  Project copyWith({
    String? name, String? clientName, String? address, String? phone,
    String? status, String? coverPhotoPath, bool clearCoverPhoto = false,
    String? clientInn, String? clientPassportSeries, String? clientPassportNumber,
    String? clientPassportIssuedBy, String? clientPassportIssueDate,
    String? clientRegistrationAddress, String? clientEmail,
    String? contractNumber, String? contractDate,
  }) =>
      Project(
        id: id,
        name: name ?? this.name,
        clientName: clientName ?? this.clientName,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        status: status ?? this.status,
        coverPhotoPath: clearCoverPhoto ? null : (coverPhotoPath ?? this.coverPhotoPath),
        clientInn: clientInn ?? this.clientInn,
        clientPassportSeries: clientPassportSeries ?? this.clientPassportSeries,
        clientPassportNumber: clientPassportNumber ?? this.clientPassportNumber,
        clientPassportIssuedBy: clientPassportIssuedBy ?? this.clientPassportIssuedBy,
        clientPassportIssueDate: clientPassportIssueDate ?? this.clientPassportIssueDate,
        clientRegistrationAddress: clientRegistrationAddress ?? this.clientRegistrationAddress,
        clientEmail: clientEmail ?? this.clientEmail,
        contractNumber: contractNumber ?? this.contractNumber,
        contractDate: contractDate ?? this.contractDate,
      );
}

class Room {
  final String id;
  final String projectId;
  final String name;
  final String? photoBeforePath;
  final String? photoAfterPath;

  Room({
    required this.id, required this.projectId, required this.name,
    this.photoBeforePath, this.photoAfterPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'projectId': projectId, 'name': name,
        'photoBeforePath': photoBeforePath, 'photoAfterPath': photoAfterPath,
      };

  factory Room.fromJson(Map<String, dynamic> json) => Room(
        id: json['id'] ?? '',
        projectId: json['projectId'] ?? '',
        name: json['name'] ?? '',
        photoBeforePath: json['photoBeforePath'] as String?,
        photoAfterPath: json['photoAfterPath'] as String?,
      );

  Room copyWith({
    String? name, String? photoBeforePath, String? photoAfterPath,
    bool clearBefore = false, bool clearAfter = false,
  }) =>
      Room(
        id: id, projectId: projectId, name: name ?? this.name,
        photoBeforePath: clearBefore ? null : (photoBeforePath ?? this.photoBeforePath),
        photoAfterPath: clearAfter ? null : (photoAfterPath ?? this.photoAfterPath),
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
    required this.id, required this.roomId, required this.calculatorName,
    required this.resultText, required this.date, required this.inputs,
    required this.materials,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'roomId': roomId, 'calculatorName': calculatorName,
        'resultText': resultText, 'date': date, 'inputs': inputs,
        'materials': materials.map((e) => {'name': e.name, 'qty': e.qty, 'unit': e.unit}).toList(),
      };

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
        id: json['id'] ?? '',
        roomId: json['roomId'] ?? '',
        calculatorName: json['calculatorName'] ?? '',
        resultText: json['resultText'] ?? '',
        date: json['date'] ?? '',
        inputs: Map<String, dynamic>.from(json['inputs'] ?? {}),
        materials: (json['materials'] as List? ?? [])
            .map((e) => MaterialItem(
                  name: e['name'] ?? '',
                  qty: (e['qty'] as num?)?.toDouble() ?? 0.0,
                  unit: e['unit'] ?? '',
                ))
            .toList(),
      );
}

class SavedEstimate {
  final String id;
  final String projectId;
  final String date;
  final double totalAmount;
  final double deliveryCost;
  final double materialsTotal;
  final double worksTotal;
  final List<HistoryItem> history;
  final List<Map<String, dynamic>> projectWorks;
  final int version;
  final bool isArchived;

  SavedEstimate({
    required this.id, required this.projectId, required this.date,
    required this.totalAmount, required this.deliveryCost,
    required this.materialsTotal, required this.worksTotal,
    required this.history, required this.projectWorks,
    this.version = 1, this.isArchived = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'projectId': projectId, 'date': date,
        'totalAmount': totalAmount, 'deliveryCost': deliveryCost,
        'materialsTotal': materialsTotal, 'worksTotal': worksTotal,
        'history': history.map((e) => e.toJson()).toList(),
        'projectWorks': projectWorks,
        'version': version, 'isArchived': isArchived,
      };

  factory SavedEstimate.fromJson(Map<String, dynamic> json) => SavedEstimate(
        id: json['id'] ?? '',
        projectId: json['projectId'] ?? '',
        date: json['date'] ?? '',
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
        deliveryCost: (json['deliveryCost'] as num?)?.toDouble() ?? 0.0,
        materialsTotal: (json['materialsTotal'] as num?)?.toDouble() ?? 0.0,
        worksTotal: (json['worksTotal'] as num?)?.toDouble() ?? 0.0,
        history: (json['history'] as List? ?? [])
            .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        projectWorks: (json['projectWorks'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
        version: (json['version'] as num?)?.toInt() ?? 1,
        isArchived: (json['isArchived'] as bool?) ?? false,
      );

  SavedEstimate copyWith({
    String? date, double? totalAmount, double? deliveryCost,
    double? materialsTotal, double? worksTotal,
    List<HistoryItem>? history, List<Map<String, dynamic>>? projectWorks,
    int? version, bool? isArchived,
  }) =>
      SavedEstimate(
        id: id, projectId: projectId,
        date: date ?? this.date,
        totalAmount: totalAmount ?? this.totalAmount,
        deliveryCost: deliveryCost ?? this.deliveryCost,
        materialsTotal: materialsTotal ?? this.materialsTotal,
        worksTotal: worksTotal ?? this.worksTotal,
        history: history ?? this.history,
        projectWorks: projectWorks ?? this.projectWorks,
        version: version ?? this.version,
        isArchived: isArchived ?? this.isArchived,
      );
}

// --- ШАБЛОНЫ ---

class TemplateStage {
  final String name;
  final List<MaterialItem> materials;
  final List<Map<String, dynamic>> works;

  TemplateStage({required this.name, required this.materials, required this.works});

  Map<String, dynamic> toJson() => {
        'name': name,
        'materials': materials.map((e) => {'name': e.name, 'qty': e.qty, 'unit': e.unit}).toList(),
        'works': works,
      };

  factory TemplateStage.fromJson(Map<String, dynamic> json) => TemplateStage(
        name: json['name'] ?? '',
        materials: (json['materials'] as List? ?? [])
            .map((e) => MaterialItem(
                  name: e['name'] ?? '',
                  qty: (e['qty'] as num?)?.toDouble() ?? 0.0,
                  unit: e['unit'] ?? '',
                ))
            .toList(),
        works: (json['works'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
}

class ProjectTemplate {
  final String id;
  final String name;
  final List<TemplateStage> stages;

  ProjectTemplate({required this.id, required this.name, required this.stages});

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name,
        'stages': stages.map((e) => e.toJson()).toList(),
      };

  factory ProjectTemplate.fromJson(Map<String, dynamic> json) => ProjectTemplate(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        stages: (json['stages'] as List? ?? [])
            .map((e) => TemplateStage.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

// --- АКТ КС-2 ---

class WorkAct {
  final String id;
  final String projectId;
  final String number;
  final String date;
  final List<Map<String, dynamic>> works;
  final double totalAmount;
  final bool isSigned;
  final String? attachmentPath;
  final bool isExternal;
  final bool isArchived;

  WorkAct({
    required this.id, required this.projectId, required this.number,
    required this.date, required this.works, required this.totalAmount,
    this.isSigned = false, this.attachmentPath,
    this.isExternal = false, this.isArchived = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'projectId': projectId, 'number': number, 'date': date,
        'works': works, 'totalAmount': totalAmount, 'isSigned': isSigned,
        'attachmentPath': attachmentPath, 'isExternal': isExternal,
        'isArchived': isArchived,
      };

  factory WorkAct.fromJson(Map<String, dynamic> json) => WorkAct(
        id: json['id'] ?? '',
        projectId: json['projectId'] ?? '',
        number: json['number'] ?? '',
        date: json['date'] ?? '',
        works: (json['works'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
        isSigned: (json['isSigned'] as bool?) ?? false,
        attachmentPath: json['attachmentPath'] as String?,
        isExternal: (json['isExternal'] as bool?) ?? false,
        isArchived: (json['isArchived'] as bool?) ?? false,
      );

  WorkAct copyWith({
    String? number, String? date, List<Map<String, dynamic>>? works,
    double? totalAmount, bool? isSigned, String? attachmentPath,
    bool clearAttachment = false, bool? isExternal, bool? isArchived,
  }) =>
      WorkAct(
        id: id, projectId: projectId,
        number: number ?? this.number,
        date: date ?? this.date,
        works: works ?? this.works,
        totalAmount: totalAmount ?? this.totalAmount,
        isSigned: isSigned ?? this.isSigned,
        attachmentPath: clearAttachment ? null : (attachmentPath ?? this.attachmentPath),
        isExternal: isExternal ?? this.isExternal,
        isArchived: isArchived ?? this.isArchived,
      );
}

// --- ПОСТАВКИ ---

class SupplyItem {
  final String id;
  final String projectId;
  final String materialName;
  final String unit;
  final double need;
  final double ordered;
  final double delivered;
  final String? deliveryDate;

  SupplyItem({
    required this.id, required this.projectId, required this.materialName,
    required this.unit, required this.need,
    this.ordered = 0, this.delivered = 0, this.deliveryDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'projectId': projectId, 'materialName': materialName,
        'unit': unit, 'need': need, 'ordered': ordered,
        'delivered': delivered, 'deliveryDate': deliveryDate,
      };

  factory SupplyItem.fromJson(Map<String, dynamic> json) => SupplyItem(
        id: json['id'] ?? '',
        projectId: json['projectId'] ?? '',
        materialName: json['materialName'] ?? '',
        unit: json['unit'] ?? '',
        need: (json['need'] as num?)?.toDouble() ?? 0.0,
        ordered: (json['ordered'] as num?)?.toDouble() ?? 0.0,
        delivered: (json['delivered'] as num?)?.toDouble() ?? 0.0,
        deliveryDate: json['deliveryDate'] as String?,
      );

  SupplyItem copyWith({
    double? need, double? ordered, double? delivered,
    String? deliveryDate, bool clearDate = false,
  }) =>
      SupplyItem(
        id: id, projectId: projectId, materialName: materialName, unit: unit,
        need: need ?? this.need,
        ordered: ordered ?? this.ordered,
        delivered: delivered ?? this.delivered,
        deliveryDate: clearDate ? null : (deliveryDate ?? this.deliveryDate),
      );

  double get remaining => need - delivered;
  bool get isDelivered => delivered >= need && need > 0;
  bool get isInTransit => !isDelivered && delivered < need && (ordered + delivered) >= need;
}

// --- ПОСТУПЛЕНИЯ ---

class ClientPayment {
  final String id;
  final String projectId;
  final double amount;
  final String? date;

  ClientPayment({
    required this.id, required this.projectId, required this.amount, this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'projectId': projectId, 'amount': amount, 'date': date,
      };

  factory ClientPayment.fromJson(Map<String, dynamic> json) => ClientPayment(
        id: json['id'] ?? '',
        projectId: json['projectId'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        date: json['date'] as String?,
      );
}

// --- УСЛОВИЯ ДОГОВОРА ---

class ContractTerms {
  final String projectId;
  final String objectName;
  final String objectAddress;
  final int workDays;
  final int warrantyMonths;
  final double penaltyPercent;
  final double penaltyMaxPercent;
  final int actSignDays;
  final int defectFixDays;
  final String paymentTerms;

  ContractTerms({
    required this.projectId,
    this.objectName = '',
    this.objectAddress = '',
    this.workDays = 30,
    this.warrantyMonths = 12,
    this.penaltyPercent = 0.1,
    this.penaltyMaxPercent = 10,
    this.actSignDays = 5,
    this.defectFixDays = 10,
    this.paymentTerms = 'Порядок расчётов согласовывается сторонами (предоплата / поэтапно / по факту выполнения работ).',
  });

  Map<String, dynamic> toJson() => {
        'projectId': projectId, 'objectName': objectName,
        'objectAddress': objectAddress, 'workDays': workDays,
        'warrantyMonths': warrantyMonths, 'penaltyPercent': penaltyPercent,
        'penaltyMaxPercent': penaltyMaxPercent, 'actSignDays': actSignDays,
        'defectFixDays': defectFixDays, 'paymentTerms': paymentTerms,
      };

  factory ContractTerms.fromJson(Map<String, dynamic> json) => ContractTerms(
        projectId: json['projectId'] ?? '',
        objectName: json['objectName'] ?? '',
        objectAddress: json['objectAddress'] ?? '',
        workDays: (json['workDays'] as num?)?.toInt() ?? 30,
        warrantyMonths: (json['warrantyMonths'] as num?)?.toInt() ?? 12,
        penaltyPercent: (json['penaltyPercent'] as num?)?.toDouble() ?? 0.1,
        penaltyMaxPercent: (json['penaltyMaxPercent'] as num?)?.toDouble() ?? 10,
        actSignDays: (json['actSignDays'] as num?)?.toInt() ?? 5,
        defectFixDays: (json['defectFixDays'] as num?)?.toInt() ?? 10,
        paymentTerms: json['paymentTerms'] ??
            'Порядок расчётов согласовывается сторонами (предоплата / поэтапно / по факту выполнения работ).',
      );
}
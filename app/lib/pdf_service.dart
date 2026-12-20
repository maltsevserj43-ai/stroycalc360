import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';

class PdfService {
  static Future<pw.MemoryImage> _loadFooterLogo() async {
    final ByteData logoData = await rootBundle.load('assets/logo.png');
    final Uint8List logoBytes = logoData.buffer.asUint8List();
    return pw.MemoryImage(logoBytes);
  }

  static Future<pw.Widget?> _buildHeaderLogo() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('custom_logo_path');
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        return pw.Image(pw.MemoryImage(bytes), width: 56, height: 56, fit: pw.BoxFit.contain);
      }
    }
    final preset = prefs.getString('logo_preset');
    if (preset != null && preset.isNotEmpty) {
      final svg = _presetSvg(preset);
      if (svg != null) return pw.SvgImage(svg: svg, width: 48, height: 48);
    }
    return null;
  }

  static String? _presetSvg(String id) {
    switch (id) {
      case 'home': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3L2 12h3v9h6v-6h2v6h6v-9h3z"/></svg>';
      case 'roof': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 4L2 14h20z"/></svg>';
      case 'foundation': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 18h18v3H3zM5 12h14v4H5z"/></svg>';
      case 'construction': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 20l6-6 2 2-6 6zM14 6l4-2 2 2-2 4z"/></svg>';
      case 'handyman': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 21l7-7 2 2-7 7zM14 4l6 6-2 2-6-6z"/></svg>';
      case 'grid': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z"/></svg>';
      case 'paint': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 5h14v4H4zM6 9h10v3H6zM11 12h2v8h-2z"/></svg>';
      case 'layers': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3l9 5-9 5-9-5zM3 13l9 5 9-5-2-1-7 4-7-4z"/></svg>';
      case 'carpenter': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 20l4-4 8-8 4 4-8 8z"/></svg>';
      case 'park': return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3l5 7h-3v4h-4v-4H7zM11 14h2v7h-2z"/></svg>';
      default: return null;
    }
  }

  static pw.Widget _footer(pw.Context context, pw.MemoryImage footerLogo) {
    return pw.Container(
      height: 30,
      alignment: pw.Alignment.bottomCenter,
      margin: const pw.EdgeInsets.only(top: 20),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Row(children: [
            pw.Image(footerLogo, width: 12, height: 12),
            pw.SizedBox(width: 5),
            pw.Text('Создано в приложении СтройКальк360',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          ]),
          pw.Text('Стр. ${context.pageNumber} из ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ],
      ),
    );
  }

  static pw.Widget _footerInline(pw.MemoryImage footerLogo, int page, int total) {
    return pw.Container(
      alignment: pw.Alignment.bottomCenter,
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Row(children: [
            pw.Image(footerLogo, width: 12, height: 12),
            pw.SizedBox(width: 5),
            pw.Text('Создано в приложении СтройКальк360',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          ]),
          pw.Text('Стр. $page из $total',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ],
      ),
    );
  }

  static Map<String, Map<String, Map<String, dynamic>>> _groupMaterials(
      List<HistoryItem> history, List<Room> rooms) {
    final stagesData = <String, Map<String, Map<String, dynamic>>>{};
    final roomMap = {for (var r in rooms) r.id: r.name};
    for (var item in history) {
      final roomName = roomMap[item.roomId] ?? 'Без этапа';
      stagesData.putIfAbsent(roomName, () => {});
      for (var mat in item.materials) {
        if (!stagesData[roomName]!.containsKey(mat.name)) {
          stagesData[roomName]![mat.name] = {'qty': 0.0, 'unit': mat.unit};
        }
        stagesData[roomName]![mat.name]!['qty'] =
            (stagesData[roomName]![mat.name]!['qty'] as double) + mat.qty;
      }
    }
    return stagesData;
  }

  static pw.Widget _stageHeader(String text, PdfColor bg, PdfColor fg) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      color: bg,
      child: pw.Text(text, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: fg)),
    );
  }

  /// 3 колонки → 70/15/15, 4 колонки → 55/15/15/15
  static pw.Widget _table(List<String> headers, List<List<String>> data) {
    final isThree = headers.length == 3;
    final widths = isThree
        ? {0: const pw.FlexColumnWidth(7), 1: const pw.FlexColumnWidth(1.5), 2: const pw.FlexColumnWidth(1.5)}
        : {0: const pw.FlexColumnWidth(5.5), 1: const pw.FlexColumnWidth(1.5), 2: const pw.FlexColumnWidth(1.5), 3: const pw.FlexColumnWidth(1.5)};
    final alignments = isThree
        ? {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight, 2: pw.Alignment.centerRight}
        : {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight, 2: pw.Alignment.centerRight, 3: pw.Alignment.centerRight};
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      columnWidths: widths,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
      cellStyle: const pw.TextStyle(fontSize: 10),
      cellAlignments: alignments,
      border: pw.TableBorder.all(),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
    );
  }

  static pw.Widget _worksTable(List<Map<String, dynamic>> works, void Function(double) onTotal) {
    final rows = <List<String>>[];
    for (var w in works) {
      final price = (w['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (w['qty'] as num?)?.toDouble() ?? 1.0;
      final total = price * qty;
      onTotal(total);
      rows.add([w['name'].toString(), qty.toStringAsFixed(2), '${formatNum(price)} ₽', '${formatNum(total)} ₽']);
    }
    return _table(['Наименование работ', 'Кол-во', 'Цена', 'Сумма'], rows);
  }

  static pw.Widget _totalsBox(double materials, double works, double delivery) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all(), borderRadius: pw.BorderRadius.circular(5)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Text('Итого материалы: ${formatNum(materials)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        if (works > 0) pw.Text('Итого работы: ${formatNum(works)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        if (delivery > 0) pw.Text('Доставка: ${formatNum(delivery)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Divider(),
        pw.Text('ВСЕГО К ОПЛАТЕ: ${formatNum(materials + works + delivery)} ₽',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.blue900)),
      ]),
    );
  }

  static pw.Widget _threeColumns(Project project, Map<String, String> company) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Исполнитель:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(company['name']!.isNotEmpty ? company['name']! : 'Не указан', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          if (company['phone']!.isNotEmpty) pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 10)),
          if (company['email']!.isNotEmpty) pw.Text('Email: ${company['email']}', style: const pw.TextStyle(fontSize: 10)),
        ])),
        pw.SizedBox(width: 10),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Text('Объект:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(project.name, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
          pw.Text(project.address, style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.center),
        ])),
        pw.SizedBox(width: 10),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('Заказчик:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(project.clientName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right),
          pw.Text('Тел: ${project.phone}', style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right),
        ])),
      ],
    );
  }

  // ================= КП =================
  static Future<Uint8List> generatePurchaseRequestBytes(
      Project project, List<HistoryItem> history, List<Room> rooms, double deliveryCost) async {
    final pdf = pw.Document();
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();
    final headerLogo = await _buildHeaderLogo();
    final company = await Storage.getCompanyProfile();
    final prices = await Storage.getMaterialPrices();
    final markup = await Storage.getMarkup();
    final projectWorks = await Storage.getProjectWorks(project.id);
    final stagesData = _groupMaterials(history, rooms);
    double grandTotalMaterials = 0.0;
    double grandTotalWorks = 0.0;

    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(pageFormat: PdfPageFormat.a4, theme: pw.ThemeData.withFont(base: font, bold: fontBold)),
      footer: (ctx) => _footer(ctx, footerLogo),
      build: (ctx) => [
        pw.Center(child: pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (headerLogo != null) ...[headerLogo, pw.SizedBox(width: 12)],
            pw.Text('Коммерческое предложение', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ],
        )),
        pw.SizedBox(height: 20),
        _threeColumns(project, company),
        pw.Divider(thickness: 1, height: 30),
        ...stagesData.entries.expand((stage) {
          double stageTotal = 0;
          final rows = <List<String>>[];
          stage.value.forEach((name, data) {
            final qty = data['qty'] as double;
            final basePrice = prices[name] ?? 0.0;
            final finalPrice = basePrice * (1 + markup / 100);
            final total = qty * finalPrice;
            stageTotal += total;
            grandTotalMaterials += total;
            rows.add([name, '${qty.toStringAsFixed(2)} ${data['unit']}', '${formatNum(finalPrice)} ₽', '${formatNum(total)} ₽']);
          });
          return [
            pw.SizedBox(height: 15),
            _stageHeader('Этап: ${stage.key}', PdfColors.blue100, PdfColors.blue900),
            _table(['Материал', 'Кол-во', 'Цена', 'Сумма'], rows),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text('Итого по этапу: ${formatNum(stageTotal)} ₽',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
            ),
          ];
        }),
        if (projectWorks.isNotEmpty) ...[
          pw.SizedBox(height: 25),
          _stageHeader('Стоимость работ', PdfColors.orange100, PdfColors.orange900),
          _worksTable(projectWorks, (t) => grandTotalWorks += t),
        ],
        pw.SizedBox(height: 25),
        _totalsBox(grandTotalMaterials, grandTotalWorks, deliveryCost),
        pw.SizedBox(height: 40),
        pw.Text('Подпись заказчика: _________________', style: const pw.TextStyle(fontSize: 12)),
      ],
    ));
    return pdf.save();
  }

  // ================= ЗАЯВКА =================
  static Future<Uint8List> generateMaterialRequestBytes(
      Project project, List<HistoryItem> history, List<Room> rooms) async {
    final pdf = pw.Document();
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();
    final company = await Storage.getCompanyProfile();
    final stagesData = _groupMaterials(history, rooms);

    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(pageFormat: PdfPageFormat.a4, theme: pw.ThemeData.withFont(base: font, bold: fontBold)),
      footer: (ctx) => _footer(ctx, footerLogo),
      build: (ctx) => [
        pw.Center(child: pw.Text('Заявка на закупку материалов', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 20),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('От кого:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
              pw.SizedBox(height: 4),
              pw.Text(company['name']!.isNotEmpty ? company['name']! : 'Не указан', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              if (company['phone']!.isNotEmpty) pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 10)),
            ])),
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Text('Для объекта:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
              pw.SizedBox(height: 4),
              pw.Text(project.name, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right),
              pw.Text(project.address, style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right),
            ])),
          ],
        ),
        pw.Divider(thickness: 1, height: 30),
        ...stagesData.entries.expand((stage) {
          final rows = <List<String>>[];
          stage.value.forEach((name, data) {
            rows.add([name, (data['qty'] as double).toStringAsFixed(2), data['unit']]);
          });
          return [
            pw.SizedBox(height: 15),
            _stageHeader('Этап: ${stage.key}', PdfColors.grey300, PdfColors.black),
            _table(['Материал', 'Количество', 'Ед. изм.'], rows),
          ];
        }),
        pw.SizedBox(height: 40),
        pw.Text('Подпись: _________________', style: const pw.TextStyle(fontSize: 12)),
      ],
    ));
    return pdf.save();
  }

  // ================= ДОГОВОР ПОДРЯДА (2 страницы, заполненные) =================
  static Future<Uint8List> generateContractBytes(
      Project project, String contractNumber, String contractDate, double contractSum,
      ContractTerms terms) async {
    final pdf = pw.Document();
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();
    final company = await Storage.getCompanyProfile();

    // ---------- СТРАНИЦА 1 ----------
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(child: pw.Text('ДОГОВОР ПОДРЯДА № $contractNumber',
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold))),
          pw.SizedBox(height: 3),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('г. ____________', style: const pw.TextStyle(fontSize: 9)),
            pw.Text(contractDate, style: const pw.TextStyle(fontSize: 9)),
          ]),
          pw.SizedBox(height: 6),
          pw.Text(
            '${company['name']!.isNotEmpty ? company['name']! : '____________'} (далее — Исполнитель), с одной стороны, и ${project.clientName.isNotEmpty ? project.clientName : '____________'} (далее — Заказчик), с другой стороны, заключили настоящий Договор о нижеследующем:',
            style: const pw.TextStyle(fontSize: 8.5),
          ),
          pw.SizedBox(height: 5),
          _clause('1. ПРЕДМЕТ ДОГОВОРА', [
            '1.1. Исполнитель обязуется выполнить работы на объекте «${terms.objectName.isNotEmpty ? terms.objectName : project.name}» (адрес: ${terms.objectAddress.isNotEmpty ? terms.objectAddress : project.address}), а Заказчик — принять и оплатить выполненные работы.',
            '1.2. Перечень, объёмы и стоимость работ определяются Приложением №1 (Смета), являющимся неотъемлемой частью настоящего Договора.',
          ]),
          _clause('2. СТОИМОСТЬ И ПОРЯДОК РАСЧЁТОВ', [
            '2.1. Общая стоимость работ по Договору составляет ${formatNum(contractSum)} ₽.',
            '2.2. ${terms.paymentTerms}',
            '2.3. Оплата производится на основании актов выполненных работ (КС-2).',
            '2.4. Цена работ может быть изменена только по согласованию сторон с оформлением дополнительного соглашения.',
          ]),
          _clause('3. СРОКИ ВЫПОЛНЕНИЯ РАБОТ', [
            '3.1. Срок выполнения работ — ${terms.workDays} календарных дней с даты подписания настоящего Договора.',
            '3.2. Сроки могут быть изменены сторонами в связи с производственной необходимостью с оформлением дополнительного соглашения.',
          ]),
          _clause('4. ПРАВА И ОБЯЗАННОСТИ СТОРОН', [
            '4.1. Исполнитель обязан выполнить работы качественно и в согласованные сроки, собственными силами или с привлечением третьих лиц.',
            '4.2. Заказчик обязан обеспечить доступ на объект, предоставить необходимые документы, принять и оплатить выполненные работы.',
            '4.3. Исполнитель вправе требовать оплаты за фактически выполненные работы.',
            '4.4. Заказчик вправе контролировать ход и качество работ.',
          ]),
          _clause('5. ПОРЯДОК СДАЧИ-ПРИЁМКИ РАБОТ', [
            '5.1. Сдача-приёмка выполненных работ осуществляется по актам о приёмке выполненных работ (форма КС-2).',
            '5.2. Заказчик рассматривает и подписывает акт в течение ${terms.actSignDays} рабочих дней с момента его получения.',
            '5.3. При наличии замечаний Исполнитель устраняет их в течение ${terms.defectFixDays} рабочих дней.',
            '5.4. Работы считаются принятыми после подписания акта Заказчиком.',
          ]),
          _clause('6. ГАРАНТИИ', [
            '6.1. Исполнитель гарантирует качество выполненных работ в течение ${terms.warrantyMonths} месяцев с даты подписания акта.',
            '6.2. Гарантия не распространяется на недостатки, возникшие вследствие ненадлежащей эксплуатации, изменений, внесённых Заказчиком или третьими лицами, а также естественного износа.',
            '6.3. При выявлении недостатков в течение гарантийного срока Исполнитель устраняет их за свой счёт в разумный срок.',
          ]),
          _clause('7. МАТЕРИАЛЫ И ОБОРУДОВАНИЕ', [
            '7.1. Материалы и оборудование, необходимые для выполнения работ, предоставляются Исполнителем, если иное не указано в Приложении №1.',
            '7.2. Материалы, предоставленные Заказчиком, должны быть переданы Исполнителю по акту. Ответственность за их сохранность несёт Исполнитель.',
            '7.3. Замена материалов на аналогичные допускается только по согласованию с Заказчиком.',
          ]),
          _clause('8. ДОПОЛНИТЕЛЬНЫЕ РАБОТЫ И ИЗМЕНЕНИЕ ОБЪЁМА', [
            '8.1. Дополнительные работы выполняются на основании письменного соглашения сторон.',
            '8.2. Стоимость дополнительных работ определяется дополнительной сметой или соглашением.',
            '8.3. Стороны вправе изменить объём работ с оформлением дополнительного соглашения.',
          ]),
          pw.Spacer(),
          _footerInline(footerLogo, 1, 2),
        ],
      ),
    ));

    // ---------- СТРАНИЦА 2 ----------
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _clause('9. ОТВЕТСТВЕННОСТЬ СТОРОН', [
            '9.1. Стороны несут ответственность в соответствии с законодательством РФ.',
            '9.2. За нарушение сроков оплаты Заказчик уплачивает неустойку в размере ${terms.penaltyPercent}% от суммы задолженности за каждый день просрочки, но не более ${terms.penaltyMaxPercent}% от стоимости работ.',
            '9.3. За нарушение сроков выполнения работ Исполнитель уплачивает неустойку в размере ${terms.penaltyPercent}% от стоимости работ за каждый день просрочки, но не более ${terms.penaltyMaxPercent}% от стоимости работ.',
          ]),
          _clause('10. ФОРС-МАЖОР', [
            '10.1. Стороны освобождаются от ответственности за неисполнение обязательств, если оно вызвано обстоятельствами непреодолимой силы (стихийные бедствия, военные действия, акты органов власти и иные обстоятельства, не зависящие от воли сторон).',
            '10.2. Сторона, подвергшаяся действию таких обстоятельств, уведомляет другую сторону в разумный срок с приложением подтверждающих документов.',
            '10.3. При длительности форс-мажора более 60 дней стороны вправе расторгнуть Договор по соглашению.',
          ]),
          _clause('11. КОНФИДЕНЦИАЛЬНОСТЬ', [
            '11.1. Стороны обязуются не разглашать сведения, полученные в ходе исполнения Договора, третьим лицам без согласия другой стороны.',
            '11.2. Срок действия обязательств по конфиденциальности — в течение 3 (трёх) лет с даты подписания акта.',
          ]),
          _clause('12. РАЗРЕШЕНИЕ СПОРОВ', [
            '12.1. Споры и разногласия решаются путём переговоров.',
            '12.2. Претензионный порядок обязателен; срок ответа на претензию — 10 рабочих дней.',
            '12.3. При недостижении согласия спор рассматривается в суде по месту нахождения Исполнителя в соответствии с законодательством РФ.',
          ]),
          _clause('13. РАСТОРЖЕНИЕ ДОГОВОРА', [
            '13.1. Договор может быть расторгнут по соглашению сторон или в одностороннем порядке в случаях, предусмотренных законодательством РФ.',
            '13.2. При расторжении Договора стороны производят взаиморасчёты за фактически выполненные работы.',
          ]),
          _clause('14. ЗАКЛЮЧИТЕЛЬНЫЕ ПОЛОЖЕНИЯ', [
            '14.1. Договор вступает в силу с момента подписания и действует до полного исполнения обязательств.',
            '14.2. Изменения и дополнения оформляются письменно и подписываются обеими сторонами.',
            '14.3. Договор составлен в двух экземплярах, по одному для каждой стороны, имеющих равную юридическую силу.',
            '14.4. Приложения: Приложение №1 — Смета, являющееся неотъемлемой частью Договора.',
            '14.5. Во всём, что не предусмотрено настоящим Договором, стороны руководствуются законодательством РФ.',
          ]),
          pw.SizedBox(height: 14),
          pw.Text('15. РЕКВИЗИТЫ И ПОДПИСИ СТОРОН',
              style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          _requisites(company, project),
          pw.Spacer(),
          _footerInline(footerLogo, 2, 2),
        ],
      ),
    ));

    return pdf.save();
  }

  // ================= ПРИЛОЖЕНИЕ №1 =================
  static Future<Uint8List> generateContractAppendixBytes(
      Project project, String contractNumber, String contractDate,
      List<HistoryItem> history, List<Room> rooms, double deliveryCost) async {
    final pdf = pw.Document();
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();
    final company = await Storage.getCompanyProfile();
    final prices = await Storage.getMaterialPrices();
    final markup = await Storage.getMarkup();
    final projectWorks = await Storage.getProjectWorks(project.id);
    final stagesData = _groupMaterials(history, rooms);
    double grandTotalMaterials = 0.0;
    double grandTotalWorks = 0.0;

    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(pageFormat: PdfPageFormat.a4, theme: pw.ThemeData.withFont(base: font, bold: fontBold)),
      footer: (ctx) => _footer(ctx, footerLogo),
      build: (ctx) => [
        pw.Center(child: pw.Text('Приложение №1 к Договору № $contractNumber от $contractDate',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 8),
        pw.Center(child: pw.Text('СМЕТА', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 4),
        pw.Center(child: pw.Text('на объект «${project.name}» (${project.address})', style: const pw.TextStyle(fontSize: 10))),
        pw.SizedBox(height: 12),
        pw.Text(
          'Исполнитель: ${company['name']!.isNotEmpty ? company['name']! : '____________'}    Заказчик: ${project.clientName.isNotEmpty ? project.clientName : '____________'}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.Divider(height: 20),
        ...stagesData.entries.expand((stage) {
          double stageTotal = 0;
          final rows = <List<String>>[];
          stage.value.forEach((name, data) {
            final qty = data['qty'] as double;
            final basePrice = prices[name] ?? 0.0;
            final finalPrice = basePrice * (1 + markup / 100);
            final total = qty * finalPrice;
            stageTotal += total;
            grandTotalMaterials += total;
            rows.add([name, '${qty.toStringAsFixed(2)} ${data['unit']}', '${formatNum(finalPrice)} ₽', '${formatNum(total)} ₽']);
          });
          return [
            pw.SizedBox(height: 10),
            _stageHeader('Этап: ${stage.key}', PdfColors.blue100, PdfColors.blue900),
            _table(['Материал', 'Кол-во', 'Цена', 'Сумма'], rows),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text('Итого по этапу: ${formatNum(stageTotal)} ₽',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            ),
          ];
        }),
        if (projectWorks.isNotEmpty) ...[
          pw.SizedBox(height: 15),
          _stageHeader('Стоимость работ', PdfColors.orange100, PdfColors.orange900),
          _worksTable(projectWorks, (t) => grandTotalWorks += t),
        ],
        pw.SizedBox(height: 15),
        _totalsBox(grandTotalMaterials, grandTotalWorks, deliveryCost),
        pw.SizedBox(height: 25),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('Исполнитель: _________________', style: const pw.TextStyle(fontSize: 10)),
          pw.Text('Заказчик: _________________', style: const pw.TextStyle(fontSize: 10)),
        ]),
      ],
    ));
    return pdf.save();
  }

  // ================= АКТ КС-2 =================
  static Future<Uint8List> generateActBytes(
      Project project, String actNumber, String actDate,
      List<Map<String, dynamic>> works, double totalAmount) async {
    final pdf = pw.Document();
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();
    final company = await Storage.getCompanyProfile();

    final rows = <List<String>>[];
    int i = 1;
    for (var w in works) {
      final price = (w['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (w['qty'] as num?)?.toDouble() ?? 0.0;
      final sum = price * qty;
      rows.add([
        '${i++}',
        w['name'].toString(),
        w['unit']?.toString() ?? '',
        qty.toStringAsFixed(2),
        '${formatNum(price)} ₽',
        '${formatNum(sum)} ₽',
      ]);
    }

    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(pageFormat: PdfPageFormat.a4, theme: pw.ThemeData.withFont(base: font, bold: fontBold)),
      footer: (ctx) => _footer(ctx, footerLogo),
      build: (ctx) => [
        pw.Center(child: pw.Text('АКТ О ПРИЁМКЕ ВЫПОЛНЕННЫХ РАБОТ № $actNumber',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
        pw.Center(child: pw.Text('(форма КС-2)   от $actDate', style: const pw.TextStyle(fontSize: 10))),
        pw.SizedBox(height: 12),
        pw.Text('Заказчик: ${project.clientName.isNotEmpty ? project.clientName : '____________'}', style: const pw.TextStyle(fontSize: 10)),
        pw.Text('Исполнитель: ${company['name']!.isNotEmpty ? company['name']! : '____________'}', style: const pw.TextStyle(fontSize: 10)),
        pw.Text('Объект: ${project.name}, ${project.address}', style: const pw.TextStyle(fontSize: 10)),
        if (project.contractNumber.isNotEmpty)
          pw.Text('Договор: № ${project.contractNumber}${project.contractDate.isNotEmpty ? ' от ${project.contractDate}' : ''}',
              style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: ['№', 'Наименование работ', 'Ед.', 'Кол-во', 'Цена', 'Сумма'],
          data: rows,
          columnWidths: {
            0: const pw.FlexColumnWidth(0.6),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FlexColumnWidth(0.8),
            3: const pw.FlexColumnWidth(1.2),
            4: const pw.FlexColumnWidth(1.5),
            5: const pw.FlexColumnWidth(1.5),
          },
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: {
            0: pw.Alignment.center,
            1: pw.Alignment.centerLeft,
            2: pw.Alignment.center,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
            5: pw.Alignment.centerRight,
          },
          border: pw.TableBorder.all(),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
        ),
        pw.SizedBox(height: 10),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('ИТОГО: ${formatNum(totalAmount)} ₽',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
        ),
        pw.SizedBox(height: 20),
        pw.Text('Работы выполнены в полном объёме, замечаний по качеству и объёмам нет.',
            style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 25),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Исполнитель:', style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 20),
            pw.Text('_________________ / _______________', style: const pw.TextStyle(fontSize: 10)),
          ]),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Заказчик:', style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 20),
            pw.Text('_________________ / _______________', style: const pw.TextStyle(fontSize: 10)),
          ]),
        ]),
      ],
    ));
    return pdf.save();
  }

  // ================= ВСПОМОГАТЕЛЬНЫЕ =================
  static pw.Widget _clause(String title, List<String> lines) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
        ...lines.map((l) => pw.Text(l, style: const pw.TextStyle(fontSize: 8.5))),
      ]),
    );
  }

  static pw.Widget _requisites(Map<String, String> company, Project project) {
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('ИСПОЛНИТЕЛЬ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        if (company['name']!.isNotEmpty) pw.Text(company['name']!, style: const pw.TextStyle(fontSize: 9)),
        if (company['inn']!.isNotEmpty) pw.Text('ИНН: ${company['inn']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['ogrn']!.isNotEmpty) pw.Text('ОГРН(ИП): ${company['ogrn']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['legal_address']!.isNotEmpty) pw.Text('Адрес: ${company['legal_address']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['phone']!.isNotEmpty) pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['email']!.isNotEmpty) pw.Text('Email: ${company['email']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['bank']!.isNotEmpty) pw.Text('Банк: ${company['bank']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['bik']!.isNotEmpty) pw.Text('БИК: ${company['bik']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['rs']!.isNotEmpty) pw.Text('Р/с: ${company['rs']}', style: const pw.TextStyle(fontSize: 9)),
        if (company['ks']!.isNotEmpty) pw.Text('К/с: ${company['ks']}', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 10),
        pw.Text('Подпись: _________________', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 4),
        pw.Text('Расшифровка: _____________', style: const pw.TextStyle(fontSize: 9)),
      ])),
      pw.SizedBox(width: 12),
      pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('ЗАКАЗЧИК', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        if (project.clientName.isNotEmpty) pw.Text(project.clientName, style: const pw.TextStyle(fontSize: 9)),
        if (project.clientInn.isNotEmpty) pw.Text('ИНН: ${project.clientInn}', style: const pw.TextStyle(fontSize: 9)),
        if (project.clientPassportNumber.isNotEmpty)
          pw.Text('Паспорт: ${project.clientPassportSeries} № ${project.clientPassportNumber}',
              style: const pw.TextStyle(fontSize: 9)),
        if (project.clientPassportIssuedBy.isNotEmpty)
          pw.Text('Выдан: ${project.clientPassportIssuedBy} ${project.clientPassportIssueDate}',
              style: const pw.TextStyle(fontSize: 9)),
        if (project.clientRegistrationAddress.isNotEmpty)
          pw.Text('Адрес: ${project.clientRegistrationAddress}', style: const pw.TextStyle(fontSize: 9)),
        if (project.phone.isNotEmpty) pw.Text('Тел: ${project.phone}', style: const pw.TextStyle(fontSize: 9)),
        if (project.clientEmail.isNotEmpty) pw.Text('Email: ${project.clientEmail}', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 10),
        pw.Text('Подпись: _________________', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 4),
        pw.Text('Расшифровка: _____________', style: const pw.TextStyle(fontSize: 9)),
      ])),
    ]);
  }

  // ================= СОВМЕСТИМОСТЬ =================
  static Future<void> generatePurchaseRequest(Project p, List<HistoryItem> h, List<Room> r, double d) async {
    final bytes = await generatePurchaseRequestBytes(p, h, r, d);
    final safeName = p.clientName.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
    await Printing.sharePdf(bytes: bytes, filename: safeName.isNotEmpty ? 'КП_$safeName.pdf' : 'КП_${p.name}.pdf');
  }

  static Future<void> generateMaterialRequest(Project p, List<HistoryItem> h, List<Room> r) async {
    final bytes = await generateMaterialRequestBytes(p, h, r);
    final safeName = p.name.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
    await Printing.sharePdf(bytes: bytes, filename: safeName.isNotEmpty ? 'Заявка_$safeName.pdf' : 'Заявка_на_материалы.pdf');
  }
}
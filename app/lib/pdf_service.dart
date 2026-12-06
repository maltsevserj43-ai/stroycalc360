import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models.dart';
import '../storage.dart';
import '../utils.dart';
import 'package:flutter/services.dart';

class PdfService {
  // --- 1. КОММЕРЧЕСКОЕ ПРЕДЛОЖЕНИЕ (С ЦЕНАМИ) ---
  static Future<void> generatePurchaseRequest(Project project, List<HistoryItem> history, List<Room> rooms, double deliveryCost) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.montserratRegular();
    final fontBold = await PdfGoogleFonts.montserratBold();

    final ByteData logoData = await rootBundle.load('assets/logo.png');
    final Uint8List logoBytes = logoData.buffer.asUint8List();
    final pdfImage = pw.MemoryImage(logoBytes);

    final company = await Storage.getCompanyProfile();
    final prices = await Storage.getMaterialPrices();
    final markup = await Storage.getMarkup();
    final projectWorks = await Storage.getProjectWorks(project.id);

    final Map<String, Map<String, Map<String, dynamic>>> stagesData = {};
    final Map<String, String> roomMap = {for (var r in rooms) r.id: r.name};

    for (var item in history) {
      final roomName = roomMap[item.roomId] ?? 'Без этапа';
      stagesData.putIfAbsent(roomName, () => {});
      
      for (var mat in item.materials) {
        if (!stagesData[roomName]!.containsKey(mat.name)) {
          stagesData[roomName]![mat.name] = {'qty': 0.0, 'unit': mat.unit};
        }
        stagesData[roomName]![mat.name]!['qty'] = (stagesData[roomName]![mat.name]!['qty'] as double) + mat.qty;
      }
    }

    double grandTotalMaterials = 0.0;
    double grandTotalWorks = 0.0;

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        ),
        footer: (pw.Context context) {
          return pw.Container(
            height: 30,
            alignment: pw.Alignment.bottomCenter,
            margin: const pw.EdgeInsets.only(top: 20),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Row(children: [
                  pw.Image(pdfImage, width: 12, height: 12),
                  pw.SizedBox(width: 5),
                  pw.Text('Расчет выполнен в приложении СтройКальк360', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                ]),
                pw.Text('Стр. ${context.pageNumber} из ${context.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
              ],
            ),
          );
        },
        build: (pw.Context context) => [
          pw.Center(
            child: pw.Text('Коммерческое предложение', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 20),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Исполнитель:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(company['name']!.isNotEmpty ? company['name']! : 'Не указан', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    if (company['phone']!.isNotEmpty) pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 10)),
                    if (company['email']!.isNotEmpty) pw.Text('Email: ${company['email']}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Объект:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(project.name, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
                    pw.Text(project.address, style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.center),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Заказчик:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(project.clientName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right),
                    pw.Text('Тел: ${project.phone}', style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right),
                  ],
                ),
              ),
            ],
          ),
          
          pw.Divider(thickness: 1, height: 30),

          ...stagesData.entries.expand((stage) {
            double stageTotal = 0;
            final List<List<String>> tableData = [];
            
            stage.value.forEach((name, data) {
              final qty = data['qty'] as double;
              final basePrice = prices[name] ?? 0.0;
              final finalPrice = basePrice * (1 + markup / 100);
              final total = qty * finalPrice;
              stageTotal += total;
              grandTotalMaterials += total;
              
              tableData.add([
                name,
                '${qty.toStringAsFixed(2)} ${data['unit']}',
                '${formatNum(finalPrice)} ₽',
                '${formatNum(total)} ₽',
              ]);
            });

            return [
              pw.SizedBox(height: 15),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                color: PdfColors.blue100,
                child: pw.Text('Этап: ${stage.key}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
              ),
              pw.SizedBox(height: 5),
              pw.TableHelper.fromTextArray(
                headers: ['Материал', 'Кол-во', 'Цена', 'Сумма'],
                data: tableData,
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                },
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                cellStyle: const pw.TextStyle(fontSize: 11),
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerRight,
                  2: pw.Alignment.centerRight,
                  3: pw.Alignment.centerRight,
                },
                border: pw.TableBorder.all(),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              ),
              pw.SizedBox(height: 5),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text('Итого по этапу: ${formatNum(stageTotal)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              ),
            ];
          }),

          if (projectWorks.isNotEmpty) ...[
            pw.SizedBox(height: 25),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
              color: PdfColors.orange100,
              child: pw.Text('Стоимость работ', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.orange900)),
            ),
            pw.SizedBox(height: 5),
            pw.TableHelper.fromTextArray(
              headers: ['Наименование работ', 'Кол-во', 'Цена', 'Сумма'],
              data: projectWorks.map((w) {
                final price = (w['price'] as num?)?.toDouble() ?? 0.0;
                final qty = (w['qty'] as num?)?.toDouble() ?? 1.0;
                final total = price * qty;
                grandTotalWorks += total;
                
                return [
                  w['name'].toString(),
                  qty.toStringAsFixed(2),
                  '${formatNum(price)} ₽',
                  '${formatNum(total)} ₽',
                ];
              }).toList(),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.5),
              },
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
              cellStyle: const pw.TextStyle(fontSize: 11),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
              },
              border: pw.TableBorder.all(),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            ),
          ],

          pw.SizedBox(height: 25),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all(), borderRadius: pw.BorderRadius.circular(5)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Итого материалы: ${formatNum(grandTotalMaterials)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                if (grandTotalWorks > 0) pw.Text('Итого работы: ${formatNum(grandTotalWorks)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                if (deliveryCost > 0) pw.Text('Доставка: ${formatNum(deliveryCost)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Divider(),
                pw.Text('ВСЕГО К ОПЛАТЕ: ${formatNum(grandTotalMaterials + grandTotalWorks + deliveryCost)} ₽', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: PdfColors.blue900)),
              ],
            ),
          ),

          pw.SizedBox(height: 40),
          pw.Text('Подпись заказчика: _________________', style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    final safeName = project.clientName.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
    final fileName = safeName.isNotEmpty ? 'КП_$safeName.pdf' : 'КП_${project.name}.pdf';
    
    await Printing.sharePdf(bytes: await pdf.save(), filename: fileName);
  }

  // --- 2. ЗАЯВКА НА МАТЕРИАЛЫ (БЕЗ ЦЕН) ---
  static Future<void> generateMaterialRequest(Project project, List<HistoryItem> history, List<Room> rooms) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.montserratRegular();
    final fontBold = await PdfGoogleFonts.montserratBold();

    final ByteData logoData = await rootBundle.load('assets/logo.png');
    final Uint8List logoBytes = logoData.buffer.asUint8List();
    final pdfImage = pw.MemoryImage(logoBytes);

    final company = await Storage.getCompanyProfile();

    final Map<String, Map<String, Map<String, dynamic>>> stagesData = {};
    final Map<String, String> roomMap = {for (var r in rooms) r.id: r.name};

    for (var item in history) {
      final roomName = roomMap[item.roomId] ?? 'Без этапа';
      stagesData.putIfAbsent(roomName, () => {});
      
      for (var mat in item.materials) {
        if (!stagesData[roomName]!.containsKey(mat.name)) {
          stagesData[roomName]![mat.name] = {'qty': 0.0, 'unit': mat.unit};
        }
        stagesData[roomName]![mat.name]!['qty'] = (stagesData[roomName]![mat.name]!['qty'] as double) + mat.qty;
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        ),
        footer: (pw.Context context) {
          return pw.Container(
            height: 30,
            alignment: pw.Alignment.bottomCenter,
            margin: const pw.EdgeInsets.only(top: 20),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Row(children: [
                  pw.Image(pdfImage, width: 12, height: 12),
                  pw.SizedBox(width: 5),
                  pw.Text('Сгенерировано в СтройКальк360', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                ]),
                pw.Text('Стр. ${context.pageNumber} из ${context.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
              ],
            ),
          );
        },
        build: (pw.Context context) => [
          pw.Center(
            child: pw.Text('Заявка на закупку материалов', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 20),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('От кого:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(company['name']!.isNotEmpty ? company['name']! : 'Не указан', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                    if (company['phone']!.isNotEmpty) pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Для объекта:', style: pw.TextStyle(fontWeight: pw.FontWeight.normal, color: PdfColors.grey700, fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(project.name, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right),
                    pw.Text(project.address, style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right),
                  ],
                ),
              ),
            ],
          ),
          
          pw.Divider(thickness: 1, height: 30),

          ...stagesData.entries.expand((stage) {
            final List<List<String>> tableData = [];
            
            stage.value.forEach((name, data) {
              final qty = data['qty'] as double;
              tableData.add([
                name,
                qty.toStringAsFixed(2),
                data['unit'],
              ]);
            });

            return [
              pw.SizedBox(height: 15),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                color: PdfColors.grey300,
                child: pw.Text('Этап: ${stage.key}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
              ),
              pw.SizedBox(height: 5),
              pw.TableHelper.fromTextArray(
                headers: ['Материал', 'Количество', 'Ед. изм.'],
                data: tableData,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                cellStyle: const pw.TextStyle(fontSize: 11),
                border: pw.TableBorder.all(),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              ),
            ];
          }),

          pw.SizedBox(height: 40),
          pw.Text('Подпись: _________________', style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    final safeName = project.name.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
    final fileName = safeName.isNotEmpty ? 'Заявка_$safeName.pdf' : 'Заявка_на_материалы.pdf';
    
    await Printing.sharePdf(bytes: await pdf.save(), filename: fileName);
  }
}
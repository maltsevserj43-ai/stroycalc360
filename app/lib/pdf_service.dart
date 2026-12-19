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
  // Стандартный логотип приложения (всегда в футере)
  static Future<pw.MemoryImage> _loadFooterLogo() async {
    final ByteData logoData = await rootBundle.load('assets/logo.png');
    final Uint8List logoBytes = logoData.buffer.asUint8List();
    return pw.MemoryImage(logoBytes);
  }

  // Логотип для шапки КП: свой файл или одна из 10 иконок; иначе null
  static Future<pw.Widget?> _buildHeaderLogo() async {
    final prefs = await SharedPreferences.getInstance();

    final path = prefs.getString('custom_logo_path');
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        return pw.Image(
          pw.MemoryImage(bytes),
          width: 56,
          height: 56,
          fit: pw.BoxFit.contain,
        );
      }
    }

    final preset = prefs.getString('logo_preset');
    if (preset != null && preset.isNotEmpty) {
      final svg = _presetSvg(preset);
      if (svg != null) {
        return pw.SvgImage(svg: svg, width: 48, height: 48);
      }
    }
    return null;
  }

  static String? _presetSvg(String id) {
    switch (id) {
      case 'home':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3L2 12h3v9h6v-6h2v6h6v-9h3z"/></svg>';
      case 'roof':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 4L2 14h20z"/></svg>';
      case 'foundation':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 18h18v3H3zM5 12h14v4H5z"/></svg>';
      case 'construction':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 20l6-6 2 2-6 6zM14 6l4-2 2 2-2 4z"/></svg>';
      case 'handyman':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 21l7-7 2 2-7 7zM14 4l6 6-2 2-6-6z"/></svg>';
      case 'grid':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z"/></svg>';
      case 'paint':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 5h14v4H4zM6 9h10v3H6zM11 12h2v8h-2z"/></svg>';
      case 'layers':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3l9 5-9 5-9-5zM3 13l9 5 9-5-2-1-7 4-7-4z"/></svg>';
      case 'carpenter':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 20l4-4 8-8 4 4-8 8z"/></svg>';
      case 'park':
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3l5 7h-3v4h-4v-4H7zM11 14h2v7h-2z"/></svg>';
      default:
        return null;
    }
  }

  // ================= КП (С ЦЕНАМИ) =================
  static Future<Uint8List> generatePurchaseRequestBytes(
    Project project,
    List<HistoryItem> history,
    List<Room> rooms,
    double deliveryCost,
  ) async {
    final pdf = pw.Document();

    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();
    final headerLogo = await _buildHeaderLogo();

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
        stagesData[roomName]![mat.name]!['qty'] =
            (stagesData[roomName]![mat.name]!['qty'] as double) + mat.qty;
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
                  pw.Image(footerLogo, width: 12, height: 12),
                  pw.SizedBox(width: 5),
                  pw.Text(
                    'Создано в приложении СтройКальк360',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                  ),
                ]),
                pw.Text(
                  'Стр. ${context.pageNumber} из ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) => [
          // Шапка: логотип (если выбран) + заголовок
          pw.Center(
            child: pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (headerLogo != null) ...[
                  headerLogo,
                  pw.SizedBox(width: 12),
                ],
                pw.Text(
                  'Коммерческое предложение',
                  style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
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
                    pw.Text('Исполнитель:',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700,
                            fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      company['name']!.isNotEmpty ? company['name']! : 'Не указан',
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                    ),
                    if (company['phone']!.isNotEmpty)
                      pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 10)),
                    if (company['email']!.isNotEmpty)
                      pw.Text('Email: ${company['email']}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Объект:',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700,
                            fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      project.name,
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.Text(project.address,
                        style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.center),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Заказчик:',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700,
                            fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      project.clientName,
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.right,
                    ),
                    pw.Text('Тел: ${project.phone}',
                        style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right),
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
                child: pw.Text(
                  'Этап: ${stage.key}',
                  style: pw.TextStyle(
                      fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
                ),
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
                child: pw.Text(
                  'Итого по этапу: ${formatNum(stageTotal)} ₽',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
            ];
          }),

          if (projectWorks.isNotEmpty) ...[
            pw.SizedBox(height: 25),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
              color: PdfColors.orange100,
              child: pw.Text(
                'Стоимость работ',
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.orange900),
              ),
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
            decoration: pw.BoxDecoration(
                border: pw.Border.all(), borderRadius: pw.BorderRadius.circular(5)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Итого материалы: ${formatNum(grandTotalMaterials)} ₽',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                if (grandTotalWorks > 0)
                  pw.Text('Итого работы: ${formatNum(grandTotalWorks)} ₽',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                if (deliveryCost > 0)
                  pw.Text('Доставка: ${formatNum(deliveryCost)} ₽',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Divider(),
                pw.Text(
                  'ВСЕГО К ОПЛАТЕ: ${formatNum(grandTotalMaterials + grandTotalWorks + deliveryCost)} ₽',
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 16, color: PdfColors.blue900),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 40),
          pw.Text('Подпись заказчика: _________________', style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    return pdf.save();
  }

  // ================= ЗАЯВКА НА МАТЕРИАЛЫ (БЕЗ ЦЕН) =================
  static Future<Uint8List> generateMaterialRequestBytes(
    Project project,
    List<HistoryItem> history,
    List<Room> rooms,
  ) async {
    final pdf = pw.Document();

    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final footerLogo = await _loadFooterLogo();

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
        stagesData[roomName]![mat.name]!['qty'] =
            (stagesData[roomName]![mat.name]!['qty'] as double) + mat.qty;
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
                  pw.Image(footerLogo, width: 12, height: 12),
                  pw.SizedBox(width: 5),
                  pw.Text(
                    'Создано в приложении СтройКальк360',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                  ),
                ]),
                pw.Text(
                  'Стр. ${context.pageNumber} из ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) => [
          pw.Center(
            child: pw.Text(
              'Заявка на закупку материалов',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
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
                    pw.Text('От кого:',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700,
                            fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      company['name']!.isNotEmpty ? company['name']! : 'Не указан',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                    ),
                    if (company['phone']!.isNotEmpty)
                      pw.Text('Тел: ${company['phone']}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Для объекта:',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700,
                            fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      project.name,
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.right,
                    ),
                    pw.Text(project.address,
                        style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right),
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
                child: pw.Text(
                  'Этап: ${stage.key}',
                  style: pw.TextStyle(
                      fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                ),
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

    return pdf.save();
  }

  // Совместимость: старые методы (сразу шарят PDF)
  static Future<void> generatePurchaseRequest(
    Project project,
    List<HistoryItem> history,
    List<Room> rooms,
    double deliveryCost,
  ) async {
    final bytes = await generatePurchaseRequestBytes(project, history, rooms, deliveryCost);
    final safeName = project.clientName.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
    final fileName = safeName.isNotEmpty ? 'КП_$safeName.pdf' : 'КП_${project.name}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  static Future<void> generateMaterialRequest(
    Project project,
    List<HistoryItem> history,
    List<Room> rooms,
  ) async {
    final bytes = await generateMaterialRequestBytes(project, history, rooms);
    final safeName = project.name.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
    final fileName = safeName.isNotEmpty ? 'Заявка_$safeName.pdf' : 'Заявка_на_материалы.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }
}
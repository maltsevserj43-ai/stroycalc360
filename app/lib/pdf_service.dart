import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'models.dart';

class PdfService {
  static Future<void> generatePurchaseRequest(Project project, List<HistoryItem> history, List<Room> rooms) async {
    final pdf = pw.Document();
    
    final font = await PdfGoogleFonts.montserratRegular();
    final fontBold = await PdfGoogleFonts.montserratBold();

    // Группировка: Этап -> Материал -> {qty, unit}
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
          pw.SizedBox(height: 20),

          // Вывод по этапам
          ...stagesData.entries.expand((stage) => [
            pw.SizedBox(height: 15),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
              color: PdfColors.blue100,
              child: pw.Text('Этап: ${stage.key}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            ),
            pw.SizedBox(height: 5),
            pw.TableHelper.fromTextArray(
              headers: ['Материал', 'Количество', 'Ед. изм.'],
              data: stage.value.entries.map((e) => [
                e.key,
                (e.value['qty'] as double).toStringAsFixed(2),
                e.value['unit'],
              ]).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
              cellStyle: const pw.TextStyle(fontSize: 11),
              border: pw.TableBorder.all(),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            ),
          ]),

          pw.SizedBox(height: 40),
          pw.Text('Подпись заказчика: _________________', style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Заявка_${project.name}.pdf');
  }
}
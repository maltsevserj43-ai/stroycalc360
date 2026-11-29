import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'models.dart';

class PdfService {
  static Future<void> generatePurchaseRequest(Project project, List<HistoryItem> history) async {
    final pdf = pw.Document();
    
    // Правильный метод загрузки кириллицы для библиотеки printing
    final font = await PdfGoogleFonts.montserratRegular();
    final fontBold = await PdfGoogleFonts.montserratBold();

    Map<String, Map<String, dynamic>> allMaterials = {};
    for (var item in history) {
      for (var mat in item.materials) {
        if (!allMaterials.containsKey(mat.name)) {
          allMaterials[mat.name] = {'qty': 0.0, 'unit': mat.unit};
        }
        allMaterials[mat.name]!['qty'] = (allMaterials[mat.name]!['qty'] as double) + mat.qty;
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
          pw.SizedBox(height: 30),
          pw.TableHelper.fromTextArray(
            headers: ['Материал', 'Количество', 'Ед. изм.'],
            data: allMaterials.entries.map((e) => [
              e.key,
              (e.value['qty'] as double).toStringAsFixed(2),
              e.value['unit'],
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
            cellStyle: const pw.TextStyle(fontSize: 12),
            border: pw.TableBorder.all(),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          ),
          pw.SizedBox(height: 40),
          pw.Text('Подпись заказчика: _________________', style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Заявка_${project.name}.pdf');
  }
}
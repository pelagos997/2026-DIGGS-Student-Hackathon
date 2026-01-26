import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'pile_session_logic.dart';
import 'hammer_model.dart';

class ExportService {
  static Future<void> exportToCSV(SessionState session) async {
    List<List<dynamic>> rows = [];

    // Header Info
    rows.add(['Project', session.projectName]);
    rows.add(['Pile Group', session.pileGroup]);
    rows.add(['Pile Number', session.pileNumber]);
    rows.add(['Ground Elevation', session.groundElevation]);
    rows.add(['Start Depth', session.startDepth]);
    rows.add([]); // Empty row

    // Table Headers
    rows.add(['Elevation (ft)', 'Blow Count', 'Time', 'Avg Stroke (ft)']);

    // Data Rows
    for (var log in session.logs.reversed) {
      rows.add([
        log.depth.toStringAsFixed(2),
        log.blowCount,
        DateFormat('HH:mm:ss').format(log.timestamp),
        log.stroke.toStringAsFixed(2),
      ]);
    }

    String csvData = const ListToCsvConverter().convert(rows);
    String fileName = _generateFileName(session, "csv");

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(csvData);

    await Share.shareXFiles([XFile(file.path)], text: 'Pile Stroke Log - CSV');
  }

  static Future<void> exportToPDF(SessionState session, {Hammer? hammer, int printFrequency = 1}) async {
    final pdf = pw.Document();

    // Prepare data based on frequency
    List<List<String>> tableData = [];
    int cumulativeBlowCount = 0;
    
    // We want the logs in chronological order for processing
    final chronoLogs = session.logs.reversed.toList();

    for (var log in chronoLogs) {
      if (printFrequency == 0) {
        // Fallback to summary if frequency is 0 (though we should handle this in UI)
        tableData.add([
          log.depth.toStringAsFixed(2),
          log.blowCount.toString(),
          DateFormat('HH:mm:ss').format(log.timestamp),
          log.stroke.toStringAsFixed(2),
        ]);
      } else {
        for (int i = 0; i < log.blows.length; i++) {
          cumulativeBlowCount++;
          if (cumulativeBlowCount % printFrequency == 0) {
            final blow = log.blows[i];
            tableData.add([
              cumulativeBlowCount.toString(),
              log.depth.toStringAsFixed(2),
              DateFormat('HH:mm:ss').format(blow.timestamp),
              blow.strokeHeight.toStringAsFixed(2),
            ]);
          }
        }
      }
    }

    final String tableHeader = printFrequency == 0 
        ? 'Summary Log' 
        : 'Detailed Log (Every $printFrequency Blows)';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Pile Stroke Log',
                      style: pw.TextStyle(
                          fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.Text(DateFormat('yyyy-MM-dd').format(DateTime.now())),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            
            // Project & Hammer Details Section
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                color: PdfColors.grey50,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text("Project Details:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    children: [
                      pw.Expanded(child: pw.Text('Project: ${session.projectName}')),
                      pw.Expanded(child: pw.Text('Pile Group: ${session.pileGroup}')),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Expanded(child: pw.Text('Pile Number: ${session.pileNumber}')),
                      pw.Expanded(child: pw.Text('Ground Elevation: ${session.groundElevation} ft')),
                    ],
                  ),
                  if (hammer != null) ...[
                    pw.SizedBox(height: 12),
                    pw.Divider(color: PdfColors.grey400, thickness: 0.5),
                    pw.SizedBox(height: 8),
                    pw.Text("Hammer Details:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      children: [
                        pw.Expanded(child: pw.Text('Hammer: ${hammer.make} ${hammer.model}')),
                        pw.Expanded(child: pw.Text('Ram Weight: ${hammer.weight} kips')),
                      ],
                    ),
                    pw.Row(
                      children: [
                        pw.Expanded(child: pw.Text('Max Stroke: ${hammer.stroke} ft')),
                        pw.Expanded(child: pw.Text('Power: ${hammer.power} ft-lbs')),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            
            pw.SizedBox(height: 24),
            pw.Text(tableHeader, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: printFrequency == 0 
                  ? ['Elevation (ft)', 'Blow Count', 'Time', 'Avg Stroke (ft)']
                  : ['Blow #', 'Depth (ft)', 'Time', 'Stroke (ft)'],
              data: tableData,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey),
              cellAlignment: pw.Alignment.center,
              cellStyle: const pw.TextStyle(fontSize: 9),
              rowDecoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey100, width: 0.5)),
              ),
            ),
          ];
        },
      ),
    );

    final String fileName = _generateFileName(session, "pdf");
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    await Share.shareXFiles([XFile(file.path)], text: 'Pile Stroke Log - PDF');
  }

  static String _generateFileName(SessionState session, String extension) {
    String project = session.projectName.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    String group = session.pileGroup.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    String number = session.pileNumber.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    
    // Fallback if inputs are empty
    if (project.isEmpty) project = "Project";
    if (number.isEmpty) number = "Pile";
    
    String timestamp = DateFormat('MMddyy_HHmm').format(DateTime.now());
    
    String baseName = "${project}_${group}_$number".replaceAll(RegExp(r'\s+'), '_');
    return "${baseName}_$timestamp.$extension";
  }
}

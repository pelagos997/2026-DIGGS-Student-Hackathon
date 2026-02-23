import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'pile_session_logic.dart';
import 'hammer_model.dart';
import 'pile_logic.dart';
import 'settings_logic.dart';

/// Result of a PDF export operation.
class ExportResult {
  final bool success;
  final String message;
  final String? filePath;

  ExportResult({required this.success, required this.message, this.filePath});
}

class ExportService {
  /// Generates the PDF bytes and filename without saving or sharing.
  static Future<({List<int> bytes, String fileName})> _buildPDF(
    SessionState session, {
    Hammer? hammer,
    int printFrequency = 1,
    PileSelectionState? pileState,
    String pileLength = '',
    UnitSystem unitSystem = UnitSystem.imperial,
  }) async {
    final String unitSuffix = unitSystem.unitSuffix;
    final pdf = pw.Document();

    // Prepare data based on frequency
    List<List<String>> tableData = [];
    int cumulativeBlowCount = 0;
    
    // We want the logs in chronological order for processing
    final chronoLogs = session.logs.reversed.toList();
    
    // Track depth progression
    double currentIntervalStartDepth = session.startDepth;

    for (var log in chronoLogs) {
      if (printFrequency == 0) {
        // Summary Log: Just show the end depth of the interval
        tableData.add([
          log.depth.toStringAsFixed(2),
          log.blowCount.toString(),
          DateFormat('HH:mm:ss').format(log.timestamp),
          log.stroke == 0 ? "- - -" : log.stroke.toStringAsFixed(2),
        ]);
        // Update start depth for next iteration
        currentIntervalStartDepth = log.depth;
      } else {
        // Detailed Log: Calculate depth per blow
        // Calculate travel per blow for this interval
        final double intervalTravel = log.depth - currentIntervalStartDepth;
        final int blowCountInInterval = log.blows.length; 
        final double travelPerBlow = blowCountInInterval > 0 
            ? intervalTravel / blowCountInInterval 
            : 0.0;

        for (int i = 0; i < log.blows.length; i++) {
          cumulativeBlowCount++;
          
          if (cumulativeBlowCount % printFrequency == 0) {
            final blow = log.blows[i];
            
            // Calculate depth at this specific blow
            final double rawDepth = currentIntervalStartDepth + (travelPerBlow * (i + 1));
            final double currentBlowDepth = (rawDepth * 100).round() / 100;

            tableData.add([
              cumulativeBlowCount.toString(),
              currentBlowDepth.toStringAsFixed(2),
              DateFormat('HH:mm:ss').format(blow.timestamp),
              (blow.strokeHeight == 0 || blow.strokeHeight > session.maxHammerStroke) ? "- - -" : blow.strokeHeight.toStringAsFixed(2),
            ]);
          }
        }
        // Update start depth for next iteration
        currentIntervalStartDepth = log.depth;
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
          final isMetric = unitSystem == UnitSystem.metric;
          final double hWeight = (hammer?.weight ?? 0.0) * (isMetric ? 4.4482216153 : 1.0);
          final double hStroke = (hammer?.stroke ?? 0.0) * (isMetric ? 0.3048 : 1.0);
          final double hPower = (hammer?.power ?? 0.0) * (isMetric ? 1.355818 : 1.0);
          final String weightUnit = isMetric ? "kN" : "kips";
          final String powerUnit = isMetric ? "kNm" : "kip-ft";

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
            
            // Project & Pile/Hammer Details Section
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
                      pw.Expanded(child: pw.Text('Location: ${session.projectLocation}')),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Expanded(child: pw.Text('Contractor: ${session.contractorName}')),
                      pw.Expanded(child: pw.Text('Inspector: ${session.inspectorName}')),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Expanded(child: pw.Text('Substructure Element: ${session.pileGroup}')),
                      pw.Expanded(child: pw.Text('Pile Number: ${session.pileNumber}')),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Expanded(child: pw.Text('Ground Elevation: ${session.groundElevation} $unitSuffix')),
                      pw.Expanded(child: pw.Text('')),
                    ],
                  ),
                  if (pileState != null || hammer != null) ...[
                    pw.SizedBox(height: 12),
                    pw.Divider(color: PdfColors.grey400, thickness: 0.5),
                    pw.SizedBox(height: 8),
                    
                    // Show Pile Details for both unit systems
                    if (pileState != null) ...[
                      pw.Text("Pile Details:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                      pw.SizedBox(height: 4),
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Text('Pile Material: ${pileState.selectedMaterial?.displayName ?? "N/A"}')),
                          pw.Expanded(child: pw.Text('Pile Type: ${pileState.selectedPileType?.displayName ?? "N/A"}')),
                        ],
                      ),
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Text('Section Size: ${pileState.selectedSectionSize ?? "N/A"}')),
                          pw.Expanded(child: pw.Text('Cross-Section Area: ${pileState.selectedSection?.crossSectionArea.toStringAsFixed(2) ?? "N/A"} ${isMetric ? "sq. cm" : "sq. in."}')),
                        ],
                      ),
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Text('Pile Length: ${pileLength.isNotEmpty ? "$pileLength $unitSuffix" : "N/A"}')),
                          pw.Expanded(child: pw.Text('')),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                    ],
                    
                    if (hammer != null) ...[
                      pw.Text("Hammer Details:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                      pw.SizedBox(height: 4),
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Text('Hammer: ${hammer.make} ${hammer.model}')),
                          pw.Expanded(child: pw.Text('Ram Weight: ${hWeight.toStringAsFixed(3)} $weightUnit')),
                        ],
                      ),
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Text('Max Stroke: ${hStroke.toStringAsFixed(3)} $unitSuffix')),
                          pw.Expanded(child: pw.Text('Power: ${hPower.toStringAsFixed(3)} $powerUnit')),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
            
            pw.SizedBox(height: 24),
            pw.Text(tableHeader, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: printFrequency == 0 
                  ? ['Elevation ($unitSuffix)', 'Blow Count', 'Time', 'Avg Stroke ($unitSuffix)']
                  : ['Blow #', 'Depth ($unitSuffix)', 'Time', 'Stroke ($unitSuffix)'],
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
    final bytes = await pdf.save();
    return (bytes: bytes, fileName: fileName);
  }

  /// Save the PDF directly to the device's Downloads folder.
  /// Returns an [ExportResult] with success/failure info and the saved path.
  static Future<ExportResult> saveToDevice(
    SessionState session, {
    Hammer? hammer,
    int printFrequency = 1,
    PileSelectionState? pileState,
    String pileLength = '',
    UnitSystem unitSystem = UnitSystem.imperial,
  }) async {
    try {
      final result = await _buildPDF(
        session,
        hammer: hammer,
        printFrequency: printFrequency,
        pileState: pileState,
        pileLength: pileLength,
        unitSystem: unitSystem,
      );

      // Determine the Downloads directory path.
      // On Android, /storage/emulated/0/Download is the standard public Downloads folder.
      // On iOS, we fall back to the app's documents directory.
      String savePath;
      if (Platform.isAndroid) {
        final downloadsDir = Directory('/storage/emulated/0/Download');
        if (await downloadsDir.exists()) {
          savePath = downloadsDir.path;
        } else {
          // Fallback to external storage directory
          final extDir = await getExternalStorageDirectory();
          savePath = extDir?.path ?? (await getApplicationDocumentsDirectory()).path;
        }
      } else {
        final docsDir = await getApplicationDocumentsDirectory();
        savePath = docsDir.path;
      }

      // If a file with the same name already exists, add a counter suffix
      String fileName = result.fileName;
      String fullPath = '$savePath/$fileName';
      int counter = 1;
      while (await File(fullPath).exists()) {
        final nameWithoutExt = result.fileName.replaceAll('.pdf', '');
        fileName = '${nameWithoutExt}_($counter).pdf';
        fullPath = '$savePath/$fileName';
        counter++;
      }

      final file = File(fullPath);
      await file.writeAsBytes(result.bytes);

      return ExportResult(
        success: true,
        message: 'Saved to Downloads as $fileName',
        filePath: fullPath,
      );
    } catch (e) {
      return ExportResult(
        success: false,
        message: 'Failed to save: $e',
      );
    }
  }

  /// Share the PDF via the system share sheet, with the proper filename preserved.
  static Future<void> sharePDF(
    SessionState session, {
    Hammer? hammer,
    int printFrequency = 1,
    PileSelectionState? pileState,
    String pileLength = '',
    UnitSystem unitSystem = UnitSystem.imperial,
  }) async {
    final result = await _buildPDF(
      session,
      hammer: hammer,
      printFrequency: printFrequency,
      pileState: pileState,
      pileLength: pileLength,
      unitSystem: unitSystem,
    );

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/${result.fileName}');
    await file.writeAsBytes(result.bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Pile Stroke Log - PDF',
      fileNameOverrides: [result.fileName],
    );
  }

  /// Legacy method for backward compatibility — now delegates to sharePDF.
  static Future<void> exportToPDF(
    SessionState session, {
    Hammer? hammer,
    int printFrequency = 1,
    PileSelectionState? pileState,
    String pileLength = '',
    UnitSystem unitSystem = UnitSystem.imperial,
  }) async {
    await sharePDF(
      session,
      hammer: hammer,
      printFrequency: printFrequency,
      pileState: pileState,
      pileLength: pileLength,
      unitSystem: unitSystem,
    );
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



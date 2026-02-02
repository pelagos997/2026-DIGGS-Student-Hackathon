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

class ExportService {
  static Future<void> exportToPDF(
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
          log.stroke.toStringAsFixed(2),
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
            // currentStart + (per_blow_dist * blow_index_1_based)
            // Round to nearest hundredth as requested
            final double rawDepth = currentIntervalStartDepth + (travelPerBlow * (i + 1));
            final double currentBlowDepth = (rawDepth * 100).round() / 100;

            tableData.add([
              cumulativeBlowCount.toString(),
              currentBlowDepth.toStringAsFixed(2),
              DateFormat('HH:mm:ss').format(blow.timestamp),
              blow.strokeHeight.toStringAsFixed(2),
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
                    
                    // Only show Pile Details if NOT metric
                    if (pileState != null && unitSystem == UnitSystem.imperial) ...[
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
                          pw.Expanded(child: pw.Text('Cross-Section Area: ${pileState.selectedSection?.crossSectionArea.toStringAsFixed(2) ?? "N/A"} sq. in.')),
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
                      // If metric, we still show pile length here since it was moved out from pile details
                      if (unitSystem == UnitSystem.metric) ...[
                        pw.Row(
                          children: [
                            pw.Expanded(child: pw.Text('Pile Length: ${pileLength.isNotEmpty ? "$pileLength $unitSuffix" : "N/A"}')),
                            pw.Expanded(child: pw.Text('')),
                          ],
                        ),
                      ],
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


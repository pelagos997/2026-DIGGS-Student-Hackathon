import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/pile_session_logic.dart';
import '../core/audio_processor.dart';

class LogScreen extends ConsumerWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(pileSessionProvider);
    final audioState = ref.watch(audioProcessorProvider);
    final sessionNotifier = ref.read(pileSessionProvider.notifier);
    final audioNotifier = ref.read(audioProcessorProvider.notifier);

    // Listen for new blows
    ref.listen(audioProcessorProvider.select((s) => s.strokeCount), (
      prev,
      next,
    ) {
      final currentAudioState = ref.read(audioProcessorProvider);
      sessionNotifier.recordBlow(currentAudioState.lastCalculatedStroke);
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF424242),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          'Stroke Log',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          // Calibration Button
          IconButton(
            icon: Icon(Icons.tune,
                color: audioState.isCalibrating ? Colors.orange : Colors.white),
            onPressed: audioState.isCalibrating
                ? null
                : () {
                    // Show confirmation or just start? The user asked for a "Calibrate Noise" button.
                    // Workflow: 1. Stop hammer. 2. Hit Calibrate. 3. Listen 3s.
                    audioNotifier.startCalibration();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text(
                            "Calibrating... Please keep quiet for 3 seconds.")));
                  },
            tooltip: "Calibrate Noise Level",
          )
        ],
      ),
      body: Column(
        children: [
          // Header Info
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoItem("Project", sessionState.projectName),
                _buildInfoItem(
                  "Pile",
                  "${sessionState.pileGroup} - ${sessionState.pileNumber}",
                ),
                _buildInfoItem(
                  "Cur. Elev.",
                  (sessionState.groundElevation - sessionState.currentDepth)
                      .toStringAsFixed(1),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Table Headers
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            color: Colors.grey[200],
            child: Row(
              children: [
                Expanded(child: _buildTableHeader("Depth (ft)")),
                Expanded(child: _buildTableHeader("Blow Count")),
                Expanded(child: _buildTableHeader("Time")),
                Expanded(child: _buildTableHeader("Stroke (ft)")),
              ],
            ),
          ),

          // Log List
          Expanded(
            child: ListView.builder(
              itemCount: sessionState.logs.length,
              itemBuilder: (context, index) {
                final log = sessionState.logs[index];
                return Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.grey[300]!),
                    ),
                    color: index % 2 == 0 ? Colors.white : Colors.grey[50],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildTableCell(log.depth.toStringAsFixed(2)),
                      ),
                      Expanded(
                        child: _buildTableCell(log.blowCount.toString()),
                      ),
                      Expanded(
                        child: _buildTableCell(
                          DateFormat('HH:mm').format(log.timestamp),
                        ),
                      ),
                      Expanded(
                        child: _buildTableCell(log.stroke.toStringAsFixed(2)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Current Interval Live Stats
          Container(
            padding: const EdgeInsets.all(8),
            color: audioState.isCalibrating
                ? Colors.orange.withAlpha(50)
                : Colors.black12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (audioState.isCalibrating) ...[
                  const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 8),
                  Text("Calibrating Noise Floor...",
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange)),
                ] else ...[
                  Text(
                    "Current Blows: ${sessionState.currentIntervalBlowCount}",
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 20),
                  Text(
                    "Last Stroke: ${audioState.lastCalculatedStroke.toStringAsFixed(2)} ft",
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 20),
                  Text(
                    audioState.isRecording ? "Listening" : "Paused",
                    style: TextStyle(
                        color:
                            audioState.isRecording ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold),
                  ),
                ]
              ],
            ),
          ),

          // Debug / Info regarding Threshold
          Container(
            color: Colors.black87,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              "Threshold: ${(audioState.threshold * 100).toStringAsFixed(1)}%",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ),

          // Footer Controls
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  sessionNotifier.incrementDepth();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF424242),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  "Increment",
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // Audio Toggle
          Padding(
            padding: const EdgeInsets.only(bottom: 24.0),
            child: FloatingActionButton(
              mini: true,
              backgroundColor:
                  audioState.isRecording ? Colors.red : Colors.green,
              child: Icon(audioState.isRecording ? Icons.mic_off : Icons.mic),
              onPressed: () => audioNotifier.toggleRecording(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
        Text(
          value,
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildTableHeader(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTableCell(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.inter(fontSize: 14, color: Colors.black87),
    );
  }
}

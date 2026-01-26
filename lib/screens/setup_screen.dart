import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'log_screen.dart';
import '../core/pile_session_logic.dart';
import '../core/export_service.dart';
import '../core/hammer_logic.dart';
import '../widgets/hammer_selection_widget.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _projectController = TextEditingController();
  final _pileGroupController = TextEditingController();
  final _pileNumberController = TextEditingController();
  final _groundElevationController = TextEditingController();
  final _startDepthController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize with current session state (e.g. if we return to this screen)
    final currentState = ref.read(pileSessionProvider);
    _projectController.text = currentState.projectName;
    _pileGroupController.text = currentState.pileGroup;
    _pileNumberController.text = currentState.pileNumber;
    if (currentState.groundElevation != 0.0) {
      _groundElevationController.text = currentState.groundElevation.toString();
    }
    if (currentState.startDepth != 0.0) {
      _startDepthController.text = currentState.startDepth.toString();
    }
  }

  @override
  void dispose() {
    _projectController.dispose();
    _pileGroupController.dispose();
    _pileNumberController.dispose();
    _groundElevationController.dispose();
    _startDepthController.dispose();
    super.dispose();
  }

  void _startLog() {
    if (_formKey.currentState!.validate()) {
      // Get the selected hammer's max stroke
      final hammerState = ref.read(hammerSelectionProvider);
      final double maxStroke = hammerState.selectedHammer?.stroke ?? 999.0;
      
      // Save details to provider
      ref.read(pileSessionProvider.notifier).startSession(
            projectName: _projectController.text,
            pileGroup: _pileGroupController.text,
            pileNumber: _pileNumberController.text,
            groundElevation: double.parse(_groundElevationController.text),
            startDepth: double.parse(_startDepthController.text),
            maxHammerStroke: maxStroke,
          );

      // Navigate to Log Screen
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (context) => const LogScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen for session resets to clear fields automatically
    ref.listen(pileSessionProvider, (previous, next) {
      if (next.pileGroup.isEmpty && _pileGroupController.text.isNotEmpty) {
        _pileGroupController.clear();
        _pileNumberController.clear();
        _groundElevationController.clear();
        _startDepthController.clear();
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Light grey background
      appBar: AppBar(
      centerTitle: true,
        title: Text(
          'Pile Stroke Log',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF424242), // Dark grey
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader("Project"),
              _buildTextField(
                controller: _projectController,
                hint: "[Enter Project Name]",
                label: "Project Name",
                textCapitalization: TextCapitalization.words,
              ),
              _buildTextField(
                controller: _pileGroupController,
                hint: "[Enter Pile Group]",
                label: "Pile Group",
                textCapitalization: TextCapitalization.words,
              ),
              _buildTextField(
                controller: _pileNumberController,
                hint: "[Enter Pile Number]",
                label: "Pile Number",
              ),
              const SizedBox(height: 24),
              _buildSectionHeader("Reference Levels"),
              _buildTextField(
                controller: _groundElevationController,
                hint: "[Enter Elevation]",
                label: "Ground Elevation (ft)",
                keyboardType: TextInputType.number,
              ),
              _buildTextField(
                controller: _startDepthController,
                hint: "[Enter Depth]",
                label: "Pile Penetration Depth (ft)",
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 24),
              const HammerSelectionWidget(),
              const SizedBox(height: 24),

              // Action Buttons
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _startLog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    "Start",
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Required';
            return null;
          },
        ),
      ),
    );
  }


}

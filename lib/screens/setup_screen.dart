import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'log_screen.dart';
import '../core/pile_session_logic.dart';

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
      // Save details to provider
      ref.read(pileSessionProvider.notifier).startSession(
            projectName: _projectController.text,
            pileGroup: _pileGroupController.text,
            pileNumber: _pileNumberController.text,
            groundElevation: double.parse(_groundElevationController.text),
            startDepth: double.parse(_startDepthController.text),
          );

      // Navigate to Log Screen
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (context) => const LogScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Light grey background
      appBar: AppBar(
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
              ),
              _buildTextField(
                controller: _pileGroupController,
                hint: "[Enter Pile Group]",
                label: "Pile Group",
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
              const SizedBox(height: 48),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.play_arrow,
                    color: Colors.green,
                    onPressed: _startLog,
                  ),
                  _buildActionButton(
                    icon: Icons.mic,
                    color: Colors.grey[800]!,
                    onPressed: () {
                      // Just a visual placeholder or quick test?
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.stop,
                    color: Colors.red,
                    onPressed: () {},
                  ),
                ],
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

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 32),
        onPressed: onPressed,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/hammer_logic.dart';
import '../core/settings_logic.dart';

class HammerSelectionWidget extends ConsumerWidget {
  const HammerSelectionWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hammerState = ref.watch(hammerSelectionProvider);
    final notifier = ref.read(hammerSelectionProvider.notifier);

    if (hammerState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader("Hammer Details"),
        
        // 1. Manufacturer Dropdown
        _buildDropdown(
          label: "Hammer Manufacturer",
          value: hammerState.selectedMake,
          items: hammerState.availableMakes,
          onChanged: notifier.selectMake,
          hint: "Select Manufacturer",
        ),
        
        // 2. Model Dropdown
        _buildDropdown(
          label: "Hammer Model",
          value: hammerState.selectedModel,
          items: hammerState.availableModels,
          onChanged: notifier.selectModel,
          hint: "Select Model",
          isDisabled: hammerState.selectedMake == null,
        ),

        const SizedBox(height: 8),

        // Auto-populated fields row
        Row(
          children: [
            Expanded(
              child: _buildReadOnlyField(
                label: "Weight (kips)",
                value: hammerState.selectedHammer?.weight.toStringAsFixed(3) ?? "-",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildReadOnlyField(
                label: "Stroke (${ref.watch(settingsProvider).unitSystem.unitSuffix})",
                value: hammerState.selectedHammer?.stroke.toStringAsFixed(3) ?? "-",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildReadOnlyField(
                label: "Power (kip-${ref.watch(settingsProvider).unitSystem.unitSuffix})",
                value: hammerState.selectedHammer?.power.toStringAsFixed(3) ?? "-",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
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

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required String hint,
    bool isDisabled = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: DropdownButtonHideUnderline(
          child: DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: label,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            isExpanded: true,
            hint: Text(hint),
            value: value,
            items: items.map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(item),
              );
            }).toList(),
            onChanged: isDisabled ? null : onChanged,
            // Ensure we handle invalid values casually if list updates
            // (though state logic should handle this)
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyField({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14, 
              fontWeight: FontWeight.w500,
              color: Colors.black87
            ),
          ),
        ),
      ],
    );
  }
}

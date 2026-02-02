import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/pile_logic.dart';
import '../core/pile_model.dart';
import '../core/settings_logic.dart';

class PileSelectionWidget extends ConsumerWidget {
  const PileSelectionWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pileState = ref.watch(pileSelectionProvider);
    final notifier = ref.read(pileSelectionProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader("Pile Details"),

        // 1. Pile Material Dropdown
        _buildDropdown<PileMaterial>(
          label: "Pile Material",
          value: pileState.selectedMaterial,
          items: PileMaterial.values,
          itemLabel: (m) => m.displayName,
          onChanged: notifier.selectMaterial,
          hint: "Select Material",
        ),

        // 2. Pile Type Dropdown (filtered by material)
        _buildDropdown<PileType>(
          label: "Pile Type",
          value: pileState.selectedPileType,
          items: pileState.availablePileTypes,
          itemLabel: (t) => t.displayName,
          onChanged: (type) {
            if (type != null) notifier.selectPileType(type);
          },
          hint: "Select Pile Type",
          isDisabled: pileState.selectedMaterial == null,
        ),

        // 3. Section Size Dropdown
        _buildStringDropdown(
          label: "Section Size",
          value: pileState.selectedSectionSize,
          items: pileState.availableSectionSizes,
          onChanged: notifier.selectSectionSize,
          hint: "Select Section Size",
          isDisabled: pileState.selectedPileType == null,
          isLoading: pileState.isLoading,
        ),

        const SizedBox(height: 8),

        // Auto-populated Cross-Section Area field (similar to hammer weight/stroke/power)
        if (pileState.selectedSection != null) ...[
          Builder(builder: (context) {
            final unitSystem = ref.watch(settingsProvider).unitSystem;
            final isMetric = unitSystem == UnitSystem.metric;
            final double area = pileState.selectedSection!.crossSectionArea;
            
            // Convert sq. in to sq. cm if metric (1 sq in = 6.4516 sq cm)
            final double displayArea = isMetric ? area * 6.4516 : area;
            final String unitLabel = isMetric ? "sq. cm" : "sq. in.";

            return _buildReadOnlyField(
              label: "Cross-Section Area ($unitLabel)",
              value: displayArea.toStringAsFixed(2),
            );
          }),
          const SizedBox(height: 16),
        ],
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

  Widget _buildDropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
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
          child: DropdownButtonFormField<T>(
            decoration: InputDecoration(
              labelText: label,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            isExpanded: true,
            hint: Text(hint),
            value: items.contains(value) ? value : null,
            items: items.map((T item) {
              return DropdownMenuItem<T>(
                value: item,
                child: Text(itemLabel(item)),
              );
            }).toList(),
            onChanged: isDisabled ? null : onChanged,
          ),
        ),
      ),
    );
  }

  Widget _buildStringDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required String hint,
    bool isDisabled = false,
    bool isLoading = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: isLoading
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "Loading sections...",
                      style: GoogleFonts.inter(color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            : DropdownButtonHideUnderline(
                child: DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: label,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  isExpanded: true,
                  hint: Text(hint),
                  value: items.contains(value) ? value : null,
                  items: items.map((String item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    );
                  }).toList(),
                  onChanged: isDisabled ? null : onChanged,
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
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

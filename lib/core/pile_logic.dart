import 'package:csv/csv.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'pile_model.dart';
import 'package:collection/collection.dart';

// --- Repository ---

class PileRepository {
  /// Map of pile type to list of sections loaded from CSV
  final Map<PileType, List<PileSection>> _sectionsByType = {};

  /// CSV file names for each pile type
  /// You will provide these 5 CSV files:
  /// - h_pile_sections.csv
  /// - pipe_pile_sections.csv
  /// - square_pile_sections.csv
  /// - octagonal_pile_sections.csv
  /// - circular_pile_sections.csv
  static const Map<PileType, String> _csvFileNames = {
    PileType.hPile: 'assets/h_pile_sections.csv',
    PileType.pipePile: 'assets/pipe_pile_sections.csv',
    PileType.squarePile: 'assets/square_pile_sections.csv',
    PileType.octagonalPile: 'assets/octagonal_pile_sections.csv',
    PileType.circularPile: 'assets/circular_pile_sections.csv',
  };

  /// Load sections for a specific pile type from CSV
  Future<void> loadSectionsForType(PileType type) async {
    if (_sectionsByType.containsKey(type)) {
      return; // Already loaded
    }

    final fileName = _csvFileNames[type];
    if (fileName == null) return;

    try {
      final String rawData = await rootBundle.loadString(fileName);
      final List<List<dynamic>> csvData = const CsvToListConverter(eol: '\n').convert(rawData);

      // Check if first row is header (contains "Section" or similar)
      int startIndex = 0;
      if (csvData.isNotEmpty) {
        final firstCell = csvData[0][0].toString().toLowerCase();
        if (firstCell.contains('section') || firstCell.contains('size') || firstCell.contains('designation')) {
          startIndex = 1;
        }
      }

      List<PileSection> sections = [];
      for (int i = startIndex; i < csvData.length; i++) {
        final row = csvData[i];
        if (row.length >= 2) {
          sections.add(PileSection.fromCsvList(row, type));
        }
      }

      _sectionsByType[type] = sections;
    } catch (e) {
      print("Error loading pile sections for ${type.displayName}: $e");
      _sectionsByType[type] = []; // Empty list on error
    }
  }

  /// Get available section sizes for a pile type
  List<String> getSectionSizes(PileType type) {
    final sections = _sectionsByType[type] ?? [];
    return sections.map((s) => s.sectionSize).toList();
  }

  /// Get a specific section by type and size
  PileSection? getSection(PileType type, String sectionSize) {
    final sections = _sectionsByType[type] ?? [];
    return sections.firstWhereOrNull((s) => s.sectionSize == sectionSize);
  }
}

final pileRepositoryProvider = Provider<PileRepository>((ref) {
  return PileRepository();
});

// --- State Management ---

class PileSelectionState {
  final PileMaterial? selectedMaterial;
  final PileType? selectedPileType;
  final String? selectedSectionSize;
  final PileSection? selectedSection; // Contains auto-populated data
  final List<String> availableSectionSizes;
  final bool isLoading;

  PileSelectionState({
    this.selectedMaterial,
    this.selectedPileType,
    this.selectedSectionSize,
    this.selectedSection,
    this.availableSectionSizes = const [],
    this.isLoading = false,
  });

  /// Get available pile types based on selected material
  List<PileType> get availablePileTypes {
    if (selectedMaterial == null) return [];
    return PileType.forMaterial(selectedMaterial!);
  }

  PileSelectionState copyWith({
    PileMaterial? selectedMaterial,
    PileType? selectedPileType,
    String? selectedSectionSize,
    PileSection? selectedSection,
    List<String>? availableSectionSizes,
    bool? isLoading,
    bool clearPileType = false,
    bool clearSectionSize = false,
    bool clearSection = false,
  }) {
    return PileSelectionState(
      selectedMaterial: selectedMaterial ?? this.selectedMaterial,
      selectedPileType: clearPileType ? null : (selectedPileType ?? this.selectedPileType),
      selectedSectionSize: clearSectionSize ? null : (selectedSectionSize ?? this.selectedSectionSize),
      selectedSection: clearSection ? null : (selectedSection ?? this.selectedSection),
      availableSectionSizes: availableSectionSizes ?? this.availableSectionSizes,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class PileSelectionNotifier extends StateNotifier<PileSelectionState> {
  final PileRepository _repository;

  PileSelectionNotifier(this._repository) : super(PileSelectionState());

  /// Called when user selects a pile material
  void selectMaterial(PileMaterial? material) {
    if (material == null || material == state.selectedMaterial) return;

    // Reset downstream selections when material changes
    state = PileSelectionState(
      selectedMaterial: material,
      // Pile type, section size, and section are reset
    );
  }

  /// Called when user selects a pile type
  Future<void> selectPileType(PileType? pileType) async {
    if (pileType == null || pileType == state.selectedPileType) return;

    // Show loading while fetching sections
    state = state.copyWith(
      selectedPileType: pileType,
      isLoading: true,
      clearSectionSize: true,
      clearSection: true,
      availableSectionSizes: [],
    );

    // Load sections for this pile type
    await _repository.loadSectionsForType(pileType);

    // Update state with available section sizes
    state = state.copyWith(
      availableSectionSizes: _repository.getSectionSizes(pileType),
      isLoading: false,
    );
  }

  /// Called when user selects a section size
  void selectSectionSize(String? sectionSize) {
    if (sectionSize == null || state.selectedPileType == null) return;

    final section = _repository.getSection(state.selectedPileType!, sectionSize);

    state = state.copyWith(
      selectedSectionSize: sectionSize,
      selectedSection: section,
    );
  }
}

final pileSelectionProvider =
    StateNotifierProvider<PileSelectionNotifier, PileSelectionState>((ref) {
  final repo = ref.watch(pileRepositoryProvider);
  return PileSelectionNotifier(repo);
});

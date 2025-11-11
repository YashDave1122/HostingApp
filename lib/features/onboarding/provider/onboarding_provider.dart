
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/experience_model.dart';
import '../../../services/api_service.dart';

class OnboardingState {
  final List<Experience> experiences;
  final List<int> selectedExperienceIds;
  final String description;
  final bool isLoading;

  OnboardingState({
    required this.experiences,
    required this.selectedExperienceIds,
    required this.description,
    required this.isLoading,
  });

  OnboardingState copyWith({
    List<Experience>? experiences,
    List<int>? selectedExperienceIds,
    String? description,
    bool? isLoading,
  }) {
    return OnboardingState(
      experiences: experiences ?? this.experiences,
      selectedExperienceIds: selectedExperienceIds ?? this.selectedExperienceIds,
      description: description ?? this.description,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  final ApiService _apiService;
  final Map<int, int> _originalPositions = {};

  OnboardingNotifier(this._apiService)
      : super(OnboardingState(
    experiences: [],
    selectedExperienceIds: [],
    description: '',
    isLoading: false,
  ));

  Future<void> loadExperiences() async {
    state = state.copyWith(isLoading: true);
    try {
      final response = await _apiService.getExperiences();
      state = state.copyWith(
        experiences: response.experiences,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  void toggleExperienceSelection(int experienceId) {
    final List<int> updatedSelection = List.from(state.selectedExperienceIds);

    if (updatedSelection.contains(experienceId)) {
      // Double-click: Deselect and restore original position
      updatedSelection.remove(experienceId);
      _restoreOriginalPosition(experienceId);
    } else {
      // First click: Select and move to first position
      updatedSelection.add(experienceId);
      _saveOriginalPosition(experienceId);
      _moveToFirstPosition(experienceId);
    }

    state = state.copyWith(selectedExperienceIds: updatedSelection);
  }

  void _saveOriginalPosition(int experienceId) {
    final currentIndex = state.experiences.indexWhere((exp) => exp.id == experienceId);
    if (currentIndex != -1 && !_originalPositions.containsKey(experienceId)) {
      _originalPositions[experienceId] = currentIndex;
    }
  }

  void _restoreOriginalPosition(int experienceId) {
    final originalIndex = _originalPositions[experienceId];
    if (originalIndex != null) {
      final experiences = List<Experience>.from(state.experiences);
      final currentIndex = experiences.indexWhere((exp) => exp.id == experienceId);

      if (currentIndex != -1 && currentIndex != originalIndex) {
        final experience = experiences.removeAt(currentIndex);
        experiences.insert(originalIndex, experience);
        state = state.copyWith(experiences: experiences);
      }

      _originalPositions.remove(experienceId);
    }
  }

  void _moveToFirstPosition(int experienceId) {
    final experiences = List<Experience>.from(state.experiences);
    final selectedIndex = experiences.indexWhere((exp) => exp.id == experienceId);

    if (selectedIndex > 0) {
      final selectedExperience = experiences.removeAt(selectedIndex);
      experiences.insert(0, selectedExperience);
      state = state.copyWith(experiences: experiences);
    }
  }

  void updateDescription(String text) {
    state = state.copyWith(description: text);
  }

  void logState() {
    print('=== CURRENT STATE ===');
    print('Selected Experience IDs: ${state.selectedExperienceIds}');
    print('Description: "${state.description}"');
    print('Description Length: ${state.description.length}');
    print('Total Experiences: ${state.experiences.length}');
    print('=====================');
  }
}

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, OnboardingState>(
      (ref) => OnboardingNotifier(ApiService()),
);
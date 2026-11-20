import '../../scan/models/scan_response_model.dart';

enum HistoryPeriod { daily, weekly, monthly, all }

class HistoryState {
  final int selectedDayIndex;
  final DateTime selectedDate;
  final HistoryPeriod selectedPeriod;
  final String dateText;
  final List<DailyMealItem> meals;
  final DailySummary summary;
  final bool isLoading;
  final String? error;
  final String activeProfileName;

  HistoryState({
    required this.selectedDayIndex,
    required this.selectedDate,
    required this.selectedPeriod,
    required this.dateText,
    required this.meals,
    required this.summary,
    this.isLoading = false,
    this.error,
    this.activeProfileName = 'Saya',
  });

  HistoryState copyWith({
    int? selectedDayIndex,
    DateTime? selectedDate,
    HistoryPeriod? selectedPeriod,
    String? dateText,
    List<DailyMealItem>? meals,
    DailySummary? summary,
    bool? isLoading,
    String? error,
    String? activeProfileName,
  }) {
    return HistoryState(
      selectedDayIndex: selectedDayIndex ?? this.selectedDayIndex,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      dateText: dateText ?? this.dateText,
      meals: meals ?? this.meals,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      activeProfileName: activeProfileName ?? this.activeProfileName,
    );
  }
}

class DailyMealItem {
  final String id;
  final String name;
  final String time;
  final int calories;
  final String recommendation;
  final double protein;
  final double fat;
  final double carbs;
  final double fiber;
  final double iron;
  final double calcium;
  final double water;
  final double ash;
  final double phosphorus;
  final double sodium;
  final double potassium;
  final double copper;
  final double zinc;
  final double vitB1;
  final double? bdd;
  final String reason;
  final String? photoUrl;
  final List<FoodCompositionItem> compositionDetails;

  DailyMealItem({
    required this.id,
    required this.name,
    required this.time,
    required this.calories,
    required this.recommendation,
    required this.protein,
    required this.fat,
    required this.carbs,
    this.fiber = 0.0,
    this.iron = 0.0,
    this.calcium = 0.0,
    this.water = 0.0,
    this.ash = 0.0,
    this.phosphorus = 0.0,
    this.sodium = 0.0,
    this.potassium = 0.0,
    this.copper = 0.0,
    this.zinc = 0.0,
    this.vitB1 = 0.0,
    this.bdd,
    this.reason = '',
    this.photoUrl,
    this.compositionDetails = const [],
  });
}

class DailySummary {
  final int currentCalories;
  final int targetCalories;
  final int currentProtein;
  final int targetProtein;
  final int currentCarbs;
  final int targetCarbs;

  DailySummary({
    required this.currentCalories,
    required this.targetCalories,
    required this.currentProtein,
    required this.targetProtein,
    required this.currentCarbs,
    required this.targetCarbs,
  });
}

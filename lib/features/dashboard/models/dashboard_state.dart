import '../../scan/models/scan_response_model.dart';

class DashboardState {
  final String userName;
  final String currentDate;
  final String activeProfileName;
  final double caloryPercentage;
  final int currentCalories;
  final int targetCalories;
  final double proteinPercentage;
  final double carbsPercentage;
  final double fatPercentage;
  final double ironPercentage;
  final double calciumPercentage;
  final List<FoodHistoryItem> recentMeals;
  final bool isLoading;

  DashboardState({
    required this.userName,
    required this.currentDate,
    required this.activeProfileName,
    required this.caloryPercentage,
    required this.currentCalories,
    required this.targetCalories,
    required this.proteinPercentage,
    required this.carbsPercentage,
    required this.fatPercentage,
    required this.ironPercentage,
    required this.calciumPercentage,
    required this.recentMeals,
    this.isLoading = false,
  });

  DashboardState copyWith({
    String? userName,
    String? currentDate,
    String? activeProfileName,
    double? caloryPercentage,
    int? currentCalories,
    int? targetCalories,
    double? proteinPercentage,
    double? carbsPercentage,
    double? fatPercentage,
    double? ironPercentage,
    double? calciumPercentage,
    List<FoodHistoryItem>? recentMeals,
    bool? isLoading,
  }) {
    return DashboardState(
      userName: userName ?? this.userName,
      currentDate: currentDate ?? this.currentDate,
      activeProfileName: activeProfileName ?? this.activeProfileName,
      caloryPercentage: caloryPercentage ?? this.caloryPercentage,
      currentCalories: currentCalories ?? this.currentCalories,
      targetCalories: targetCalories ?? this.targetCalories,
      proteinPercentage: proteinPercentage ?? this.proteinPercentage,
      carbsPercentage: carbsPercentage ?? this.carbsPercentage,
      fatPercentage: fatPercentage ?? this.fatPercentage,
      ironPercentage: ironPercentage ?? this.ironPercentage,
      calciumPercentage: calciumPercentage ?? this.calciumPercentage,
      recentMeals: recentMeals ?? this.recentMeals,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class FoodHistoryItem {
  final String id;
  final String name;
  final String time;
  final int calories;
  final String imagePath;
  final bool isSaved;
  final double protein;
  final double fat;
  final double carbs;
  final double fiber;
  final String recommendation;
  final String reason;
  final List<FoodCompositionItem> compositionDetails;

  FoodHistoryItem({
    required this.id,
    required this.name,
    required this.time,
    required this.calories,
    required this.imagePath,
    required this.isSaved,
    this.protein = 0.0,
    this.fat = 0.0,
    this.carbs = 0.0,
    this.fiber = 0.0,
    this.recommendation = 'Tersimpan',
    this.reason = '',
    this.compositionDetails = const [],
  });
}

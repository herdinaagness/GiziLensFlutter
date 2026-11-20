import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../profile/providers/profile_provider.dart';
import '../../profile/models/profile_state.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../dashboard/models/dashboard_state.dart';
import '../models/history_state.dart';
import '../../scan/models/scan_response_model.dart';

final historyProvider = StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  final profileState = ref.watch(profileProvider);
  final dashboardState = ref.watch(dashboardProvider);
  return HistoryNotifier(ref, profileState, dashboardState);
});

class HistoryNotifier extends StateNotifier<HistoryState> {
  final Ref _ref;
  final ProfileState _profileState;
  final DashboardState _dashboardState;

  HistoryNotifier(this._ref, this._profileState, this._dashboardState) : super(_initialState(_dashboardState.activeProfileName)) {
    AppLogger.info('HistoryNotifier', 'Initialized', data: {
      'motherName': _profileState.motherName,
      'activeProfile': _dashboardState.activeProfileName,
    });
    if (_profileState.motherName != 'Loading...') {
      fetchHistory();
    }
  }

  static HistoryState _initialState(String activeProfile) {
    final now = DateTime.now();
    return HistoryState(
      selectedDayIndex: 4, 
      selectedDate: now,
      selectedPeriod: HistoryPeriod.daily,
      dateText: DateFormat('EEEE, d MMMM yyyy', 'id').format(now),
      meals: [],
      summary: DailySummary(
        currentCalories: 0,
        targetCalories: 2200,
        currentProtein: 0,
        targetProtein: 75,
        currentCarbs: 0,
        targetCarbs: 300,
      ),
      isLoading: true,
      activeProfileName: activeProfile,
    );
  }

  void setActiveProfile(String profileName) {
    AppLogger.action('HistoryNotifier', 'Set active profile', data: {'profileName': profileName});
    if (state.activeProfileName == profileName) return;

    state = state.copyWith(activeProfileName: profileName);
    _ref.read(dashboardProvider.notifier).setActiveProfile(profileName);
    fetchHistory();
  }

  Future<void> fetchHistory() async {
    AppLogger.section('FETCH HISTORY');
    AppLogger.info('HistoryNotifier', 'Starting history fetch', data: {
      'selectedPeriod': state.selectedPeriod.toString(),
      'selectedDate': DateFormat('yyyy-MM-dd').format(state.selectedDate),
      'activeProfile': state.activeProfileName,
    });
    
    state = state.copyWith(isLoading: true, error: null);
    AppLogger.state('HistoryNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      String targetType = 'MOTHER';
      String targetId = _profileState.motherId;

      final currentActiveProfile = state.activeProfileName;

      if (currentActiveProfile != 'Saya') {
        final child = _profileState.children.firstWhereOrNull(
          (c) => c.name == currentActiveProfile,
        );
        if (child != null) {
          targetType = 'CHILD';
          targetId = child.id;
          AppLogger.info('HistoryNotifier', 'Target is child', data: {
            'childName': child.name,
            'childId': child.id,
          });
        }
      } else {
        AppLogger.info('HistoryNotifier', 'Target is mother', data: {
          'motherId': targetId,
        });
      }

      final Map<String, String> queryParams = {
        'target_type': targetType,
        'target_id': targetId,
      };

      if (state.selectedPeriod == HistoryPeriod.daily) {
        queryParams['date'] = DateFormat('yyyy-MM-dd').format(state.selectedDate);
        AppLogger.info('HistoryNotifier', 'Period: Daily', data: {'date': queryParams['date']});
      } else if (state.selectedPeriod == HistoryPeriod.weekly) {
        final now = DateTime.now();
        final startDate = now.subtract(const Duration(days: 6));
        queryParams['start_date'] = DateFormat('yyyy-MM-dd').format(startDate);
        queryParams['end_date'] = DateFormat('yyyy-MM-dd').format(now);
        AppLogger.info('HistoryNotifier', 'Period: Weekly', data: {
          'start_date': queryParams['start_date'],
          'end_date': queryParams['end_date'],
        });
      } else if (state.selectedPeriod == HistoryPeriod.monthly) {
        final now = DateTime.now();
        final startDate = now.subtract(const Duration(days: 29));
        queryParams['start_date'] = DateFormat('yyyy-MM-dd').format(startDate);
        queryParams['end_date'] = DateFormat('yyyy-MM-dd').format(now);
        AppLogger.info('HistoryNotifier', 'Period: Monthly', data: {
          'start_date': queryParams['start_date'],
          'end_date': queryParams['end_date'],
        });
      } else if (state.selectedPeriod == HistoryPeriod.all) {
        queryParams['all'] = '1';
        queryParams['period'] = 'all';
        queryParams['start_date'] = '2020-01-01';
        queryParams['end_date'] = DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 365)));
        AppLogger.info('HistoryNotifier', 'Period: All (Semua)', data: queryParams);
      }

      final uri = Uri.parse(ApiConstants.dashboardSummary).replace(queryParameters: queryParams);

      AppLogger.network('HistoryNotifier', 'GET ${ApiConstants.dashboardSummary}', data: queryParams);
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      AppLogger.network('HistoryNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        AppLogger.info('HistoryNotifier', 'Response data parsed');
        
        final summary = data['summary'];
        final List<dynamic> recentMealsRaw = data['recent_meals'];
        
        AppLogger.info('HistoryNotifier', 'Processing meals', data: {
          'mealsCount': recentMealsRaw.length,
        });
        
        // Sort descending (terbaru di atas) untuk tab Semua, Mingguan, dan Bulanan
        if (state.selectedPeriod == HistoryPeriod.all ||
            state.selectedPeriod == HistoryPeriod.weekly ||
            state.selectedPeriod == HistoryPeriod.monthly) {
          recentMealsRaw.sort((a, b) {
            final aTime = DateTime.tryParse(a['meal_time']?.toString() ?? '') ?? DateTime(1970);
            final bTime = DateTime.tryParse(b['meal_time']?.toString() ?? '') ?? DateTime(1970);
            return bTime.compareTo(aTime);
          });
        }

        final meals = recentMealsRaw.map((item) {
          final DateTime dt = DateTime.parse(item['meal_time']).toLocal(); // Convert to local timezone
          String timeStr;
          if (state.selectedPeriod == HistoryPeriod.daily) {
            timeStr = DateFormat('HH:mm').format(dt);
          } else if (state.selectedPeriod == HistoryPeriod.all) {
            timeStr = DateFormat('d MMM yyyy, HH:mm', 'id').format(dt);
          } else {
            timeStr = DateFormat('d MMM, HH:mm', 'id').format(dt);
          }
          
          // Safe parsing helpers
          int parseInt(dynamic value) => value is num ? value.toInt() : (int.tryParse(value?.toString() ?? '') ?? 0);
          double parseDouble(dynamic value) => value is num ? value.toDouble() : (double.tryParse(value?.toString() ?? '') ?? 0.0);

          // Parse composition details
          List<FoodCompositionItem> compositionDetails = [];
          if (item['composition_details'] != null && item['composition_details'] is List) {
            compositionDetails = (item['composition_details'] as List)
                .map((compItem) => FoodCompositionItem.fromJson(compItem as Map<String, dynamic>))
                .toList();
            AppLogger.info('HistoryNotifier', 'Composition details parsed for meal', data: {
              'mealId': item['id'].toString(),
              'compositionCount': compositionDetails.length,
            });
          } else {
            AppLogger.warning('HistoryNotifier', 'No composition details found for meal', data: {
              'mealId': item['id'].toString(),
              'hasField': item['composition_details'] != null,
            });
          }

          return DailyMealItem(
            id: item['id'].toString(),
            name: item['food_name_detected'],
            time: timeStr,
            calories: parseInt(item['calories_kcal']),
            recommendation: item['recommendation_status'] ?? 'Dianjurkan',
            protein: parseDouble(item['protein_g']),
            fat: parseDouble(item['fat_g']),
            carbs: parseDouble(item['carbs_g']),
            fiber: parseDouble(item['fiber_g']),
            iron: parseDouble(item['iron_mg']),
            calcium: parseDouble(item['calcium_mg']),
            water: parseDouble(item['water_g']),
            ash: parseDouble(item['ash_g']),
            phosphorus: parseDouble(item['phosphorus_mg']),
            sodium: parseDouble(item['sodium_mg']),
            potassium: parseDouble(item['potassium_mg']),
            copper: parseDouble(item['copper_mg']),
            zinc: parseDouble(item['zinc_mg']),
            vitB1: parseDouble(item['vit_b1_mg']),
            bdd: item['bdd_persen'] != null ? parseDouble(item['bdd_persen']) : null,
            reason: item['notes'] ?? '',
            photoUrl: item['photo_url'],
            compositionDetails: compositionDetails,
          );
        }).toList();

        // Adjust targets based on period
        int multiplier = 1;
        if (state.selectedPeriod == HistoryPeriod.weekly) multiplier = 7;
        if (state.selectedPeriod == HistoryPeriod.monthly) multiplier = 30;
        if (state.selectedPeriod == HistoryPeriod.all) multiplier = 0;

        int baseCal = targetType == 'MOTHER' ? 2550 : 1400;
        int baseProt = 75;
        int baseCarbs = 300;

        if (!mounted) return;
        
        int parseInt(dynamic value) => value is num ? value.toInt() : (int.tryParse(value?.toString() ?? '') ?? 0);

        final currentCal = parseInt(summary['current_calories']);
        final currentProtein = parseInt(summary['protein_g']);
        final currentCarbs = parseInt(summary['carbs_g']);
        
        AppLogger.info('HistoryNotifier', 'Summary calculated', data: {
          'currentCalories': currentCal,
          'targetCalories': baseCal * multiplier,
          'currentProtein': currentProtein,
          'mealsCount': meals.length,
        });

        state = state.copyWith(
          meals: meals,
          summary: DailySummary(
            currentCalories: currentCal,
            targetCalories: baseCal * multiplier,
            currentProtein: currentProtein,
            targetProtein: baseProt * multiplier,
            currentCarbs: currentCarbs,
            targetCarbs: baseCarbs * multiplier,
          ),
          isLoading: false,
        );
        
        AppLogger.success('HistoryNotifier', 'History fetched successfully');
        AppLogger.state('HistoryNotifier', 'State updated', newState: {
          'mealsCount': meals.length,
          'currentCalories': currentCal,
        });

      } else {
        AppLogger.error('HistoryNotifier', 'Failed to fetch history', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        if (!mounted) return;
        state = state.copyWith(isLoading: false, error: 'Gagal mengambil data riwayat');
      }
    } catch (e, stackTrace) {
      AppLogger.error('HistoryNotifier', 'Error fetching history', error: e, stackTrace: stackTrace);
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: 'Error: $e');
    }
  }

  void setPeriod(HistoryPeriod period) {
    AppLogger.action('HistoryNotifier', 'Set period', data: {'period': period.toString()});
    if (state.selectedPeriod == period) {
      AppLogger.info('HistoryNotifier', 'Period already selected, skipping');
      return;
    }
    String newDateText = state.dateText;
    if (period == HistoryPeriod.all) {
      newDateText = 'Semua Riwayat';
    } else if (period == HistoryPeriod.weekly) {
      newDateText = '7 Hari Terakhir';
    } else if (period == HistoryPeriod.monthly) {
      newDateText = '30 Hari Terakhir';
    } else if (period == HistoryPeriod.daily) {
      newDateText = DateFormat('EEEE, d MMMM yyyy', 'id').format(state.selectedDate);
    }
    state = state.copyWith(selectedPeriod: period, dateText: newDateText);
    AppLogger.state('HistoryNotifier', 'Period changed', newState: {'selectedPeriod': period.toString()});
    fetchHistory();
  }

  void selectDay(int index, String dateText) {
    AppLogger.action('HistoryNotifier', 'Select day', data: {'index': index, 'dateText': dateText});
    if (state.selectedDayIndex == index) {
      AppLogger.info('HistoryNotifier', 'Day already selected, skipping');
      return;
    }
    final selectedDate = DateTime.now().subtract(Duration(days: (4 - index).toInt()));
    state = state.copyWith(selectedDayIndex: index, selectedDate: selectedDate, dateText: dateText, selectedPeriod: HistoryPeriod.daily);
    AppLogger.state('HistoryNotifier', 'Day changed', newState: {
      'index': index,
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
    });
    fetchHistory();
  }

  void selectCustomDate(DateTime date) {
    AppLogger.action('HistoryNotifier', 'Select custom date', data: {
      'date': DateFormat('yyyy-MM-dd').format(date),
    });
    
    final now = DateTime.now();
    final difference = now.difference(DateTime(date.year, date.month, date.day)).inDays;
    int index = -1;
    
    // Check if it's within the last 5 days
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(selectedDay).inDays;
    
    if (diff >= 0 && diff <= 4) {
      index = 4 - diff;
    }
    
    AppLogger.info('HistoryNotifier', 'Custom date calculated', data: {
      'index': index,
      'diff': diff,
    });
    
    state = state.copyWith(
      selectedDayIndex: index,
      selectedDate: date,
      dateText: DateFormat('EEEE, d MMMM yyyy', 'id').format(date),
      selectedPeriod: HistoryPeriod.daily
    );
    AppLogger.state('HistoryNotifier', 'Custom date set', newState: {
      'date': DateFormat('yyyy-MM-dd').format(date),
    });
    fetchHistory();
  }

  Future<void> deleteHistory(String id) async {
    AppLogger.section('DELETE HISTORY');
    AppLogger.action('HistoryNotifier', 'Delete history item', data: {'id': id});
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      AppLogger.network('HistoryNotifier', 'DELETE ${ApiConstants.foodLogs}/$id');
      
      final response = await http.delete(
        Uri.parse('${ApiConstants.foodLogs}/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      AppLogger.network('HistoryNotifier', 'Delete response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        AppLogger.success('HistoryNotifier', 'History item deleted successfully');
        fetchHistory();
        _ref.read(dashboardProvider.notifier).fetchSummary();
        AppLogger.info('HistoryNotifier', 'Triggered history and dashboard refresh');
      } else {
        AppLogger.error('HistoryNotifier', 'Failed to delete history', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
    } catch (e, stackTrace) {
      AppLogger.error('HistoryNotifier', 'Error deleting history', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> editHistory(String id, String notes) async {
    AppLogger.section('EDIT HISTORY');
    AppLogger.action('HistoryNotifier', 'Edit history item', data: {
      'id': id,
      'notes': notes,
    });
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      final requestBody = {
        'notes': notes,
      };
      
      AppLogger.network('HistoryNotifier', 'PUT ${ApiConstants.foodLogs}/$id', data: requestBody);

      final response = await http.put(
        Uri.parse('${ApiConstants.foodLogs}/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('HistoryNotifier', 'Edit response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        AppLogger.success('HistoryNotifier', 'History item edited successfully');
        fetchHistory();
        _ref.read(dashboardProvider.notifier).fetchSummary();
        AppLogger.info('HistoryNotifier', 'Triggered history and dashboard refresh');
      } else {
        AppLogger.error('HistoryNotifier', 'Failed to edit history', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
    } catch (e, stackTrace) {
      AppLogger.error('HistoryNotifier', 'Error editing history', error: e, stackTrace: stackTrace);
    }
  }
}

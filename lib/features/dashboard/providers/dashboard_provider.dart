import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/app_logger.dart';
import '../../profile/providers/profile_provider.dart';
import '../../profile/models/profile_state.dart';
import '../models/dashboard_state.dart';
import '../../scan/models/scan_response_model.dart';

final dashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  final profileState = ref.watch(profileProvider);
  return DashboardNotifier(ref, profileState);
});

class DashboardNotifier extends StateNotifier<DashboardState> {
  final Ref _ref;
  final ProfileState _profileState;

  DashboardNotifier(this._ref, this._profileState) : super(_initialState()) {
    AppLogger.info('DashboardNotifier', 'Initialized', data: {
      'motherName': _profileState.motherName,
    });
    if (_profileState.motherName != 'Loading...') {
      _updateFromProfile();
    }
  }

  void _updateFromProfile() {
    AppLogger.action('DashboardNotifier', 'Update from profile');
    final firstName = _profileState.motherName.split(' ')[0];
    state = state.copyWith(
      userName: firstName, // First name
    );
    AppLogger.state('DashboardNotifier', 'Profile updated', newState: {
      'userName': firstName,
    });
    fetchSummary();
  }

  static DashboardState _initialState() {
    return DashboardState(
      userName: 'User',
      currentDate: DateFormat('EEEE, d MMMM yyyy', 'id').format(DateTime.now()),
      activeProfileName: 'Saya',
      caloryPercentage: 0,
      currentCalories: 0,
      targetCalories: 2550,
      proteinPercentage: 0,
      carbsPercentage: 0,
      fatPercentage: 0,
      ironPercentage: 0,
      calciumPercentage: 0,
      recentMeals: [],
      isLoading: false,
    );
  }

  Future<void> fetchSummary() async {
    AppLogger.section('FETCH DASHBOARD SUMMARY');
    AppLogger.info('DashboardNotifier', 'Starting dashboard summary fetch');
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('DashboardNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      String targetType = 'MOTHER';
      String targetId = _profileState.motherId;

      if (state.activeProfileName != 'Saya') {
        final child = _profileState.children.firstWhereOrNull(
          (c) => c.name == state.activeProfileName,
        );
        if (child != null) {
          targetType = 'CHILD';
          targetId = child.id;
          AppLogger.info('DashboardNotifier', 'Target changed to child', data: {
            'childName': child.name,
            'childId': child.id,
          });
        }
      } else {
        AppLogger.info('DashboardNotifier', 'Target is mother', data: {
          'motherId': targetId,
        });
      }

      final queryParams = {
        'target_type': targetType,
        'target_id': targetId,
      };

      final uri = Uri.parse(ApiConstants.dashboardSummary).replace(queryParameters: queryParams);
      
      AppLogger.network('DashboardNotifier', 'GET ${ApiConstants.dashboardSummary}', data: queryParams);
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      AppLogger.network('DashboardNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        AppLogger.info('DashboardNotifier', 'Response data parsed');
        
        final summary = data['summary'];
        final List<dynamic> recentMealsRaw = data['recent_meals'];

        // Targets
        int targetCal = targetType == 'MOTHER' ? 2550 : 1400;
        int targetProtein = targetType == 'MOTHER' ? 75 : 40;
        int targetCarbs = targetType == 'MOTHER' ? 300 : 150;
        int targetFat = targetType == 'MOTHER' ? 60 : 35;
        // Approximation targets for iron and calcium (mg) - mother 27mg/1200mg, child 10mg/600mg
        int targetIron = targetType == 'MOTHER' ? 27 : 10;
        int targetCalcium = targetType == 'MOTHER' ? 1200 : 600;

        AppLogger.info('DashboardNotifier', 'Targets set', data: {
          'targetType': targetType,
          'targetCal': targetCal,
          'targetProtein': targetProtein,
          'targetCarbs': targetCarbs,
        });

        // Safe parsing helpers
        int parseInt(dynamic value) => value is num ? value.toInt() : (int.tryParse(value?.toString() ?? '') ?? 0);
        double parseDouble(dynamic value) => value is num ? value.toDouble() : (double.tryParse(value?.toString() ?? '') ?? 0.0);

        final currentCal = parseInt(summary['current_calories']);
        final currentProtein = parseDouble(summary['protein_g']);
        final currentCarbs = parseDouble(summary['carbs_g']);
        final currentFat = parseDouble(summary['fat_g']);
        // According to FoodLogController API, summary returns iron_mg and calcium_mg, or fiber_g
        // But we'll just parse iron_mg and calcium_mg if they exist
        final currentIron = parseDouble(summary['iron_mg'] ?? 0);
        final currentCalcium = parseDouble(summary['calcium_mg'] ?? 0);
        
        AppLogger.info('DashboardNotifier', 'Current values parsed', data: {
          'currentCal': currentCal,
          'currentProtein': currentProtein,
          'currentCarbs': currentCarbs,
          'currentFat': currentFat,
        });
        
        // Sort descending: makanan paling baru di posisi atas
        recentMealsRaw.sort((a, b) {
          final aTime = DateTime.tryParse(a['meal_time']?.toString() ?? '') ?? DateTime(1970);
          final bTime = DateTime.tryParse(b['meal_time']?.toString() ?? '') ?? DateTime(1970);
          return bTime.compareTo(aTime);
        });

        // Recent meals mapping (ambil 2 makanan terakhir yang dimakan user)
        List<FoodHistoryItem> meals = recentMealsRaw.take(2).map((m) {
          final time = DateTime.parse(m['meal_time']).toLocal(); // Convert to local timezone
          final now = DateTime.now();
          final isToday = time.year == now.year && time.month == now.month && time.day == now.day;
          final isYesterday = time.year == now.year && time.month == now.month && time.day == now.subtract(const Duration(days: 1)).day;
          String displayTime;
          if (isToday) {
            displayTime = 'Hari ini, ${DateFormat('HH:mm').format(time)} WIB';
          } else if (isYesterday) {
            displayTime = 'Kemarin, ${DateFormat('HH:mm').format(time)} WIB';
          } else {
            displayTime = '${DateFormat('d MMM', 'id').format(time)}, ${DateFormat('HH:mm').format(time)} WIB';
          }
          
          // Parse composition details
          List<FoodCompositionItem> compositionDetails = [];
          if (m['composition_details'] != null && m['composition_details'] is List) {
            compositionDetails = (m['composition_details'] as List)
                .map((compItem) => FoodCompositionItem.fromJson(compItem as Map<String, dynamic>))
                .toList();
          }
          
          return FoodHistoryItem(
            id: m['id'].toString(),
            name: m['food_name_detected'],
            time: displayTime,
            calories: parseInt(m['calories_kcal']),
            imagePath: m['photo_url'] ?? 'assets/images/placeholder.png',
            isSaved: true,
            protein: parseDouble(m['protein_g']),
            fat: parseDouble(m['fat_g']),
            carbs: parseDouble(m['carbs_g']),
            fiber: parseDouble(m['fiber_g']),
            recommendation: m['recommendation_status'] ?? 'Tersimpan',
            reason: m['notes'] ?? '',
            compositionDetails: compositionDetails,
          );
        }).toList();

        // Fallback jika recent_meals kosong tapi pengguna memiliki riwayat makanan sebelumnya
        if (meals.isEmpty) {
          try {
            final logsUri = Uri.parse(ApiConstants.foodLogs).replace(queryParameters: queryParams);
            final logsResponse = await http.get(
              logsUri,
              headers: {
                'Authorization': 'Bearer $token',
                'Accept': 'application/json',
              },
            );
            if (logsResponse.statusCode == 200) {
              final logsData = jsonDecode(logsResponse.body);
              final List<dynamic> allLogsRaw = logsData['data'] ?? [];
              allLogsRaw.sort((a, b) {
                final aTime = DateTime.tryParse(a['meal_time']?.toString() ?? '') ?? DateTime(1970);
                final bTime = DateTime.tryParse(b['meal_time']?.toString() ?? '') ?? DateTime(1970);
                return bTime.compareTo(aTime);
              });
              meals = allLogsRaw.take(2).map((m) {
                final time = DateTime.parse(m['meal_time']).toLocal();
                final now = DateTime.now();
                final isToday = time.year == now.year && time.month == now.month && time.day == now.day;
                final isYesterday = time.year == now.year && time.month == now.month && time.day == now.subtract(const Duration(days: 1)).day;
                String displayTime;
                if (isToday) {
                  displayTime = 'Hari ini, ${DateFormat('HH:mm').format(time)} WIB';
                } else if (isYesterday) {
                  displayTime = 'Kemarin, ${DateFormat('HH:mm').format(time)} WIB';
                } else {
                  displayTime = '${DateFormat('d MMM', 'id').format(time)}, ${DateFormat('HH:mm').format(time)} WIB';
                }

                List<FoodCompositionItem> compositionDetails = [];
                if (m['composition_details'] != null && m['composition_details'] is List) {
                  compositionDetails = (m['composition_details'] as List)
                      .map((compItem) => FoodCompositionItem.fromJson(compItem as Map<String, dynamic>))
                      .toList();
                }

                return FoodHistoryItem(
                  id: m['id'].toString(),
                  name: m['food_name_detected'],
                  time: displayTime,
                  calories: parseInt(m['calories_kcal']),
                  imagePath: m['photo_url'] ?? 'assets/images/placeholder.png',
                  isSaved: true,
                  protein: parseDouble(m['protein_g']),
                  fat: parseDouble(m['fat_g']),
                  carbs: parseDouble(m['carbs_g']),
                  fiber: parseDouble(m['fiber_g']),
                  recommendation: m['recommendation_status'] ?? 'Tersimpan',
                  reason: m['notes'] ?? '',
                  compositionDetails: compositionDetails,
                );
              }).toList();
            }
          } catch (_) {}
        }

        AppLogger.info('DashboardNotifier', 'Recent meals processed', data: {
          'mealsCount': meals.length,
        });

        state = state.copyWith(
          currentCalories: currentCal,
          targetCalories: targetCal,
          caloryPercentage: (currentCal / targetCal).clamp(0, 1).toDouble(),
          proteinPercentage: (currentProtein / targetProtein).clamp(0, 1).toDouble(),
          carbsPercentage: (currentCarbs / targetCarbs).clamp(0, 1).toDouble(),
          fatPercentage: (currentFat / targetFat).clamp(0, 1).toDouble(),
          ironPercentage: (currentIron / targetIron).clamp(0, 1).toDouble(),
          calciumPercentage: (currentCalcium / targetCalcium).clamp(0, 1).toDouble(),
          recentMeals: meals,
          isLoading: false,
        );
        AppLogger.success('DashboardNotifier', 'Dashboard summary fetched successfully');
        AppLogger.state('DashboardNotifier', 'State updated', newState: {
          'currentCalories': currentCal,
          'targetCalories': targetCal,
          'mealsCount': meals.length,
        });
      } else {
        AppLogger.error('DashboardNotifier', 'Failed to fetch summary', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        state = state.copyWith(isLoading: false);
      }
    } catch (e, stackTrace) {
      AppLogger.error('DashboardNotifier', 'Error fetching dashboard summary', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
    }
  }

  void setActiveProfile(String profileName) {
    AppLogger.action('DashboardNotifier', 'Set active profile', data: {'profileName': profileName});
    if (state.activeProfileName == profileName) {
      AppLogger.info('DashboardNotifier', 'Profile already active, skipping');
      return;
    }
    state = state.copyWith(activeProfileName: profileName);
    AppLogger.state('DashboardNotifier', 'Active profile changed', newState: {'activeProfileName': profileName});
    fetchSummary();
  }

  Future<void> triggerDailySummaryNotification() async {
    AppLogger.section('TRIGGER DAILY NOTIFICATION');
    AppLogger.info('DashboardNotifier', 'Starting daily notification trigger');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      // Get Mother Summary
      final motherUri = Uri.parse('${ApiConstants.dashboardSummary}?target_type=MOTHER&target_id=${_profileState.motherId}');
      AppLogger.network('DashboardNotifier', 'GET mother summary for notification');
      
      final motherRes = await http.get(
        motherUri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      
      AppLogger.network('DashboardNotifier', 'Mother summary response', statusCode: motherRes.statusCode);
      
      String bodyText = "";
      if (motherRes.statusCode == 200) {
        final mData = jsonDecode(motherRes.body)['summary'];
        final motherCal = (mData['current_calories'] as num).toInt();
        bodyText += "Ibu: $motherCal / 2550 kkal. ";
        AppLogger.info('DashboardNotifier', 'Mother calories', data: {'calories': motherCal});
      }

      // Get Child Summary if exists
      if (_profileState.children.isNotEmpty) {
        AppLogger.info('DashboardNotifier', 'Fetching child summary', data: {
          'childrenCount': _profileState.children.length,
        });
        
        final child = _profileState.children.first;
        final childUri = Uri.parse('${ApiConstants.dashboardSummary}?target_type=CHILD&target_id=${child.id}');
        AppLogger.network('DashboardNotifier', 'GET child summary for notification', data: {
          'childName': child.name,
        });
        
        final childRes = await http.get(
          childUri,
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        );
        
        AppLogger.network('DashboardNotifier', 'Child summary response', statusCode: childRes.statusCode);
        
        if (childRes.statusCode == 200) {
          final cData = jsonDecode(childRes.body)['summary'];
          final childCal = (cData['current_calories'] as num).toInt();
          bodyText += "${child.name}: $childCal / 1400 kkal.";
          AppLogger.info('DashboardNotifier', 'Child calories', data: {
            'childName': child.name,
            'calories': childCal,
          });
        }
      }

      if (bodyText.isNotEmpty) {
        AppLogger.info('DashboardNotifier', 'Showing notification', data: {
          'body': bodyText,
        });
        
        await NotificationService.showNotification(
          id: 100,
          title: "Rekapan Gizi Gizilens Hari Ini",
          body: bodyText + " Tetap jaga asupan sehat ya!",
        );
        
        AppLogger.success('DashboardNotifier', 'Notification sent successfully');
      } else {
        AppLogger.warning('DashboardNotifier', 'No notification body, skipping');
      }
    } catch (e, stackTrace) {
      AppLogger.error('DashboardNotifier', 'Error triggering notification', error: e, stackTrace: stackTrace);
    }
  }
}

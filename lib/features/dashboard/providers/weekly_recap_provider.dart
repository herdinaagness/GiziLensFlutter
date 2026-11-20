import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../profile/providers/profile_provider.dart';

class ProfileRecapData {
  final String id;
  final String name;
  final String role;
  final double compliance;
  final Map<String, double> macros; // 'Karbo', 'Protein', 'Lemak'
  final String status;

  ProfileRecapData({
    required this.id,
    required this.name,
    required this.role,
    required this.compliance,
    required this.macros,
    required this.status,
  });
}

class WeeklyRecapState {
  final List<ProfileRecapData> recaps;
  final bool isLoading;
  final String weeklyTips;
  final bool isTipsLoading;

  WeeklyRecapState({
    required this.recaps, 
    this.isLoading = false,
    this.weeklyTips = '',
    this.isTipsLoading = false,
  });

  WeeklyRecapState copyWith({
    List<ProfileRecapData>? recaps, 
    bool? isLoading,
    String? weeklyTips,
    bool? isTipsLoading,
  }) {
    return WeeklyRecapState(
      recaps: recaps ?? this.recaps,
      isLoading: isLoading ?? this.isLoading,
      weeklyTips: weeklyTips ?? this.weeklyTips,
      isTipsLoading: isTipsLoading ?? this.isTipsLoading,
    );
  }
}

final weeklyRecapProvider = StateNotifierProvider<WeeklyRecapNotifier, WeeklyRecapState>((ref) {
  return WeeklyRecapNotifier(ref);
});

class WeeklyRecapNotifier extends StateNotifier<WeeklyRecapState> {
  final Ref _ref;

  WeeklyRecapNotifier(this._ref) : super(WeeklyRecapState(recaps: [], isLoading: true)) {
    AppLogger.info('WeeklyRecapNotifier', 'Initialized');
    fetchWeeklyRecaps();
    fetchWeeklyTips();
  }

  Future<void> fetchWeeklyRecaps() async {
    AppLogger.section('FETCH WEEKLY RECAPS');
    AppLogger.info('WeeklyRecapNotifier', 'Starting weekly recap fetch');
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('WeeklyRecapNotifier', 'State set to loading');
    
    try {
      final profileState = _ref.read(profileProvider);
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      final List<ProfileRecapData> newRecaps = [];

      // Calculate date range (7 days)
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 7));
      final startDate = DateFormat('yyyy-MM-dd').format(sevenDaysAgo);
      final endDate = DateFormat('yyyy-MM-dd').format(now);
      
      AppLogger.info('WeeklyRecapNotifier', 'Date range calculated', data: {
        'startDate': startDate,
        'endDate': endDate,
      });

      // 1. Fetch Mother Recap
      AppLogger.info('WeeklyRecapNotifier', 'Fetching mother recap', data: {
        'motherId': profileState.motherId,
        'motherName': profileState.motherName,
      });
      
      final motherRecap = await _fetchSingleProfileRecap(
        token: token,
        targetType: 'MOTHER',
        targetId: profileState.motherId,
        name: profileState.motherName,
        role: 'Ibu (${profileState.pregnancyStatusText})',
        startDate: startDate,
        endDate: endDate,
      );
      if (motherRecap != null) {
        newRecaps.add(motherRecap);
        AppLogger.success('WeeklyRecapNotifier', 'Mother recap fetched successfully');
      } else {
        AppLogger.warning('WeeklyRecapNotifier', 'Mother recap returned null');
      }

      // 2. Fetch Children Recaps
      AppLogger.info('WeeklyRecapNotifier', 'Fetching children recaps', data: {
        'childrenCount': profileState.children.length,
      });
      
      for (var child in profileState.children) {
        AppLogger.info('WeeklyRecapNotifier', 'Fetching child recap', data: {
          'childId': child.id,
          'childName': child.name,
        });
        
        final childRecap = await _fetchSingleProfileRecap(
          token: token,
          targetType: 'CHILD',
          targetId: child.id,
          name: child.name,
          role: 'Anak (${child.ageText})',
          startDate: startDate,
          endDate: endDate,
        );
        if (childRecap != null) {
          newRecaps.add(childRecap);
          AppLogger.success('WeeklyRecapNotifier', 'Child recap fetched', data: {'childName': child.name});
        } else {
          AppLogger.warning('WeeklyRecapNotifier', 'Child recap returned null', data: {'childName': child.name});
        }
      }

      state = state.copyWith(recaps: newRecaps, isLoading: false);
      AppLogger.success('WeeklyRecapNotifier', 'All recaps fetched successfully', data: {
        'totalRecaps': newRecaps.length,
      });
      AppLogger.state('WeeklyRecapNotifier', 'State updated with recaps', newState: {
        'recapsCount': newRecaps.length,
        'isLoading': false,
      });
    } catch (e, stackTrace) {
      AppLogger.error('WeeklyRecapNotifier', 'Error fetching weekly recaps', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
      AppLogger.state('WeeklyRecapNotifier', 'State set to error', newState: {'isLoading': false});
    }
  }

  Future<ProfileRecapData?> _fetchSingleProfileRecap({
    required String token,
    required String targetType,
    required String targetId,
    required String name,
    required String role,
    required String startDate,
    required String endDate,
  }) async {
    AppLogger.info('WeeklyRecapNotifier', 'Fetching single profile recap', data: {
      'targetType': targetType,
      'targetId': targetId,
      'name': name,
      'role': role,
    });
    
    if (targetId.isEmpty) {
      AppLogger.warning('WeeklyRecapNotifier', 'Target ID is empty, skipping');
      return null;
    }

    final queryParams = {
      'target_type': targetType,
      'target_id': targetId,
      'start_date': startDate,
      'end_date': endDate,
    };

    final uri = Uri.parse(ApiConstants.dashboardSummary).replace(queryParameters: queryParams);
    
    AppLogger.network('WeeklyRecapNotifier', 'GET ${ApiConstants.dashboardSummary}', data: queryParams);
    
    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    AppLogger.network('WeeklyRecapNotifier', 'Response received', statusCode: response.statusCode);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)['summary'];
      AppLogger.info('WeeklyRecapNotifier', 'Response data parsed', data: data);
      
      // Calculate average compliance over 7 days
      // Assuming target is per day, so weekly target is target * 7
      double targetCal = targetType == 'MOTHER' ? 2550 * 7 : 1400 * 7;
      double targetCarbs = targetType == 'MOTHER' ? 300 * 7 : 150 * 7;
      double targetProtein = targetType == 'MOTHER' ? 75 * 7 : 40 * 7;
      double targetFat = targetType == 'MOTHER' ? 60 * 7 : 35 * 7;

      double currentCal = (data['current_calories'] as num).toDouble();
      double currentCarbs = (data['carbs_g'] as num).toDouble();
      double currentProtein = (data['protein_g'] as num).toDouble();
      double currentFat = (data['fat_g'] as num).toDouble();

      double compliance = (currentCal / targetCal).clamp(0, 1);
      
      String status = 'Cukup';
      if (compliance > 0.8) status = 'Sangat Baik';
      else if (compliance > 0.5) status = 'Baik';
      else if (compliance < 0.3) status = 'Perlu Perhatian';

      AppLogger.success('WeeklyRecapNotifier', 'Profile recap calculated', data: {
        'name': name,
        'compliance': compliance,
        'status': status,
        'currentCal': currentCal,
        'targetCal': targetCal,
      });

      return ProfileRecapData(
        id: targetId,
        name: name,
        role: role,
        compliance: compliance,
        macros: {
          'Karbo': (currentCarbs / targetCarbs).clamp(0, 1),
          'Protein': (currentProtein / targetProtein).clamp(0, 1),
          'Lemak': (currentFat / targetFat).clamp(0, 1),
        },
        status: status,
      );
    } else {
      AppLogger.error('WeeklyRecapNotifier', 'Failed to fetch recap', data: {
        'statusCode': response.statusCode,
        'body': response.body,
      });
    }
    return null;
  }

  Future<void> fetchWeeklyTips() async {
    AppLogger.section('FETCH WEEKLY TIPS');
    AppLogger.info('WeeklyRecapNotifier', 'Starting weekly tips fetch');
    
    state = state.copyWith(isTipsLoading: true);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      
      if (token.isEmpty) {
        AppLogger.warning('WeeklyRecapNotifier', 'No token found, skipping tips fetch');
        state = state.copyWith(
          isTipsLoading: false,
          weeklyTips: 'Silakan login untuk melihat tips personal.',
        );
        return;
      }

      AppLogger.network('WeeklyRecapNotifier', 'GET ${ApiConstants.weeklyTips}');
      
      final response = await http.get(
        Uri.parse(ApiConstants.weeklyTips),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 90));

      AppLogger.network('WeeklyRecapNotifier', 'Tips response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final tips = data['tips'] ?? 'Tidak ada tips tersedia.';
        
        AppLogger.success('WeeklyRecapNotifier', 'Weekly tips fetched successfully', data: {
          'tipsLength': tips.length,
        });
        
        state = state.copyWith(
          weeklyTips: tips,
          isTipsLoading: false,
        );
      } else {
        AppLogger.error('WeeklyRecapNotifier', 'Failed to fetch tips', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        
        state = state.copyWith(
          weeklyTips: 'Gagal memuat tips. Silakan coba lagi.',
          isTipsLoading: false,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error('WeeklyRecapNotifier', 'Error fetching weekly tips', error: e, stackTrace: stackTrace);
      
      state = state.copyWith(
        weeklyTips: 'Terjadi kesalahan saat memuat tips. Silakan coba lagi.',
        isTipsLoading: false,
      );
    }
  }
}

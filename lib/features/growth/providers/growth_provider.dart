import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../profile/providers/profile_provider.dart';
import '../../profile/models/profile_state.dart';
import '../models/growth_state.dart';

final growthProvider = StateNotifierProvider<GrowthNotifier, GrowthState>((ref) {
  final profileState = ref.watch(profileProvider);
  return GrowthNotifier(ref, profileState);
});

class GrowthNotifier extends StateNotifier<GrowthState> {
  final Ref _ref;
  final ProfileState _profileState;

  GrowthNotifier(this._ref, this._profileState) : super(_initialState()) {
    AppLogger.info('GrowthNotifier', 'Initialized', data: {
      'motherId': _profileState.motherId,
    });
    if (_profileState.motherId.isNotEmpty) {
      _initDefaultProfile();
    }
  }

  void _initDefaultProfile() {
    AppLogger.action('GrowthNotifier', 'Initialize default profile');
    
    if (_profileState.motherId.isEmpty) {
      AppLogger.warning('GrowthNotifier', 'Mother ID is empty, skipping initialization');
      return;
    }

    // Default to Mother if no children, otherwise first child
    if (_profileState.children.isNotEmpty) {
      final child = _profileState.children.first;
      state = state.copyWith(
        selectedChildName: child.name,
        targetId: child.id,
        targetType: 'CHILD',
        childInfoText: '${child.name} · ${child.ageText}',
      );
      AppLogger.info('GrowthNotifier', 'Default profile set to first child', data: {
        'childName': child.name,
        'childId': child.id,
      });
    } else {
      state = state.copyWith(
        selectedChildName: 'Saya (Ibu)',
        targetId: _profileState.motherId,
        targetType: 'MOTHER',
        childInfoText: _profileState.motherName,
      );
      AppLogger.info('GrowthNotifier', 'Default profile set to mother', data: {
        'motherName': _profileState.motherName,
      });
    }
    
    AppLogger.state('GrowthNotifier', 'Default profile initialized', newState: {
      'selectedChildName': state.selectedChildName,
      'targetType': state.targetType,
    });
    
    // Use future delayed to avoid calling state update during build
    Future.delayed(Duration.zero, () => fetchGrowthRecords());
  }

  static GrowthState _initialState() {
    return GrowthState(
      selectedChildName: 'Loading...',
      targetId: '',
      targetType: 'MOTHER',
      growthStatusText: 'Memuat data...',
      childInfoText: '',
      tbUsiaSd: 0.0,
      bbUsiaSd: 0.0,
      bbTbSd: 0.0,
      lastUpdatedText: '-',
      activeChartTab: 'TB/Usia',
      measurements: [],
      isLoading: false,
    );
  }

  Future<void> fetchGrowthRecords() async {
    AppLogger.section('FETCH GROWTH RECORDS');
    AppLogger.info('GrowthNotifier', 'Starting growth records fetch', data: {
      'targetType': state.targetType,
      'targetId': state.targetId,
    });
    
    if (state.targetId.isEmpty) {
      AppLogger.warning('GrowthNotifier', 'Target ID is empty, skipping');
      return;
    }
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('GrowthNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      final url = '${ApiConstants.growthRecords}?target_type=${state.targetType}&target_id=${state.targetId}';
      AppLogger.network('GrowthNotifier', 'GET $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      AppLogger.network('GrowthNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body)['data'];
        AppLogger.info('GrowthNotifier', 'Response data parsed', data: {
          'recordsCount': data.length,
        });
        
        // Map data safely
        final measurements = data.map((m) {
          // Use tryParse to handle potential string/null from API
          double weight = double.tryParse(m['weight_kg']?.toString() ?? '0') ?? 0.0;
          double height = double.tryParse(m['height_cm']?.toString() ?? '0') ?? 0.0;
          
          return GrowthMeasurement(
            date: DateFormat('dd MMM yyyy', 'id').format(DateTime.parse(m['measured_at'])),
            weightKg: weight,
            heightCm: height,
            status: m['status'] ?? 'Normal',
          );
        }).toList();

        AppLogger.info('GrowthNotifier', 'Measurements mapped', data: {
          'measurementsCount': measurements.length,
        });

        // Sort by measured_at (raw data) newest first for display
        final List<dynamic> sortedRaw = List.from(data);
        sortedRaw.sort((a, b) => DateTime.parse(b['measured_at']).compareTo(DateTime.parse(a['measured_at'])));

        final latest = sortedRaw.isNotEmpty ? sortedRaw.first : null;
        double tbUsia = 0.0;
        double bbUsia = 0.0;
        double bbTb = 0.0;
        String status = 'Belum ada data';

        if (latest != null) {
          double lWeight = double.tryParse(latest['weight_kg']?.toString() ?? '0') ?? 0.0;
          double lHeight = double.tryParse(latest['height_cm']?.toString() ?? '0') ?? 0.0;

          if (state.targetType == 'MOTHER') {
             tbUsia = 0.5; 
             bbUsia = -0.2;
             bbTb = 0.1;
             status = 'Sehat';
          } else {
             bbUsia = (lWeight - 8.5) / 1.0; 
             tbUsia = (lHeight - 70.0) / 2.5; 
             bbTb = (lWeight / lHeight) * 10; 
             status = bbUsia.abs() < 2 ? 'Normal' : (bbUsia > 2 ? 'Berlebih' : 'Kurang');
          }
          
          AppLogger.info('GrowthNotifier', 'Growth status calculated', data: {
            'weight': lWeight,
            'height': lHeight,
            'bbUsia': bbUsia,
            'tbUsia': tbUsia,
            'status': status,
          });
        }

        // We want the measurements list in state to be ordered Newest First for the table
        final List<GrowthMeasurement> sortedMeasurements = sortedRaw.map((m) {
          return GrowthMeasurement(
            date: DateFormat('dd MMM yyyy', 'id').format(DateTime.parse(m['measured_at'])),
            weightKg: double.tryParse(m['weight_kg']?.toString() ?? '0') ?? 0.0,
            heightCm: double.tryParse(m['height_cm']?.toString() ?? '0') ?? 0.0,
            status: m['status'] ?? 'Normal',
          );
        }).toList();

        state = state.copyWith(
          measurements: sortedMeasurements,
          lastUpdatedText: sortedMeasurements.isNotEmpty ? sortedMeasurements.first.date : '-',
          growthStatusText: 'Pertumbuhan $status',
          tbUsiaSd: double.parse(tbUsia.toStringAsFixed(1)),
          bbUsiaSd: double.parse(bbUsia.toStringAsFixed(1)),
          bbTbSd: double.parse(bbTb.toStringAsFixed(1)),
          isLoading: false,
        );
        
        AppLogger.success('GrowthNotifier', 'Growth records fetched successfully');
        AppLogger.state('GrowthNotifier', 'State updated', newState: {
          'measurementsCount': sortedMeasurements.length,
          'status': status,
        });
      } else {
        AppLogger.error('GrowthNotifier', 'Growth API Error', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        state = state.copyWith(isLoading: false);
      }
    } catch (e, stackTrace) {
      AppLogger.error('GrowthNotifier', 'Error fetching growth records', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
    }
  }

  void setActiveChartTab(String tab) {
    AppLogger.action('GrowthNotifier', 'Set active chart tab', data: {'tab': tab});
    state = state.copyWith(activeChartTab: tab);
    AppLogger.state('GrowthNotifier', 'Chart tab changed', newState: {'activeChartTab': tab});
  }

  void setProfile(String name, String id, String type, String info) {
    AppLogger.action('GrowthNotifier', 'Set profile', data: {
      'name': name,
      'id': id,
      'type': type,
      'info': info,
    });
    state = state.copyWith(
      selectedChildName: name,
      targetId: id,
      targetType: type,
      childInfoText: info,
    );
    AppLogger.state('GrowthNotifier', 'Profile changed', newState: {
      'selectedChildName': name,
      'targetType': type,
    });
    fetchGrowthRecords();
  }

  Future<bool> addMeasurement(double weight, double height, String dateStr) async {
    AppLogger.section('ADD GROWTH MEASUREMENT');
    AppLogger.info('GrowthNotifier', 'Adding new measurement', data: {
      'weight': weight,
      'height': height,
      'date': dateStr,
      'targetType': state.targetType,
    });
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('GrowthNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      // Convert dd/MM/yyyy to yyyy-MM-dd
      final parts = dateStr.split('/');
      final formattedDate = "${parts[2]}-${parts[1]}-${parts[0]}";
      
      AppLogger.info('GrowthNotifier', 'Date formatted', data: {
        'original': dateStr,
        'formatted': formattedDate,
      });

      final requestBody = {
        'target_type': state.targetType,
        'target_id': state.targetId,
        'measured_at': formattedDate,
        'weight_kg': weight,
        'height_cm': height,
      };
      
      AppLogger.network('GrowthNotifier', 'POST ${ApiConstants.growthRecords}', data: requestBody);

      final response = await http.post(
        Uri.parse(ApiConstants.growthRecords),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('GrowthNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 201) {
        AppLogger.success('GrowthNotifier', 'Measurement added successfully');
        await fetchGrowthRecords();
        return true;
      } else {
        AppLogger.error('GrowthNotifier', 'Failed to add measurement', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
      state = state.copyWith(isLoading: false);
      return false;
    } catch (e, stackTrace) {
      AppLogger.error('GrowthNotifier', 'Error adding growth record', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
      return false;
    }
  }
}

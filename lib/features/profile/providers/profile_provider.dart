import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/pdf_service.dart';
import '../../../core/utils/app_logger.dart';
import '../models/profile_state.dart';

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier();
});

class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier() : super(_initialState()) {
    AppLogger.info('ProfileNotifier', 'Initialized');
    fetchProfile();
  }

  static ProfileState _initialState() {
    return ProfileState(
      motherId: '',
      motherName: 'Loading...',
      email: '',
      pregnancyStatusText: '',
      breastfeedingStatusText: '',
      motherAvatarPath: '', 
      children: [],
      motherBirthDate: null,
      motherStatus: '',
      motherAllergies: [],
      isDarkMode: false,
      hasNotifications: true,
      isLoading: true,
    );
  }

  Future<void> fetchProfile() async {
    AppLogger.section('FETCH PROFILE');
    AppLogger.info('ProfileNotifier', 'Starting profile fetch');
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('ProfileNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      AppLogger.network('ProfileNotifier', 'GET ${ApiConstants.profile}');
      
      final response = await http.get(
        Uri.parse(ApiConstants.profile),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      AppLogger.network('ProfileNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];
        AppLogger.info('ProfileNotifier', 'Response data parsed');
        
        final mother = data['mother_profile'];
        final List<dynamic> childrenData = data['children'];
        
        AppLogger.info('ProfileNotifier', 'Processing profile data', data: {
          'userName': data['name'],
          'email': data['email'],
          'childrenCount': childrenData.length,
        });

        final children = childrenData.map((c) {
          // Hitung usia secara kasar berdasarkan bulan
          final birthDate = DateTime.parse(c['birth_date']);
          final months = DateTime.now().difference(birthDate).inDays ~/ 30;
          String ageText = months >= 12 ? "${months ~/ 12} Tahun" : "$months Bulan";

          return ChildProfileInfo(
            id: c['id'].toString(),
            name: c['name'],
            ageText: ageText,
            allergiesText: (c['allergies'] as List).isEmpty ? 'Tidak ada alergi' : "Alergi: ${(c['allergies'] as List).join(', ')}",
            initial: c['name'].toString().substring(0, 1),
            gender: c['gender'] ?? 'L',
            birthDate: DateTime.parse(c['birth_date']),
            rawAllergies: List<String>.from(c['allergies'] ?? []),
          );
        }).toList();

        String statusRaw = mother != null ? (mother['status'] ?? 'Hamil') : 'Hamil';
        String statusLabel = statusRaw;
        
        // Pemetaan kode internal dari database ke label yang ramah pengguna
        switch (statusRaw.toUpperCase()) {
          case 'PREGNANT_T1': statusLabel = 'Hamil (Trimester 1)'; break;
          case 'PREGNANT_T2': statusLabel = 'Hamil (Trimester 2)'; break;
          case 'PREGNANT_T3': statusLabel = 'Hamil (Trimester 3)'; break;
          case 'BREASTFEEDING':
          case 'SEDANG MENYUSUI': statusLabel = 'Sedang Menyusui'; break;
          case 'NOT_PREGNANT':
          case 'TIDAK HAMIL':
          case 'TIDAK HAMIL/MENYUSUI': statusLabel = 'Tidak Hamil/Menyusui'; break;
          default: statusLabel = statusRaw;
        }

        AppLogger.info('ProfileNotifier', 'Profile status mapped', data: {
          'statusRaw': statusRaw,
          'statusLabel': statusLabel,
        });

        state = state.copyWith(
          motherId: mother != null ? (mother['id']?.toString() ?? data['id']?.toString() ?? '') : (data['id']?.toString() ?? ''),
          motherName: data['name'],
          email: data['email'],
          pregnancyStatusText: statusLabel,
          motherBirthDate: mother != null ? (mother['birth_date'] != null ? DateTime.parse(mother['birth_date']) : null) : null,
          motherStatus: statusRaw,
          motherAllergies: mother != null ? List<String>.from(mother['allergies'] ?? []) : [],
          children: children,
          isLoading: false,
        );
        
        AppLogger.success('ProfileNotifier', 'Profile fetched successfully');
        AppLogger.state('ProfileNotifier', 'State updated', newState: {
          'motherName': data['name'],
          'email': data['email'],
          'childrenCount': children.length,
        });
      } else {
        AppLogger.error('ProfileNotifier', 'Failed to fetch profile', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        state = state.copyWith(isLoading: false);
      }
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error fetching profile', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
    }
  }

  void toggleDarkMode(bool value) {
    AppLogger.action('ProfileNotifier', 'Toggle dark mode', data: {'value': value});
    state = state.copyWith(isDarkMode: value);
    AppLogger.state('ProfileNotifier', 'Dark mode changed', newState: {'isDarkMode': value});
  }

  Future<bool> updateMotherProfile({
    String? name,
    String? status,
    DateTime? birthDate,
    List<String>? allergies,
  }) async {
    AppLogger.section('UPDATE MOTHER PROFILE');
    AppLogger.info('ProfileNotifier', 'Starting mother profile update', data: {
      'status': status,
      'birthDate': birthDate?.toIso8601String().split('T')[0],
      'allergiesCount': allergies?.length ?? 0,
    });
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('ProfileNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      final requestBody = {
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        if (name != null && name.trim().isNotEmpty) 'full_name': name.trim(),
        'status': status,
        'birth_date': birthDate?.toIso8601String().split('T')[0],
        'allergies': allergies,
      };
      
      AppLogger.network('ProfileNotifier', 'PUT ${ApiConstants.profileMother}', data: requestBody);

      final response = await http.put(
        Uri.parse(ApiConstants.profileMother),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('ProfileNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        AppLogger.success('ProfileNotifier', 'Mother profile updated successfully');
        await fetchProfile();
        return true;
      } else {
        AppLogger.error('ProfileNotifier', 'Failed to update mother profile', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
      state = state.copyWith(isLoading: false);
      return false;
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error updating mother profile', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
      return false;
    }
  }

  Future<bool> addChild({
    required String name,
    required DateTime birthDate,
    required String gender,
    List<String>? allergies,
  }) async {
    AppLogger.section('ADD CHILD');
    AppLogger.info('ProfileNotifier', 'Adding new child', data: {
      'name': name,
      'birthDate': birthDate.toIso8601String().split('T')[0],
      'gender': gender,
      'allergiesCount': allergies?.length ?? 0,
    });
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      final requestBody = {
        'name': name.trim(),
        'birth_date': birthDate.toIso8601String().split('T')[0],
        'gender': gender,
        'allergies': allergies ?? [],
      };
      
      AppLogger.network('ProfileNotifier', 'POST ${ApiConstants.profileChild}', data: requestBody);

      final response = await http.post(
        Uri.parse(ApiConstants.profileChild),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('ProfileNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 201) {
        AppLogger.success('ProfileNotifier', 'Child added successfully');
        await fetchProfile();
        return true;
      } else {
        AppLogger.error('ProfileNotifier', 'Failed to add child', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
      return false;
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error adding child', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateChild({
    required String id,
    required String name,
    required DateTime birthDate,
    required String gender,
    List<String>? allergies,
  }) async {
    AppLogger.section('UPDATE CHILD');
    AppLogger.info('ProfileNotifier', 'Updating child', data: {
      'id': id,
      'name': name,
      'birthDate': birthDate.toIso8601String().split('T')[0],
      'gender': gender,
      'allergiesCount': allergies?.length ?? 0,
    });
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      final requestBody = {
        'name': name.trim(),
        'birth_date': birthDate.toIso8601String().split('T')[0],
        'gender': gender,
        'allergies': allergies ?? [],
      };
      
      AppLogger.network('ProfileNotifier', 'PUT ${ApiConstants.profileChild}/$id', data: requestBody);

      final response = await http.put(
        Uri.parse('${ApiConstants.profileChild}/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('ProfileNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        AppLogger.success('ProfileNotifier', 'Child updated successfully');
        await fetchProfile();
        return true;
      } else {
        AppLogger.error('ProfileNotifier', 'Failed to update child', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
      return false;
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error updating child', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> deleteChild(String id) async {
    AppLogger.section('DELETE CHILD');
    AppLogger.info('ProfileNotifier', 'Deleting child', data: {'id': id});
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      AppLogger.network('ProfileNotifier', 'DELETE ${ApiConstants.profileChild}/$id');

      final response = await http.delete(
        Uri.parse('${ApiConstants.profileChild}/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      AppLogger.network('ProfileNotifier', 'Response received', statusCode: response.statusCode);

      if (response.statusCode == 200) {
        AppLogger.success('ProfileNotifier', 'Child deleted successfully');
        await fetchProfile();
        return true;
      } else {
        AppLogger.error('ProfileNotifier', 'Failed to delete child', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
      return false;
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error deleting child', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> exportPdfReport({bool isFullDetail = false}) async {
    AppLogger.section('EXPORT PDF REPORT');
    AppLogger.info('ProfileNotifier', 'Starting PDF report export', data: {'isFullDetail': isFullDetail});
    
    state = state.copyWith(isLoading: true);
    AppLogger.state('ProfileNotifier', 'State set to loading');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});

      // 1. Fetch Mother Data (Logs & Growth)
      AppLogger.info('ProfileNotifier', 'Fetching mother data for PDF');
      final motherLogsRes = await http.get(
        Uri.parse('${ApiConstants.foodLogs}?target_type=MOTHER&target_id=${state.motherId}'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );
      
      final motherGrowthRes = await http.get(
        Uri.parse('${ApiConstants.growthRecords}?target_type=MOTHER&target_id=${state.motherId}'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );

      AppLogger.network('ProfileNotifier', 'Mother logs response', statusCode: motherLogsRes.statusCode);
      AppLogger.network('ProfileNotifier', 'Mother growth response', statusCode: motherGrowthRes.statusCode);
      
      List<Map<String, dynamic>> motherLogs = [];
      if (motherLogsRes.statusCode == 200) {
        final data = jsonDecode(motherLogsRes.body)['data'] as List;
        motherLogs = data.map((m) => {
          'date': DateFormat('dd/MM/yy HH:mm').format(DateTime.parse(m['meal_time'])),
          'name': m['food_name_detected'] ?? 'Makanan',
          'image_name': m['image_name'] ?? (m['photo_url'] != null ? m['photo_url'].toString().split('/').last : '-'),
          'photo_url': m['photo_url'],
          'user_notes': m['user_notes'] ?? m['user_note'] ?? '-',
          'notes': m['notes'] ?? 'Tidak ada catatan AI.',
          'status': m['recommendation_status'] ?? 'DIANJURKAN',
          'calories': double.tryParse(m['calories_kcal']?.toString() ?? '0') ?? 0.0,
          'protein': double.tryParse(m['protein_g']?.toString() ?? '0') ?? 0.0,
          'carbs': double.tryParse(m['carbs_g']?.toString() ?? '0') ?? 0.0,
          'fat': double.tryParse(m['fat_g']?.toString() ?? '0') ?? 0.0,
          'fiber': double.tryParse(m['fiber_g']?.toString() ?? '0') ?? 0.0,
          'iron': double.tryParse(m['iron_mg']?.toString() ?? '0') ?? 0.0,
          'calcium': double.tryParse(m['calcium_mg']?.toString() ?? '0') ?? 0.0,
          'water': double.tryParse(m['water_g']?.toString() ?? '0') ?? 0.0,
          'ash': double.tryParse(m['ash_g']?.toString() ?? '0') ?? 0.0,
          'phosphorus': double.tryParse(m['phosphorus_mg']?.toString() ?? '0') ?? 0.0,
          'sodium': double.tryParse(m['sodium_mg']?.toString() ?? '0') ?? 0.0,
          'potassium': double.tryParse(m['potassium_mg']?.toString() ?? '0') ?? 0.0,
          'copper': double.tryParse(m['copper_mg']?.toString() ?? '0') ?? 0.0,
          'zinc': double.tryParse(m['zinc_mg']?.toString() ?? '0') ?? 0.0,
          'vit_b1': double.tryParse(m['vit_b1_mg']?.toString() ?? '0') ?? 0.0,
          'bdd': double.tryParse(m['bdd_persen']?.toString() ?? ''),
          'composition': m['composition_details'] is List ? List<Map<String, dynamic>>.from(m['composition_details']) : [],
        }).toList();
      }

      List<Map<String, dynamic>> motherGrowth = [];
      if (motherGrowthRes.statusCode == 200) {
        final data = jsonDecode(motherGrowthRes.body)['data'] as List;
        motherGrowth = data.map((g) => {
          'date': DateFormat('dd/MM/yy').format(DateTime.parse(g['measured_at'])),
          'weight': double.tryParse(g['weight_kg']?.toString() ?? '0') ?? 0.0,
          'height': double.tryParse(g['height_cm']?.toString() ?? '0') ?? 0.0,
          'status': g['status'] ?? 'Normal',
        }).toList();
      }

      AppLogger.info('ProfileNotifier', 'Mother data fetched', data: {
        'logsCount': motherLogs.length,
        'growthCount': motherGrowth.length,
      });

      // 2. Fetch Children Data
      AppLogger.info('ProfileNotifier', 'Fetching children data for PDF', data: {
        'childrenCount': state.children.length,
      });
      
      List<Map<String, dynamic>> childrenData = [];
      for (var child in state.children) {
        AppLogger.info('ProfileNotifier', 'Fetching data for child', data: {'childName': child.name});
        // Logs
        final childLogsRes = await http.get(
          Uri.parse('${ApiConstants.foodLogs}?target_type=CHILD&target_id=${child.id}'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        );
        
        // Growth
        final childGrowthRes = await http.get(
          Uri.parse('${ApiConstants.growthRecords}?target_type=CHILD&target_id=${child.id}'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        );

        List<Map<String, dynamic>> cLogs = [];
        if (childLogsRes.statusCode == 200) {
          final data = jsonDecode(childLogsRes.body)['data'] as List;
          cLogs = data.map((m) => {
            'date': DateFormat('dd/MM/yy HH:mm').format(DateTime.parse(m['meal_time'])),
            'name': m['food_name_detected'] ?? 'Makanan',
            'image_name': m['image_name'] ?? (m['photo_url'] != null ? m['photo_url'].toString().split('/').last : '-'),
            'photo_url': m['photo_url'],
            'user_notes': m['user_notes'] ?? m['user_note'] ?? '-',
            'notes': m['notes'] ?? 'Tidak ada catatan AI.',
            'status': m['recommendation_status'] ?? 'DIANJURKAN',
            'calories': double.tryParse(m['calories_kcal']?.toString() ?? '0') ?? 0.0,
            'protein': double.tryParse(m['protein_g']?.toString() ?? '0') ?? 0.0,
            'carbs': double.tryParse(m['carbs_g']?.toString() ?? '0') ?? 0.0,
            'fat': double.tryParse(m['fat_g']?.toString() ?? '0') ?? 0.0,
            'fiber': double.tryParse(m['fiber_g']?.toString() ?? '0') ?? 0.0,
            'iron': double.tryParse(m['iron_mg']?.toString() ?? '0') ?? 0.0,
            'calcium': double.tryParse(m['calcium_mg']?.toString() ?? '0') ?? 0.0,
            'water': double.tryParse(m['water_g']?.toString() ?? '0') ?? 0.0,
            'ash': double.tryParse(m['ash_g']?.toString() ?? '0') ?? 0.0,
            'phosphorus': double.tryParse(m['phosphorus_mg']?.toString() ?? '0') ?? 0.0,
            'sodium': double.tryParse(m['sodium_mg']?.toString() ?? '0') ?? 0.0,
            'potassium': double.tryParse(m['potassium_mg']?.toString() ?? '0') ?? 0.0,
            'copper': double.tryParse(m['copper_mg']?.toString() ?? '0') ?? 0.0,
            'zinc': double.tryParse(m['zinc_mg']?.toString() ?? '0') ?? 0.0,
            'vit_b1': double.tryParse(m['vit_b1_mg']?.toString() ?? '0') ?? 0.0,
            'bdd': double.tryParse(m['bdd_persen']?.toString() ?? ''),
            'composition': m['composition_details'] is List ? List<Map<String, dynamic>>.from(m['composition_details']) : [],
          }).toList();
        }

        List<Map<String, dynamic>> cGrowth = [];
        if (childGrowthRes.statusCode == 200) {
          final data = jsonDecode(childGrowthRes.body)['data'] as List;
          cGrowth = data.map((g) => {
            'date': DateFormat('dd/MM/yy').format(DateTime.parse(g['measured_at'])),
            'weight': double.tryParse(g['weight_kg']?.toString() ?? '0') ?? 0.0,
            'height': double.tryParse(g['height_cm']?.toString() ?? '0') ?? 0.0,
            'status': g['status'] ?? 'Normal',
          }).toList();
        }

        AppLogger.info('ProfileNotifier', 'Child data fetched', data: {
          'childName': child.name,
          'logsCount': cLogs.length,
          'growthCount': cGrowth.length,
        });
        
        childrenData.add({
          'name': child.name,
          'ageText': child.ageText,
          'allergiesText': child.allergiesText,
          'logs': cLogs,
          'growth': cGrowth,
        });
      }

      state = state.copyWith(isLoading: false);
      
      // 3. Generate PDF
      AppLogger.info('ProfileNotifier', 'Generating PDF report');
      await PdfService.generateNutritionReport(
        motherName: state.motherName,
        motherCondition: state.pregnancyStatusText.isNotEmpty ? state.pregnancyStatusText : 'Hamil',
        motherAllergies: state.motherAllergies.isNotEmpty ? state.motherAllergies.join(', ') : 'Tidak Ada',
        motherLogs: motherLogs,
        motherGrowth: motherGrowth,
        childrenData: childrenData,
        isFullDetail: isFullDetail,
      );

      AppLogger.success('ProfileNotifier', 'PDF report generated successfully');

    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error exporting PDF', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> exportCsvReport() async {
    AppLogger.section('EXPORT CSV REPORT');
    AppLogger.info('ProfileNotifier', 'Starting CSV report export');
    
    state = state.copyWith(isLoading: true);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      // Try downloading the comprehensive 34-column CSV directly from backend
      try {
        final res = await http.get(
          Uri.parse(ApiConstants.foodLogsExportCsv),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'text/csv'},
        );
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          state = state.copyWith(isLoading: false);
          final fileName = 'gizilens_scan_summary_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
          await Printing.sharePdf(bytes: res.bodyBytes, filename: fileName);
          AppLogger.success('ProfileNotifier', 'Server CSV summary shared successfully');
          return;
        }
      } catch (netErr) {
        AppLogger.warning('ProfileNotifier', 'Could not fetch server CSV summary, using offline fallback', data: {'error': netErr.toString()});
      }

      // Offline fallback: Fetch Mother Logs
      final motherLogsRes = await http.get(
        Uri.parse('${ApiConstants.foodLogs}?target_type=MOTHER&target_id=${state.motherId}'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );

      List<Map<String, dynamic>> allLogs = [];

      final motherName = state.motherName;
      final motherCondition = state.pregnancyStatusText.isNotEmpty ? state.pregnancyStatusText : 'Hamil';
      final motherAllergies = state.motherAllergies.isNotEmpty ? state.motherAllergies.join(', ') : 'Tidak Ada';

      if (motherLogsRes.statusCode == 200) {
        final data = jsonDecode(motherLogsRes.body)['data'] as List;
        for (var m in data) {
          allLogs.add({
            'log': m,
            'subject_type': 'IBU',
            'subject_name': motherName,
            'condition': motherCondition,
            'allergies': motherAllergies,
          });
        }
      }

      // 2. Fetch Children Logs
      for (var child in state.children) {
        final childLogsRes = await http.get(
          Uri.parse('${ApiConstants.foodLogs}?target_type=CHILD&target_id=${child.id}'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        );
        if (childLogsRes.statusCode == 200) {
          final data = jsonDecode(childLogsRes.body)['data'] as List;
          for (var m in data) {
            allLogs.add({
              'log': m,
              'subject_type': 'ANAK',
              'subject_name': child.name,
              'condition': child.ageText,
              'allergies': child.rawAllergies.isNotEmpty ? child.rawAllergies.join(', ') : 'Tidak Ada',
            });
          }
        }
      }

      // 3. Build CSV String (with UTF-8 BOM for Excel)
      final StringBuffer buffer = StringBuffer();
      // UTF-8 BOM
      buffer.write('\uFEFF');

      // CSV Header
      buffer.writeln([
        'No',
        'Waktu Konsumsi',
        'Target Subjek',
        'Nama Subjek',
        'Kondisi Klinis',
        'Riwayat Alergi',
        'Nama File Citra',
        'Catatan Pengguna (User Note)',
        'Makanan Terdeteksi',
        'Status Rekomendasi AI',
        'Kalori (kkal)',
        'Protein (g)',
        'Lemak (g)',
        'Karbohidrat (g)',
        'Serat (g)',
        'Zat Besi (mg)',
        'Kalsium (mg)',
        'Rincian Komposisi TKPI & Skor RAG',
        'Skor RAG Rata-rata',
        'Alasan Rekomendasi AI',
        'URL Foto',
      ].map((e) => '"${e.replaceAll('"', '""')}"').join(','));

      int no = 1;
      for (var item in allLogs) {
        final m = item['log'];
        final composition = m['composition_details'] is List ? (m['composition_details'] as List) : [];
        final List<String> compStrings = [];
        final List<double> scores = [];

        for (var c in composition) {
          final det = c['detected_name'] ?? c['detected'] ?? '-';
          final mat = c['matched_name'] ?? c['matched'] ?? '-';
          final sc = c['rag_score'] ?? c['score'];
          final wt = c['weight_grams'] ?? c['berat'] ?? 0;
          final cal = c['calories_kcal'] ?? c['kalori'] ?? 0;

          if (sc != null) {
            final parsedSc = double.tryParse(sc.toString());
            if (parsedSc != null) scores.add(parsedSc);
          }
          final scStr = sc != null ? 'Skor: $sc' : 'Skor: -';
          compStrings.add('$det -> $mat ($scStr, ${wt}g, ${cal} kkal)');
        }

        final avgScore = scores.isNotEmpty ? (scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(3) : '-';
        final imageName = m['image_name'] ?? (m['photo_url'] != null ? m['photo_url'].toString().split('/').last : '-');
        final userNotes = m['user_notes'] ?? m['user_note'] ?? '-';

        buffer.writeln([
          no.toString(),
          m['meal_time'] != null ? DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.parse(m['meal_time'])) : '-',
          item['subject_type'],
          item['subject_name'],
          item['condition'],
          item['allergies'],
          imageName,
          userNotes,
          m['food_name_detected'] ?? '-',
          m['recommendation_status'] ?? '-',
          m['calories_kcal']?.toString() ?? '0',
          m['protein_g']?.toString() ?? '0',
          m['fat_g']?.toString() ?? '0',
          m['carbs_g']?.toString() ?? '0',
          m['fiber_g']?.toString() ?? '0',
          m['iron_mg']?.toString() ?? '0',
          m['calcium_mg']?.toString() ?? '0',
          compStrings.join('; '),
          avgScore,
          m['notes'] ?? '-',
          m['photo_url'] ?? '-',
        ].map((e) => '"${e.toString().replaceAll('"', '""')}"').join(','));

        no++;
      }

      state = state.copyWith(isLoading: false);

      final csvBytes = Uint8List.fromList(utf8.encode(buffer.toString()));
      final fileName = 'Laporan_Evaluasi_TFKI_Gizilens_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
      
      await Printing.sharePdf(bytes: csvBytes, filename: fileName);
      AppLogger.success('ProfileNotifier', 'CSV report shared successfully');
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error exporting CSV', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> exportFullRagAuditCsv() async {
    AppLogger.section('EXPORT FULL RAG AUDIT CSV');
    AppLogger.info('ProfileNotifier', 'Starting Full RAG Audit CSV export');
    
    state = state.copyWith(isLoading: true);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.get(
        Uri.parse(ApiConstants.ragAuditExportCsv),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'text/csv',
        },
      );

      state = state.copyWith(isLoading: false);

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final csvBytes = response.bodyBytes;
        final fileName = 'gizilens_rag_audit_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
        await Printing.sharePdf(bytes: csvBytes, filename: fileName);
        AppLogger.success('ProfileNotifier', 'Full RAG Audit CSV shared successfully');
      } else {
        AppLogger.error('ProfileNotifier', 'Server error exporting full RAG audit CSV', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
    } catch (e, stackTrace) {
      AppLogger.error('ProfileNotifier', 'Error exporting full RAG audit CSV', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false);
    }
  }
}

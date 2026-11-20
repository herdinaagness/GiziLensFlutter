import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:collection/collection.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../profile/providers/profile_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../history/providers/history_provider.dart';
import '../models/scan_request_model.dart';
import '../models/scan_response_model.dart';

final scanProvider = StateNotifierProvider<ScanNotifier, ScanRequestModel>((ref) {
  return ScanNotifier(ref);
});

class ScanNotifier extends StateNotifier<ScanRequestModel> {
  final Ref _ref;

  ScanNotifier(this._ref) : super(ScanRequestModel()) {
    AppLogger.info('ScanNotifier', 'Initialized');
  }
  final ImagePicker _picker = ImagePicker();

  void setTargetProfile(String profile) {
    AppLogger.action('ScanNotifier', 'Set target profile', data: {'profile': profile});
    state = state.copyWith(targetProfileName: profile);
    AppLogger.state('ScanNotifier', 'Target profile changed', newState: {'targetProfileName': state.targetProfileName});
  }

  Future<void> pickImage(ImageSource source) async {
    AppLogger.action('ScanNotifier', 'Pick image', data: {'source': source.toString()});
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 80,
      );
      if (image != null) {
        final imageName = image.name.isNotEmpty ? image.name : image.path.split(Platform.pathSeparator).last;
        AppLogger.success('ScanNotifier', 'Image picked successfully', data: {
          'path': image.path,
          'name': imageName,
          'size': await image.length(),
        });
        state = state.copyWith(imagePath: image.path, imageName: imageName);
        AppLogger.state('ScanNotifier', 'Image path updated', newState: {'imagePath': state.imagePath, 'imageName': state.imageName});
      } else {
        AppLogger.warning('ScanNotifier', 'No image selected');
      }
    } catch (e, stackTrace) {
      AppLogger.error('ScanNotifier', 'Error picking image', error: e, stackTrace: stackTrace);
    }
  }

  void removeImage() {
    AppLogger.action('ScanNotifier', 'Remove image');
    state = state.copyWith(imagePath: '', imageName: '');
    AppLogger.state('ScanNotifier', 'Image removed', newState: {'imagePath': '', 'imageName': ''});
  }

  void setNotes(String notes) {
    AppLogger.action('ScanNotifier', 'Set notes', data: {'notes': notes});
    state = state.copyWith(notes: notes);
  }

  void setDescription(String description) {
    AppLogger.action('ScanNotifier', 'Set description', data: {'description': description});
    state = state.copyWith(description: description);
  }

  ({String targetType, String targetId}) _resolveTarget() {
    AppLogger.info('ScanNotifier', 'Resolving target profile');
    final profileState = _ref.read(profileProvider);
    String targetType = 'MOTHER';
    String targetId = profileState.motherId;

    if (state.targetProfileName != 'Saya') {
      final child = profileState.children.firstWhereOrNull(
        (c) => c.name == state.targetProfileName,
      );
      if (child != null) {
        targetType = 'CHILD';
        targetId = child.id;
        AppLogger.info('ScanNotifier', 'Target resolved to CHILD', data: {
          'childName': child.name,
          'childId': child.id,
        });
      }
    } else {
      AppLogger.info('ScanNotifier', 'Target resolved to MOTHER', data: {
        'motherId': targetId,
      });
    }
    
    return (targetType: targetType, targetId: targetId);
  }

  ScanResponseModel? _parseResponse(Map<String, dynamic> data, String targetType) {
    AppLogger.info('ScanNotifier', 'Parsing scan response', data: data);
    
    final caloriesVal = double.tryParse(data['calories_kcal']?.toString() ?? '0') ?? 0.0;
    final proteinVal = double.tryParse(data['protein_g']?.toString() ?? '0') ?? 0.0;
    final carbsVal = double.tryParse(data['carbs_g']?.toString() ?? '0') ?? 0.0;
    final fatVal = double.tryParse(data['fat_g']?.toString() ?? '0') ?? 0.0;
    final fiberVal = double.tryParse(data['fiber_g']?.toString() ?? '0') ?? 0.0;
    final ironVal = double.tryParse(data['iron_mg']?.toString() ?? '0') ?? 0.0;
    final calciumVal = double.tryParse(data['calcium_mg']?.toString() ?? '0') ?? 0.0;
    final waterVal = double.tryParse(data['water_g']?.toString() ?? '0') ?? 0.0;
    final ashVal = double.tryParse(data['ash_g']?.toString() ?? '0') ?? 0.0;
    final phosphorusVal = double.tryParse(data['phosphorus_mg']?.toString() ?? '0') ?? 0.0;
    final sodiumVal = double.tryParse(data['sodium_mg']?.toString() ?? '0') ?? 0.0;
    final potassiumVal = double.tryParse(data['potassium_mg']?.toString() ?? '0') ?? 0.0;
    final copperVal = double.tryParse(data['copper_mg']?.toString() ?? '0') ?? 0.0;
    final zincVal = double.tryParse(data['zinc_mg']?.toString() ?? '0') ?? 0.0;
    final vitB1Val = double.tryParse(data['vit_b1_mg']?.toString() ?? '0') ?? 0.0;
    final bddVal = data['bdd_persen'] != null ? double.tryParse(data['bdd_persen'].toString()) : null;

    int targetCal = targetType == 'MOTHER' ? 2550 : 1400;
    int targetProtein = targetType == 'MOTHER' ? 75 : 40;
    int targetCarbs = targetType == 'MOTHER' ? 300 : 150;
    int targetFat = targetType == 'MOTHER' ? 60 : 35;

    AppLogger.info('ScanNotifier', 'Nutrition values parsed', data: {
      'calories': caloriesVal,
      'protein': proteinVal,
      'carbs': carbsVal,
      'fat': fatVal,
      'targetType': targetType,
    });

    // Parse composition details
    List<FoodCompositionItem> compositionDetails = [];
    if (data['composition_details'] != null && data['composition_details'] is List) {
      compositionDetails = (data['composition_details'] as List)
          .map((item) => FoodCompositionItem.fromJson(item as Map<String, dynamic>))
          .toList();
      AppLogger.info('ScanNotifier', 'Composition details parsed', data: {
        'count': compositionDetails.length,
      });
    }

    final imageName = data['image_name'] ?? state.imageName ?? (state.imagePath != null && state.imagePath!.isNotEmpty ? state.imagePath!.split(Platform.pathSeparator).last : null);
    final userNote = data['user_notes'] ?? (state.notes.isNotEmpty ? state.notes : (state.description.isNotEmpty ? state.description : null));

    return ScanResponseModel(
      foodName: data['food_name_detected'] ?? 'Makanan',
      portionDesc: '1 Porsi',
      suggestionNote: data['notes'] ?? '',
      recommendationStatus: data['recommendation_status'] ?? 'MODERATE',
      reasoning: data['notes'] ?? '',
      photoUrl: data['photo_url'],
      imageName: imageName,
      userNote: userNote,
      scanUuid: data['scan_uuid']?.toString(),
      scanTotalLatencyMs: data['scan_total_latency_ms'] != null ? int.tryParse(data['scan_total_latency_ms'].toString()) : null,
      calories: caloriesVal,
      caloriesAkg: ((caloriesVal / targetCal) * 100).round(),
      protein: proteinVal,
      proteinAkg: ((proteinVal / targetProtein) * 100).round(),
      carbs: carbsVal,
      carbsAkg: ((carbsVal / targetCarbs) * 100).round(),
      fat: fatVal,
      fatAkg: ((fatVal / targetFat) * 100).round(),
      water: waterVal,
      fiber: fiberVal,
      iron: ironVal,
      calcium: calciumVal,
      phosphorus: phosphorusVal,
      sodium: sodiumVal,
      potassium: potassiumVal,
      copper: copperVal,
      zinc: zincVal,
      vitB1: vitB1Val,
      ash: ashVal,
      bdd: bddVal,
      micronutrients: {
        'Zat Besi': ironVal,
        'Kalsium': calciumVal,
        'Fosfor': phosphorusVal,
        'Natrium': sodiumVal,
        'Kalium': potassiumVal,
        'Seng': zincVal,
        'Tembaga': copperVal,
        'Vitamin B1': vitB1Val,
        'Serat': fiberVal,
        'Air': waterVal,
        'Abu': ashVal,
      },
      compositionDetails: compositionDetails,
    );
  }

  Future<ScanResponseModel?> analyzeFood({
    Function(String step, double progress, String message)? onProgress,
  }) async {
    AppLogger.section('ANALYZE FOOD WITH IMAGE');
    AppLogger.info('ScanNotifier', 'Starting food analysis with image');
    
    if (state.imagePath == null || state.imagePath!.isEmpty) {
      AppLogger.warning('ScanNotifier', 'No image path provided');
      return null;
    }

    AppLogger.info('ScanNotifier', 'Image path validated', data: {'imagePath': state.imagePath});

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});
      
      final target = _resolveTarget();

      if (target.targetId.isEmpty) {
        AppLogger.error('ScanNotifier', 'Target ID is empty');
        return null;
      }

      // Progress: Start
      onProgress?.call('extract', 0.0, 'Memulai analisis...');

      AppLogger.network('ScanNotifier', 'POST ${ApiConstants.scan} (multipart)', data: {
        'target_type': target.targetType,
        'target_id': target.targetId,
        'notes': state.notes,
        'hasImage': true,
      });

      var request = http.MultipartRequest('POST', Uri.parse(ApiConstants.scan));
      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
      request.fields['target_type'] = target.targetType;
      request.fields['target_id'] = target.targetId;
      request.fields['notes'] = state.notes;
      request.fields['user_notes'] = state.notes;
      if (state.imageName != null && state.imageName!.isNotEmpty) {
        request.fields['image_name'] = state.imageName!;
      } else if (state.imagePath != null && state.imagePath!.isNotEmpty) {
        request.fields['image_name'] = state.imagePath!.split(Platform.pathSeparator).last;
      }
      request.files.add(await http.MultipartFile.fromPath('image', state.imagePath!));

      AppLogger.info('ScanNotifier', 'Sending multipart request...', data: {
        'imageName': request.fields['image_name'],
        'userNotes': request.fields['user_notes'],
      });
      
      // Progress: Uploading
      onProgress?.call('extract', 0.15, 'Mengekstraksi elemen visual makanan...');
      
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      AppLogger.network('ScanNotifier', 'Scan response received', statusCode: response.statusCode);

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        AppLogger.success('ScanNotifier', 'Food analysis successful', data: responseData);
        
        // Auto-save scanned photo copy to device gallery under album "Gizilens"
        if (state.imagePath != null && state.imagePath!.isNotEmpty) {
          _savePhotoToGalleryAlbum(state.imagePath!);
        }

        onProgress?.call('result', 1.0, 'Analisis Selesai!');
        
        final data = responseData['data'];
        return _parseResponse(data, target.targetType);
      } else if (response.statusCode == 429) {
        // API key limit
        final responseData = jsonDecode(response.body);
        AppLogger.error('ScanNotifier', 'API Key Limit', data: responseData);
        
        // Show error message about API limit
        throw Exception(responseData['error'] ?? 'Semua API Key Gemini sedang limit. Silakan coba beberapa saat lagi.');
      } else if (response.statusCode == 400) {
        final responseData = jsonDecode(response.body);
        if (responseData['error'] == 'not_food') {
           throw Exception('not_food|${responseData['message']}');
        }
        throw Exception(responseData['error'] ?? 'Terjadi kesalahan.');
      } else {
        AppLogger.error('ScanNotifier', 'API Error', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        return null;
      }
    } catch (e, stackTrace) {
      AppLogger.error('ScanNotifier', 'Scan Request Error', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<ScanResponseModel?> analyzeFoodByText({
    Function(String step, double progress, String message)? onProgress,
  }) async {
    AppLogger.section('ANALYZE FOOD BY TEXT');
    AppLogger.info('ScanNotifier', 'Starting food analysis by text');
    
    if (state.description.isEmpty) {
      AppLogger.warning('ScanNotifier', 'No description provided');
      return null;
    }

    AppLogger.info('ScanNotifier', 'Description validated', data: {'description': state.description});

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});
      
      final target = _resolveTarget();

      if (target.targetId.isEmpty) {
        AppLogger.error('ScanNotifier', 'Target ID is empty');
        return null;
      }

      // Progress: Start
      onProgress?.call('extract', 0.0, 'Memulai analisis...');

      final requestBody = {
        'target_type': target.targetType,
        'target_id': target.targetId,
        'description': state.description,
        'notes': state.notes,
        'user_notes': state.notes.isNotEmpty ? state.notes : state.description,
        'image_name': 'Input Manual (Teks)',
      };

      AppLogger.network('ScanNotifier', 'POST ${ApiConstants.scan}', data: requestBody);

      onProgress?.call('extract', 0.2, 'Mengekstraksi makanan dari deskripsi...');

      final response = await http.post(
        Uri.parse(ApiConstants.scan),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('ScanNotifier', 'Text scan response received', statusCode: response.statusCode);

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        AppLogger.success('ScanNotifier', 'Text analysis successful', data: responseData);
        
        onProgress?.call('result', 1.0, 'Analisis Selesai!');
        
        final data = responseData['data'];
        return _parseResponse(data, target.targetType);
      } else if (response.statusCode == 429) {
        // API key limit
        final responseData = jsonDecode(response.body);
        AppLogger.error('ScanNotifier', 'API Key Limit', data: responseData);
        
        throw Exception(responseData['error'] ?? 'Semua API Key Gemini sedang limit. Silakan coba beberapa saat lagi.');
      } else if (response.statusCode == 400) {
        final responseData = jsonDecode(response.body);
        if (responseData['error'] == 'not_food') {
           throw Exception('not_food|${responseData['message']}');
        }
        throw Exception(responseData['error'] ?? 'Terjadi kesalahan.');
      } else {
        AppLogger.error('ScanNotifier', 'API Error', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
        return null;
      }
    } catch (e, stackTrace) {
      AppLogger.error('ScanNotifier', 'Text Scan Request Error', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> saveToHistory(ScanResponseModel result) async {
    AppLogger.section('SAVE TO HISTORY');
    AppLogger.info('ScanNotifier', 'Saving scan result to history', data: {
      'foodName': result.foodName,
      'calories': result.calories,
    });
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      AppLogger.database('READ', 'SharedPreferences', data: {'key': 'token', 'hasToken': token.isNotEmpty});
      
      final target = _resolveTarget();

      if (target.targetId.isEmpty) {
        AppLogger.error('ScanNotifier', 'Target ID is empty, cannot save');
        return;
      }

      final requestBody = {
        'target_type': target.targetType,
        'target_id': target.targetId,
        'meal_time': DateTime.now().toIso8601String(),
        'scan_uuid': result.scanUuid,
        'photo_url': result.photoUrl,
        'image_name': result.imageName,
        'user_notes': result.userNote,
        'food_name_detected': result.foodName,
        'notes': result.reasoning,
        'recommendation_status': result.recommendationStatus,
        'calories_kcal': result.calories,
        'protein_g': result.protein,
        'fat_g': result.fat,
        'carbs_g': result.carbs,
        'fiber_g': result.fiber,
        'iron_mg': result.iron,
        'calcium_mg': result.calcium,
        'water_g': result.water,
        'ash_g': result.ash,
        'phosphorus_mg': result.phosphorus,
        'sodium_mg': result.sodium,
        'potassium_mg': result.potassium,
        'copper_mg': result.copper,
        'zinc_mg': result.zinc,
        'vit_b1_mg': result.vitB1,
        'bdd_persen': result.bdd,
        if (result.scanTotalLatencyMs != null) 'scan_total_latency_ms': result.scanTotalLatencyMs,
        'composition_details': result.compositionDetails.map((item) => item.toJson()).toList(),
      };

      AppLogger.network('ScanNotifier', 'POST ${ApiConstants.foodLogs}', data: requestBody);

      final response = await http.post(
        Uri.parse(ApiConstants.foodLogs),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('ScanNotifier', 'Save history response', statusCode: response.statusCode);

      if (response.statusCode == 201) {
        AppLogger.success('ScanNotifier', 'Food log saved successfully');
        AppLogger.info('ScanNotifier', 'Refreshing dashboard and history');
        _ref.read(dashboardProvider.notifier).fetchSummary();
        _ref.read(historyProvider.notifier).fetchHistory();
        AppLogger.success('ScanNotifier', 'Dashboard and history refresh triggered');
      } else {
        AppLogger.error('ScanNotifier', 'Failed to save food log', data: {
          'statusCode': response.statusCode,
          'body': response.body,
        });
      }
    } catch (e, stackTrace) {
      AppLogger.error('ScanNotifier', 'Error saving food log', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> _savePhotoToGalleryAlbum(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) return;

      final filename = 'Gizilens_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final dirs = [
        Directory('/storage/emulated/0/Pictures/Gizilens'),
        Directory('/storage/emulated/0/DCIM/Gizilens'),
      ];

      for (var dir in dirs) {
        try {
          if (!await dir.exists()) {
            await dir.create(recursive: true);
          }
          final savePath = '${dir.path}/$filename';
          await file.copy(savePath);
          AppLogger.success('ScanNotifier', 'Saved scanned photo to gallery album: $savePath');
          return;
        } catch (e) {
          AppLogger.warning('ScanNotifier', 'Could not save to ${dir.path}: $e');
        }
      }
    } catch (e) {
      AppLogger.warning('ScanNotifier', 'Error copying photo to Gizilens album', data: {'error': e.toString()});
    }
  }
}

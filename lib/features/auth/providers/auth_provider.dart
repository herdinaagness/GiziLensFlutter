import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../models/register_form_state.dart';
import '../../profile/providers/profile_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../history/providers/history_provider.dart';
import '../../growth/providers/growth_provider.dart';
import '../../chatbot/providers/chatbot_provider.dart';
import '../../scan/providers/scan_provider.dart';
import '../../main/views/main_wrapper_screen.dart';

// Provider untuk mengelola form registrasi bertahap
final registerFormProvider = StateNotifierProvider<RegisterFormNotifier, RegisterFormState>((ref) {
  return RegisterFormNotifier();
});

class RegisterFormNotifier extends StateNotifier<RegisterFormState> {
  RegisterFormNotifier() : super(RegisterFormState(children: [ChildProfile()])) {
    AppLogger.info('RegisterFormNotifier', 'Initialized with default child profile');
  }

  void updateStep1({String? fullName, String? email, String? password}) {
    AppLogger.action('RegisterFormNotifier', 'Update Step 1', data: {
      'fullName': fullName,
      'email': email,
      'hasPassword': password != null && password.isNotEmpty,
    });
    state = state.copyWith(
      fullName: fullName,
      email: email,
      password: password,
    );
    AppLogger.state('RegisterFormNotifier', 'Step 1 updated', newState: {
      'fullName': state.fullName,
      'email': state.email,
    });
  }

  void updateStep2({
    String? pregnancyStatus,
    String? trimester,
    String? hpl,
    String? motherDob,
    List<String>? motherAllergies,
  }) {
    AppLogger.action('RegisterFormNotifier', 'Update Step 2', data: {
      'pregnancyStatus': pregnancyStatus,
      'trimester': trimester,
      'hpl': hpl,
      'motherDob': motherDob,
      'motherAllergies': motherAllergies,
    });
    state = state.copyWith(
      pregnancyStatus: pregnancyStatus,
      trimester: trimester,
      hpl: hpl,
      motherDob: motherDob,
      motherAllergies: motherAllergies,
    );
    AppLogger.state('RegisterFormNotifier', 'Step 2 updated', newState: {
      'pregnancyStatus': state.pregnancyStatus,
      'trimester': state.trimester,
    });
  }

  void updateChild(int index, ChildProfile child) {
    AppLogger.action('RegisterFormNotifier', 'Update child at index $index', data: {
      'childName': child.name,
      'childGender': child.gender,
      'childDob': child.dob,
    });
    final newChildren = List<ChildProfile>.from(state.children);
    if (index >= 0 && index < newChildren.length) {
      newChildren[index] = child;
      state = state.copyWith(children: newChildren);
      AppLogger.success('RegisterFormNotifier', 'Child updated at index $index');
    } else {
      AppLogger.warning('RegisterFormNotifier', 'Invalid child index: $index');
    }
  }

  void addChild() {
    AppLogger.action('RegisterFormNotifier', 'Add new child');
    final newChildren = List<ChildProfile>.from(state.children)..add(ChildProfile());
    state = state.copyWith(children: newChildren);
    AppLogger.success('RegisterFormNotifier', 'Child added, total children: ${newChildren.length}');
  }

  void removeChild(int index) {
    AppLogger.action('RegisterFormNotifier', 'Remove child at index $index');
    final newChildren = List<ChildProfile>.from(state.children);
    if (newChildren.length > 1 && index >= 0 && index < newChildren.length) {
      newChildren.removeAt(index);
      state = state.copyWith(children: newChildren);
      AppLogger.success('RegisterFormNotifier', 'Child removed, remaining children: ${newChildren.length}');
    } else {
      AppLogger.warning('RegisterFormNotifier', 'Cannot remove child: length=${newChildren.length}, index=$index');
    }
  }

  Future<Map<String, dynamic>> submitRegister() async {
    AppLogger.section('REGISTER SUBMISSION');
    AppLogger.info('RegisterFormNotifier', 'Starting registration process', data: {
      'email': state.email,
      'name': state.fullName,
      'pregnancyStatus': state.pregnancyStatus,
      'childrenCount': state.children.length,
    });
    
    try {
      final requestBody = {
        'name': state.fullName,
        'email': state.email,
        'password': state.password,
        'pregnancy_status': state.pregnancyStatus,
        'trimester': state.trimester,
        'hpl': state.hpl.isNotEmpty ? "${state.hpl.split('/')[2]}-${state.hpl.split('/')[0]}-${state.hpl.split('/')[1]}" : null,
        'mother_dob': state.motherDob.isNotEmpty ? "${state.motherDob.split('/')[2]}-${state.motherDob.split('/')[0]}-${state.motherDob.split('/')[1]}" : null,
        'mother_allergies': state.motherAllergies,
        'children': state.children.map((c) => {
          'name': c.name,
          'birth_date': c.dob.isNotEmpty ? "${c.dob.split('/')[2]}-${c.dob.split('/')[0]}-${c.dob.split('/')[1]}" : null,
          'gender': c.gender == 'Laki-laki' ? 'L' : 'P',
          'allergies': c.allergies,
        }).toList(),
      };
      
      AppLogger.network('RegisterFormNotifier', 'POST ${ApiConstants.register}', data: {
        ...requestBody,
        'password': '***HIDDEN***',
      });
      
      final response = await http.post(
        Uri.parse(ApiConstants.register),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('RegisterFormNotifier', 'Register response received', statusCode: response.statusCode);
      
      final data = jsonDecode(response.body);
      AppLogger.info('RegisterFormNotifier', 'Response data parsed', data: data);
      
      if (response.statusCode == 201) {
        AppLogger.success('RegisterFormNotifier', 'Registration successful', data: {
          'requires_activation': data['requires_activation'],
          'email': state.email,
        });
        return {
          'success': true,
          'requires_activation': data['requires_activation'] ?? false,
          'email': state.email,
        };
      } else {
        AppLogger.warning('RegisterFormNotifier', 'Registration failed', data: {
          'statusCode': response.statusCode,
          'message': data['message'],
          'errors': data['errors'],
        });
        return {
          'success': false,
          'message': data['message'] ?? 'Registrasi gagal',
          'errors': data['errors']
        };
      }
    } catch (e, stackTrace) {
      AppLogger.error('RegisterFormNotifier', 'Registration error', error: e, stackTrace: stackTrace);
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }
}

// Provider untuk mengelola login dan status autentikasi umum
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<String?>>((ref) {
  return AuthNotifier(ref);
});

class AuthNotifier extends StateNotifier<AsyncValue<String?> > {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AsyncValue.data(null)) {
    AppLogger.info('AuthNotifier', 'Initialized');
  }

  /// Membersihkan seluruh state user lama dari Riverpod memory
  void clearAllUserData() {
    AppLogger.info('AuthNotifier', 'Clearing and invalidating all user session data');
    _ref.invalidate(profileProvider);
    _ref.invalidate(dashboardProvider);
    _ref.invalidate(historyProvider);
    _ref.invalidate(growthProvider);
    _ref.invalidate(chatbotProvider);
    _ref.invalidate(scanProvider);
    try {
      _ref.read(bottomNavIndexProvider.notifier).state = 0;
    } catch (_) {}
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    AppLogger.section('LOGIN ATTEMPT');
    AppLogger.info('AuthNotifier', 'Starting login process', data: {'email': email});
    
    state = const AsyncValue.loading();
    AppLogger.state('AuthNotifier', 'State changed to loading');
    
    try {
      final requestBody = {
        'email': email,
        'password': password,
      };
      
      AppLogger.network('AuthNotifier', 'POST ${ApiConstants.login}', data: {
        'email': email,
        'password': '***HIDDEN***',
      });
      
      final response = await http.post(
        Uri.parse(ApiConstants.login),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      AppLogger.network('AuthNotifier', 'Login response received', statusCode: response.statusCode);
      
      final data = jsonDecode(response.body);
      AppLogger.info('AuthNotifier', 'Response data parsed', data: {
        ...data,
        'token': data['token'] != null ? '***TOKEN_RECEIVED***' : null,
      });

      if (response.statusCode == 200) {
        final token = data['token'];
        AppLogger.success('AuthNotifier', 'Login successful, saving token');
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        AppLogger.database('SAVE', 'SharedPreferences', data: {'key': 'token', 'value': '***TOKEN***'});
        
        // Bersihkan data akun sebelumnya dari memory Riverpod agar akun baru dimuat segar
        clearAllUserData();

        state = AsyncValue.data(token);
        AppLogger.state('AuthNotifier', 'State updated with token');
        AppLogger.success('AuthNotifier', 'Login process completed successfully');
        
        return {'success': true};
      } else if (response.statusCode == 403 && data['requires_activation'] == true) {
        AppLogger.warning('AuthNotifier', 'Account requires activation', data: {
          'email': email,
          'message': data['message'],
        });
        state = const AsyncValue.data(null);
        return {
          'success': false,
          'requires_activation': true,
          'email': email,
          'message': data['message']
        };
      } else {
        AppLogger.warning('AuthNotifier', 'Login failed', data: {
          'statusCode': response.statusCode,
          'message': data['message'],
        });
        state = const AsyncValue.data(null);
        return {'success': false, 'message': data['message'] ?? 'Login gagal'};
      }
    } catch (e, stackTrace) {
      AppLogger.error('AuthNotifier', 'Login error', error: e, stackTrace: stackTrace);
      state = AsyncValue.error(e, stackTrace);
      return {'success': false, 'message': 'Gagal terhubung ke server'};
    }
  }

  Future<void> logout() async {
    AppLogger.section('LOGOUT');
    AppLogger.info('AuthNotifier', 'Starting logout process');
    
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    
    if (token != null && token.isNotEmpty) {
      AppLogger.info('AuthNotifier', 'Token found, calling logout API');
      try {
        AppLogger.network('AuthNotifier', 'POST ${ApiConstants.apiBaseUrl}/logout');
        
        final response = await http.post(
          Uri.parse('${ApiConstants.apiBaseUrl}/logout'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        );
        
        AppLogger.network('AuthNotifier', 'Logout response received', statusCode: response.statusCode);
        AppLogger.success('AuthNotifier', 'Logout API call successful');
      } catch (e, stackTrace) {
        AppLogger.error('AuthNotifier', 'Error logging out from server', error: e, stackTrace: stackTrace);
      }
    } else {
      AppLogger.info('AuthNotifier', 'No token found, skipping API call');
    }
    
    await prefs.remove('token');
    AppLogger.database('DELETE', 'SharedPreferences', data: {'key': 'token'});
    
    // Bersihkan seluruh data akun dari memory Riverpod
    clearAllUserData();

    state = const AsyncValue.data(null);
    AppLogger.state('AuthNotifier', 'State cleared');
    AppLogger.success('AuthNotifier', 'Logout completed');
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.forgotPassword),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message'] ?? 'OTP dikirim ke email Anda'};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Gagal mengirim OTP'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan jaringan'};
    }
  }

  Future<Map<String, dynamic>> resetPassword(String email, String otpCode, String newPassword, String confirmPassword) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.resetPassword),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'otp_code': otpCode,
          'password': newPassword,
          'password_confirmation': confirmPassword,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message'] ?? 'Password berhasil diubah'};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Gagal mereset password'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan jaringan'};
    }
  }
}

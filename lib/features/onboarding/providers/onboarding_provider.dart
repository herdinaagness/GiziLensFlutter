import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/app_logger.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in ProviderScope');
});

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return OnboardingNotifier(prefs);
});

class OnboardingNotifier extends StateNotifier<bool> {
  final SharedPreferences _prefs;
  static const _key = 'hasSeenOnboarding';

  OnboardingNotifier(this._prefs) : super(_prefs.getBool(_key) ?? false) {
    final hasSeenOnboarding = _prefs.getBool(_key) ?? false;
    AppLogger.info('OnboardingNotifier', 'Initialized', data: {
      'hasSeenOnboarding': hasSeenOnboarding,
    });
    AppLogger.database('READ', 'SharedPreferences', data: {
      'key': _key,
      'value': hasSeenOnboarding,
    });
  }

  Future<void> completeOnboarding() async {
    AppLogger.action('OnboardingNotifier', 'Complete onboarding');
    await _prefs.setBool(_key, true);
    AppLogger.database('SAVE', 'SharedPreferences', data: {
      'key': _key,
      'value': true,
    });
    state = true;
    AppLogger.state('OnboardingNotifier', 'Onboarding completed', newState: {'hasSeenOnboarding': true});
    AppLogger.success('OnboardingNotifier', 'Onboarding marked as completed');
  }
}

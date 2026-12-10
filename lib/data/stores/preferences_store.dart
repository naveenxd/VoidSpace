import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesStore {
  static const String _keyOnboardingComplete = 'onboarding_complete';
  static const String _keyName = 'user_name';
  static const String _keyProfilePicture = 'user_profile_picture';
  static const String _keySystemId = 'user_system_id';
  static const String _keyAiEnabled = 'ai_analysis_enabled';
  static const String _keyModelPromptShown = 'model_prompt_shown';
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static bool get isOnboardingComplete {
    return _prefs?.getBool(_keyOnboardingComplete) ?? false;
  }

  static Future<void> completeOnboarding() async {
    await _prefs?.setBool(_keyOnboardingComplete, true);
  }

  static String get userName {
    return _prefs?.getString(_keyName) ?? 'XD';
  }

  static Future<void> setUserName(String name) async {
    await _prefs?.setString(_keyName, name);
  }

  static String? get userProfilePicture {
    return _prefs?.getString(_keyProfilePicture);
  }

  static Future<void> setUserProfilePicture(String path) async {
    await _prefs?.setString(_keyProfilePicture, path);
  }

  /// Cloud AI tagging/summaries (sends content to the configured Worker).
  /// Search and saving work without it.
  static bool get aiAnalysisEnabled => _prefs?.getBool(_keyAiEnabled) ?? true;

  static Future<void> setAiAnalysisEnabled(bool v) async {
    await _prefs?.setBool(_keyAiEnabled, v);
  }

  static bool get modelPromptShown => _prefs?.getBool(_keyModelPromptShown) ?? false;

  static Future<void> setModelPromptShown() async {
    await _prefs?.setBool(_keyModelPromptShown, true);
  }

  static const String _keyRecent = 'recent_queries';
  static const String _keyResurfaceHidden = 'resurface_hidden_on';

  /// Last questions asked in Recall, newest first (at most 6).
  static List<String> get recentQueries => _prefs?.getStringList(_keyRecent) ?? const [];

  static Future<void> addRecentQuery(String q) async {
    final t = q.trim();
    if (t.length < 2) return;
    final list = [t, ...recentQueries.where((e) => e.toLowerCase() != t.toLowerCase())].take(6).toList();
    await _prefs?.setStringList(_keyRecent, list);
  }

  static Future<void> clearRecentQueries() async => _prefs?.remove(_keyRecent);

  /// Day (yyyy-mm-dd) on which the Resurfaced item was dismissed.
  static String? get resurfaceHiddenOn => _prefs?.getString(_keyResurfaceHidden);

  static Future<void> hideResurfaceOn(String day) async => _prefs?.setString(_keyResurfaceHidden, day);

  static String get userSystemId {
    String? id = _prefs?.getString(_keySystemId);
    if (id == null) {
      final random = math.Random();
      final num = random.nextInt(900) + 100;
      final suffixes = ['Alpha', 'BETA', 'Gamma', 'Delta', 'Omega', 'Sigma', 'Epsilon', 'ZETA', 'Theta', 'Kappa'];
      final suffix = suffixes[random.nextInt(suffixes.length)];
      id = 'ID: PX-$num-$suffix';
      _prefs?.setString(_keySystemId, id);
    }
    return id;
  }
  
  static Future<void> clear() async {
      await _prefs?.clear();
  }
}

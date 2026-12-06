import 'package:shared_preferences/shared_preferences.dart';

import '../settings/todo_settings.dart';

abstract interface class TodoSettingsRepository {
  Future<TodoSettings> load();
  Future<void> save(TodoSettings settings);
}

class SharedPreferencesTodoSettingsRepository
    implements TodoSettingsRepository {
  SharedPreferencesTodoSettingsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _languageKey = 'todo_app.language.v1';
  static const _darkModeKey = 'todo_app.dark_mode.v1';

  @override
  Future<TodoSettings> load() async => TodoSettings(
    languageCode: await _preferences.getString(_languageKey) ?? 'ar',
    isDarkMode: await _preferences.getBool(_darkModeKey) ?? false,
  );

  @override
  Future<void> save(TodoSettings settings) async {
    await _preferences.setString(_languageKey, settings.languageCode);
    await _preferences.setBool(_darkModeKey, settings.isDarkMode);
  }
}

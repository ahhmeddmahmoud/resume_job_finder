import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/todo_settings_repository.dart';
import '../settings/todo_settings.dart';

class TodoSettingsCubit extends Cubit<TodoSettings> {
  TodoSettingsCubit(this._repository) : super(const TodoSettings());

  final TodoSettingsRepository _repository;
  Future<void> _writeQueue = Future<void>.value();

  Future<void> load() async {
    try {
      emit(await _repository.load());
    } catch (_) {
      // Keep the default Arabic and light appearance if preferences are unavailable.
    }
  }

  Future<void> toggleLanguage() => _save(
    TodoSettings(
      languageCode: state.isArabic ? 'en' : 'ar',
      isDarkMode: state.isDarkMode,
    ),
  );

  Future<void> toggleTheme() => _save(
    TodoSettings(
      languageCode: state.languageCode,
      isDarkMode: !state.isDarkMode,
    ),
  );

  Future<void> _save(TodoSettings settings) async {
    emit(settings);
    final write = _writeQueue.then((_) => _repository.save(settings));
    _writeQueue = write.catchError((Object _) {});
    try {
      await write;
    } catch (_) {
      // The current selection remains usable even if it cannot be persisted.
    }
  }
}

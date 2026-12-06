import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/todo_task.dart';

abstract interface class TodoRepository {
  Future<List<TodoTask>> loadTodos();
  Future<void> saveTodos(List<TodoTask> todos);
}

class SharedPreferencesTodoRepository implements TodoRepository {
  SharedPreferencesTodoRepository(this._preferences);

  static const _storageKey = 'todo_app.tasks.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<List<TodoTask>> loadTodos() async {
    final encoded = await _preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) return const [];

    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TodoTask.fromJson)
          .toList();
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  @override
  Future<void> saveTodos(List<TodoTask> todos) async {
    final encoded = jsonEncode(todos.map((todo) => todo.toJson()).toList());
    await _preferences.setString(_storageKey, encoded);
  }
}

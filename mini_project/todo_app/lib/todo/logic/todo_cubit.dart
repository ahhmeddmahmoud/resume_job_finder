import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/todo_repository.dart';
import '../models/todo_task.dart';
import 'todo_state.dart';

class TodoCubit extends Cubit<TodoState> {
  TodoCubit(this._repository) : super(const TodoState());

  final TodoRepository _repository;
  Future<void> _writeQueue = Future<void>.value();

  Future<void> loadTodos() async {
    emit(state.copyWith(status: TodoStatus.loading, clearError: true));
    try {
      final todos = await _repository.loadTodos();
      if (!isClosed) {
        emit(state.copyWith(todos: todos, status: TodoStatus.loaded));
      }
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(status: TodoStatus.failure, errorMessage: 'load'));
      }
    }
  }

  Future<TodoTask?> addTodo({
    required String title,
    String description = '',
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return null;

    final todo = TodoTask(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: cleanTitle,
      description: description.trim(),
      createdAt: DateTime.now(),
    );
    await _commit([...state.todos, todo]);
    return todo;
  }

  Future<void> updateTodo({
    required String id,
    required String title,
    String description = '',
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;
    final todos = state.todos
        .map(
          (todo) => todo.id == id
              ? todo.copyWith(
                  title: cleanTitle,
                  description: description.trim(),
                )
              : todo,
        )
        .toList();
    await _commit(todos);
  }

  Future<void> toggleTodo(String id) async {
    final todos = state.todos
        .map(
          (todo) => todo.id == id
              ? todo.copyWith(isCompleted: !todo.isCompleted)
              : todo,
        )
        .toList();
    await _commit(todos);
  }

  Future<TodoTask?> removeTodo(String id) async {
    TodoTask? removed;
    final todos = state.todos.where((todo) {
      if (todo.id == id) {
        removed = todo;
        return false;
      }
      return true;
    }).toList();
    if (removed == null) return null;
    await _commit(todos);
    return removed;
  }

  Future<void> restoreTodo(TodoTask todo) async {
    if (state.todos.any((item) => item.id == todo.id)) return;
    await _commit([...state.todos, todo]);
  }

  Future<void> clearCompleted() async {
    await _commit(state.todos.where((todo) => !todo.isCompleted).toList());
  }

  void setFilter(TodoFilter filter) {
    emit(state.copyWith(filter: filter));
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void toggleSearch() {
    final show = !state.isSearchVisible;
    emit(
      state.copyWith(
        isSearchVisible: show,
        searchQuery: show ? state.searchQuery : '',
      ),
    );
  }

  Future<void> _commit(List<TodoTask> todos) async {
    emit(
      state.copyWith(
        todos: List.unmodifiable(todos),
        status: TodoStatus.loaded,
        clearError: true,
      ),
    );

    final write = _writeQueue.then((_) => _repository.saveTodos(todos));
    _writeQueue = write.catchError((Object _) {});
    try {
      await write;
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: 'save'));
      }
    }
  }
}

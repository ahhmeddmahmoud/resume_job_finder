import '../models/todo_task.dart';

enum TodoStatus { initial, loading, loaded, failure }

enum TodoFilter { all, active, completed }

class TodoState {
  const TodoState({
    this.todos = const [],
    this.filter = TodoFilter.all,
    this.status = TodoStatus.initial,
    this.errorMessage,
    this.searchQuery = '',
    this.isSearchVisible = false,
  });

  final List<TodoTask> todos;
  final TodoFilter filter;
  final TodoStatus status;
  final String? errorMessage;
  final String searchQuery;
  final bool isSearchVisible;

  int get completedCount => todos.where((todo) => todo.isCompleted).length;
  int get activeCount => todos.length - completedCount;

  List<TodoTask> get visibleTodos {
    final filtered = todos
        .where(
          (todo) => switch (filter) {
            TodoFilter.all => true,
            TodoFilter.active => !todo.isCompleted,
            TodoFilter.completed => todo.isCompleted,
          },
        )
        .where((todo) {
          final query = searchQuery.trim().toLowerCase();
          return query.isEmpty ||
              todo.title.toLowerCase().contains(query) ||
              todo.description.toLowerCase().contains(query);
        })
        .toList();
    filtered.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return filtered;
  }

  TodoState copyWith({
    List<TodoTask>? todos,
    TodoFilter? filter,
    TodoStatus? status,
    String? errorMessage,
    bool clearError = false,
    String? searchQuery,
    bool? isSearchVisible,
  }) {
    return TodoState(
      todos: todos ?? this.todos,
      filter: filter ?? this.filter,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
      isSearchVisible: isSearchVisible ?? this.isSearchVisible,
    );
  }
}

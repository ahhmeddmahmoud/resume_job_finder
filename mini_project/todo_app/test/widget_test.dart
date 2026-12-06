import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app/main.dart';
import 'package:todo_app/todo/data/todo_repository.dart';
import 'package:todo_app/todo/data/todo_settings_repository.dart';
import 'package:todo_app/todo/models/todo_task.dart';
import 'package:todo_app/todo/settings/todo_settings.dart';

void main() {
  testWidgets('shows the task list and add button', (tester) async {
    await tester.pumpWidget(
      TodoApp(
        repository: _MemoryTodoRepository(),
        settingsRepository: _MemoryTodoSettingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('قائمة المهام'), findsOneWidget);
    expect(find.text('ابدأ بقائمة يومك'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('search filters task titles and notes', (tester) async {
    final repository = _MemoryTodoRepository([
      TodoTask(
        id: '1',
        title: 'Plan trip',
        description: 'Book hotel',
        createdAt: DateTime(2026),
      ),
      TodoTask(
        id: '2',
        title: 'Buy milk',
        description: '',
        createdAt: DateTime(2026),
      ),
    ]);
    await tester.pumpWidget(
      TodoApp(
        repository: repository,
        settingsRepository: _MemoryTodoSettingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hotel');
    await tester.pumpAndSettle();

    expect(find.text('Plan trip'), findsOneWidget);
    expect(find.text('Buy milk'), findsNothing);
  });

  testWidgets('language and theme choices are applied and saved', (
    tester,
  ) async {
    final settingsRepository = _MemoryTodoSettingsRepository();
    await tester.pumpWidget(
      TodoApp(
        repository: _MemoryTodoRepository(),
        settingsRepository: settingsRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('تغيير اللغة'));
    await tester.pumpAndSettle();
    expect(find.text('Tasks'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Tasks'))),
      TextDirection.ltr,
    );

    await tester.tap(find.byTooltip('Change appearance'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
    expect(settingsRepository.settings.languageCode, 'en');
    expect(settingsRepository.settings.isDarkMode, isTrue);
  });
}

class _MemoryTodoRepository implements TodoRepository {
  _MemoryTodoRepository([List<TodoTask> todos = const []]) : _todos = todos;

  List<TodoTask> _todos;

  @override
  Future<List<TodoTask>> loadTodos() async => List.of(_todos);

  @override
  Future<void> saveTodos(List<TodoTask> todos) async {
    _todos = List.of(todos);
  }
}

class _MemoryTodoSettingsRepository implements TodoSettingsRepository {
  TodoSettings settings = const TodoSettings();

  @override
  Future<TodoSettings> load() async => settings;

  @override
  Future<void> save(TodoSettings settings) async {
    this.settings = settings;
  }
}

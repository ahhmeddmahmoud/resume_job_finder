import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'todo/data/todo_repository.dart';
import 'todo/data/todo_settings_repository.dart';
import 'todo/logic/todo_cubit.dart';
import 'todo/logic/todo_settings_cubit.dart';
import 'todo/settings/todo_settings.dart';
import 'todo/presentation/todo_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = SharedPreferencesAsync();
  runApp(
    TodoApp(
      repository: SharedPreferencesTodoRepository(preferences),
      settingsRepository: SharedPreferencesTodoSettingsRepository(preferences),
    ),
  );
}

class TodoApp extends StatelessWidget {
  const TodoApp({
    required this.repository,
    required this.settingsRepository,
    super.key,
  });

  final TodoRepository repository;
  final TodoSettingsRepository settingsRepository;

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF4B63D3);
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => TodoCubit(repository)..loadTodos()),
        BlocProvider(
          create: (_) => TodoSettingsCubit(settingsRepository)..load(),
        ),
      ],
      child: BlocBuilder<TodoSettingsCubit, TodoSettings>(
        builder: (context, settings) {
          final dark = settings.isDarkMode;
          final arabic = settings.isArabic;
          return MaterialApp(
            title: arabic ? 'مهامي' : 'My Tasks',
            debugShowCheckedModeBanner: false,
            locale: Locale(arabic ? 'ar' : 'en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: seedColor,
                brightness: Brightness.light,
              ),
              scaffoldBackgroundColor: const Color(0xFFF5F6FA),
              appBarTheme: const AppBarTheme(centerTitle: false),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: seedColor,
                brightness: Brightness.dark,
              ),
              scaffoldBackgroundColor: const Color(0xFF11131A),
              appBarTheme: const AppBarTheme(centerTitle: false),
            ),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: const TodoPage(),
          );
        },
      ),
    );
  }
}

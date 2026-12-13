import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resume_job_finder/core/storage/local_storage_service.dart';
import 'package:resume_job_finder/core/settings/app_settings_cubit.dart';
import 'package:resume_job_finder/features/auth/cubit/auth_cubit.dart';
import 'package:resume_job_finder/features/auth/data/auth_repository.dart';
import 'package:resume_job_finder/features/auth/presentation/pages/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuthRepositoryStub implements AuthRepository {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('login form shows validation errors for empty fields',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final cubit = AuthCubit(
      _AuthRepositoryStub(),
      LocalStorageService(preferences),
    );
    final settingsCubit = AppSettingsCubit(LocalStorageService(preferences));
    addTearDown(cubit.close);
    addTearDown(settingsCubit.close);
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubit),
          BlocProvider.value(value: settingsCubit),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          home: LoginPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Email address is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });
}

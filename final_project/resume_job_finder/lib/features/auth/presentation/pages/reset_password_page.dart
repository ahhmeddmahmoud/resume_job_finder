import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/auth_state.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Drop the result of an earlier visit so the form always starts clean.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().clearStatus();
    });
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final strings = AppStrings.of(context);
    context.read<AuthCubit>().changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
          genericErrorMessage: strings.tr(
            'تعذر تغيير كلمة المرور. حاول مرة أخرى.',
            'Could not change the password. Please try again.',
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final requiresCurrentPassword = FirebaseAuth
            .instance.currentUser?.providerData
            .any((info) => info.providerId == EmailAuthProvider.PROVIDER_ID) ??
        false;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final isSuccess = state.status == AuthStatus.passwordResetSuccess;

        return Scaffold(
          body: BrandScrollPage(
            children: [
              BrandPageHeader(
                title: strings.resetPasswordTitle,
                subtitle: strings.resetPasswordSubtitle,
                image: BrandImages.personFocused,
              ),
              BrandPageBody(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.status == AuthStatus.error &&
                          state.errorMessage != null) ...[
                        AppStatusBanner(
                          message: state.errorMessage!,
                          type: BannerType.error,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (isSuccess) ...[
                        AppStatusBanner(
                          message: strings.resetPasswordSuccess,
                          type: BannerType.success,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (requiresCurrentPassword) ...[
                        CustomTextField(
                          controller: _currentPasswordController,
                          label: strings.currentPasswordLabel,
                          hint: strings.passwordHint,
                          prefixIcon: Icons.lock_outline_rounded,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          enabled: !state.isLoading && !isSuccess,
                          validator: (value) => (value == null || value.isEmpty)
                              ? strings.tr(
                                  'أدخل كلمة المرور الحالية.',
                                  'Enter your current password.',
                                )
                              : null,
                        ),
                        const SizedBox(height: 16),
                      ],
                      CustomTextField(
                        controller: _newPasswordController,
                        label: strings.newPasswordLabel,
                        hint: strings.passwordHint,
                        prefixIcon: Icons.lock_outline_rounded,
                        isPassword: true,
                        textInputAction: TextInputAction.next,
                        enabled: !state.isLoading && !isSuccess,
                        validator: (v) => AppValidators.password(context, v),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _confirmPasswordController,
                        label: strings.confirmPasswordLabel,
                        hint: strings.passwordHint,
                        prefixIcon: Icons.lock_reset_rounded,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        enabled: !state.isLoading && !isSuccess,
                        validator: (v) => AppValidators.confirmPassword(
                          context,
                          v,
                          _newPasswordController.text,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (!isSuccess)
                        PrimaryButton(
                          label: strings.resetPasswordButton,
                          isLoading: state.isLoading,
                          onPressed: _submit,
                        )
                      else
                        PrimaryButton(
                          label: strings.tr('تمام', 'Done'),
                          onPressed: () {
                            context.read<AuthCubit>().clearStatus();
                            context.pop();
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

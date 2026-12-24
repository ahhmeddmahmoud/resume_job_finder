import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../profile_photo/cubit/profile_photo_cubit.dart';
import '../../../profile_photo/presentation/widgets/user_avatar.dart';
import '../../cubit/profile_cubit.dart';
import '../../cubit/profile_state.dart';

/// 20 — Edit Profile screen updating `users/{uid}` in Firestore.
class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProfileCubit>()..loadProfile(),
      child: const _EditProfileView(),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  const _EditProfileView();

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _roleController = TextEditingController();
  final _cityController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _sync(ProfileState state) {
    if (_initialized) return;
    // When the cloud copy fails, the sign-in name and email are still known.
    final hasAccountInfo = state.status == ProfileStatus.loaded ||
        (state.status == ProfileStatus.error && state.email.isNotEmpty);
    if (hasAccountInfo) {
      _nameController.text = state.fullName;
      _emailController.text = state.email;
      _roleController.text = state.targetRole;
      _cityController.text = state.city;
      _initialized = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          _sync(state);
          if (state.status == ProfileStatus.saved) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  strings.tr(
                    'تم حفظ التعديلات بنجاح.',
                    'Profile changes saved.',
                  ),
                ),
              ),
            );
            context.pop();
          }
        },
        builder: (context, state) {
          if (state.isLoading && !_initialized) {
            return const Center(child: CircularProgressIndicator());
          }

          return BrandScrollPage(
            children: [
              BrandHeader(
                withSheetCap: true,
                child: Column(
                  children: [
                    Row(
                      children: [
                        BrandIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          tooltip: strings.tr('رجوع', 'Back'),
                          onPressed: () => context.pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            strings.tr('تعديل الملف الشخصي', 'Edit Profile'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    BlocBuilder<ProfilePhotoCubit, ProfilePhotoState>(
                      builder: (context, photoState) => DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: UserAvatar(
                            photoPath: photoState.photoPath,
                            displayName: state.fullName,
                            size: 88,
                            cacheVersion: photoState.version,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              BrandPageBody(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.status == ProfileStatus.error &&
                          state.errorMessage != null) ...[
                        AppStatusBanner(
                          message: state.errorMessage!,
                          type: BannerType.error,
                        ),
                        const SizedBox(height: 16),
                      ],
                      CustomTextField(
                        controller: _nameController,
                        label: strings.fullNameLabel,
                        prefixIcon: Icons.person_outline_rounded,
                        enabled: !state.isSaving,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? strings.tr(
                                'يرجى إدخال الاسم الكامل',
                                'Please enter your full name',
                              )
                            : null,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _emailController,
                        label: strings.emailLabel,
                        prefixIcon: Icons.email_outlined,
                        readOnly: true,
                        enabled: false,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _roleController,
                        label: strings.tr('المسمى الوظيفي', 'Job Title'),
                        hint: 'Flutter Developer',
                        prefixIcon: Icons.work_outline_rounded,
                        enabled: !state.isSaving,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _cityController,
                        label: strings.tr('المدينة', 'City'),
                        hint: strings.tr('القاهرة، مصر', 'Cairo, Egypt'),
                        prefixIcon: Icons.location_on_outlined,
                        enabled: !state.isSaving,
                      ),
                      const SizedBox(height: 28),
                      GradientPrimaryButton(
                        label: strings.tr('حفظ التعديلات', 'Save Changes'),
                        isLoading: state.isSaving,
                        onPressed: () {
                          if (!(_formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          context.read<ProfileCubit>().updateProfileInfo(
                                fullName: _nameController.text,
                                targetRole: _roleController.text,
                                city: _cityController.text,
                              );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

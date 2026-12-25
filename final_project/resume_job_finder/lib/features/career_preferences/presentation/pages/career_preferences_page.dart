import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../../core/widgets/settings_quick_actions.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../cubit/career_preferences_cubit.dart';
import '../../cubit/career_preferences_state.dart';
import '../../models/career_fields.dart';
import '../widgets/experience_years_stepper.dart';

class CareerPreferencesPage extends StatelessWidget {
  const CareerPreferencesPage({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CareerPreferencesCubit>(),
      child: _CareerPreferencesView(isEditing: isEditing),
    );
  }
}

class _CareerPreferencesView extends StatefulWidget {
  const _CareerPreferencesView({required this.isEditing});

  final bool isEditing;

  @override
  State<_CareerPreferencesView> createState() => _CareerPreferencesViewState();
}

class _CareerPreferencesViewState extends State<_CareerPreferencesView> {
  final _jobTitleController = TextEditingController();
  final _cityController = TextEditingController();
  bool _fieldsSynced = false;

  @override
  void dispose() {
    _jobTitleController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  String _localizeLevel(AppStrings strings, String level) {
    return switch (level) {
      'مبتدئ' => strings.tr('مبتدئ', 'Entry / Junior'),
      'متوسط' => strings.tr('متوسط', 'Mid-Level'),
      'متقدم' => strings.tr('متقدم', 'Senior'),
      _ => level,
    };
  }

  String _localizeWorkType(AppStrings strings, String type) {
    return switch (type) {
      'عن بعد' => strings.tr('عن بعد', 'Remote'),
      'في المكتب' => strings.tr('في المكتب', 'On-site'),
      'هجين' => strings.tr('هجين', 'Hybrid'),
      _ => type,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return BlocConsumer<CareerPreferencesCubit, CareerPreferencesState>(
      listener: (context, state) {
        if (state.status == CareerPreferencesStatus.saved) {
          if (widget.isEditing) {
            // The jobs on screen were found with the old preferences.
            unawaited(context.read<ResumeMatchingCubit>().refreshJobs());
            context.pop();
          } else {
            context.go(AppRoutes.home);
          }
        }
      },
      builder: (context, state) {
        final cubit = context.read<CareerPreferencesCubit>();
        if (!_fieldsSynced) {
          _jobTitleController.text = state.jobTitle;
          _cityController.text = state.preferredCity.isNotEmpty
              ? state.preferredCity
              : strings.tr('القاهرة', 'Cairo');
          _fieldsSynced = true;
        }

        return Scaffold(
          body: BrandScrollPage(
            children: [
              BrandPageHeader(
                title: strings.preferencesTitle,
                subtitle: strings.preferencesSubtitle,
                image: BrandImages.personReady,
                trailing: const SettingsQuickActions(color: Colors.white),
              ),
              BrandPageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(strings.trackLabel),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: careerFields.map((field) {
                        final isSelected = state.track == field.name;
                        return ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            localizeCareerField(strings, field),
                            style: TextStyle(
                              color: isSelected ? Colors.white : null,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: state.isLoading
                              ? null
                              : (_) => cubit.selectTrack(field.name),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),
                    SectionTitle(strings.jobTitleLabel),
                    const SizedBox(height: 10),
                    CustomTextField(
                      controller: _jobTitleController,
                      label: strings.tr(
                        'المسمى الوظيفي (اختياري)',
                        'Job title (optional)',
                      ),
                      hint: strings.tr(
                        'محاسب، مدرس، ممرض، مهندس مدني...',
                        'Accountant, teacher, nurse, civil engineer...',
                      ),
                      prefixIcon: Icons.work_outline_rounded,
                      enabled: !state.isLoading,
                      onChanged: cubit.setJobTitle,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      strings.tr(
                        'سيبه فاضي وهنختار الأنسب من سيرتك.',
                        'Leave it empty and we will pick the best one from your CV.',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 22),
                    SectionTitle(strings.experienceLevelLabel),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          CareerPreferencesCubit.experienceLevels.map((level) {
                        return ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            _localizeLevel(strings, level),
                            style: TextStyle(
                              color: state.experienceLevel == level
                                  ? Colors.white
                                  : null,
                            ),
                          ),
                          selected: state.experienceLevel == level,
                          onSelected: state.isLoading
                              ? null
                              : (_) => cubit.selectExperienceLevel(level),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),
                    SectionTitle(strings.experienceYearsLabel),
                    const SizedBox(height: 10),
                    ExperienceYearsStepper(
                      years: state.experienceYears,
                      label: strings.experienceYears(state.experienceYears),
                      enabled: !state.isLoading,
                      onIncrement: cubit.incrementYears,
                      onDecrement: cubit.decrementYears,
                    ),
                    const SizedBox(height: 22),
                    SectionTitle(strings.workTypeLabel),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CareerPreferencesCubit.workTypes.map((type) {
                        return ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            _localizeWorkType(strings, type),
                            style: TextStyle(
                              color:
                                  state.workType == type ? Colors.white : null,
                            ),
                          ),
                          selected: state.workType == type,
                          onSelected: state.isLoading
                              ? null
                              : (_) => cubit.selectWorkType(type),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),
                    SectionTitle(strings.preferredCityLabel),
                    const SizedBox(height: 10),
                    CustomTextField(
                      controller: _cityController,
                      label: strings.tr('المدينة', 'City'),
                      hint: strings.tr(
                        'القاهرة، الإسكندرية، عن بعد...',
                        'Cairo, Alexandria, Remote...',
                      ),
                      prefixIcon: Icons.location_on_outlined,
                      enabled: !state.isLoading,
                      onChanged: cubit.selectCity,
                    ),
                    const SizedBox(height: 30),
                    // Next to the button, where the person is looking.
                    if (state.status == CareerPreferencesStatus.error &&
                        state.errorMessage != null) ...[
                      AppStatusBanner(
                        message: state.errorMessage!,
                        type: BannerType.error,
                      ),
                      const SizedBox(height: 16),
                    ],
                    GradientPrimaryButton(
                      label: strings.saveAndContinue,
                      isAccent: true,
                      isLoading: state.isLoading,
                      onPressed: () {
                        cubit.selectCity(_cityController.text.trim());
                        cubit.savePreferences(
                          validationError: strings.preferencesValidationError,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_header_bar.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_tile_card.dart';
import '../../cubit/resume_matching_cubit.dart';
import '../../cubit/resume_matching_state.dart';

/// 10 — CV Management screen.
class CvManagementPage extends StatelessWidget {
  const CvManagementPage({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.tr('حذف السيرة الذاتية', 'Delete Resume')),
        content: Text(
          strings.tr(
            'هل أنت متأكد من حذف بيانات السيرة الذاتية ونتيجة التحليل المحفوظة؟',
            'Are you sure you want to delete your saved resume and analysis data?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.tr('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              strings.tr('حذف', 'Delete'),
              style: TextStyle(color: AppThemeColors.of(context).danger),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final deleted = await context.read<ResumeMatchingCubit>().deleteCv();
      if (!context.mounted) return;
      if (!deleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.tr(
                'تعذر حذف بيانات السيرة الذاتية. حاول مرة أخرى.',
                'Could not delete resume data. Please try again.',
              ),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.tr(
                'تم حذف بيانات السيرة الذاتية بنجاح.',
                'Resume data deleted successfully.',
              ),
            ),
          ),
        );
        context.go(AppRoutes.home);
      }
    }
  }

  /// The PDF stays in memory until the app closes. After that it must be
  /// picked again, because its text is never stored.
  Future<void> _reanalyzeCv(BuildContext context) async {
    if (context.read<ResumeMatchingCubit>().selectedFileName != null) {
      context.push(AppRoutes.cvAnalysisLoading);
      return;
    }
    await _replaceCv(context);
  }

  Future<void> _replaceCv(BuildContext context) async {
    final cubit = context.read<ResumeMatchingCubit>();
    final picked = await cubit.pickPdfFile();
    if (!context.mounted || !picked) return;
    context.push(AppRoutes.cvAnalysisLoading);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
      builder: (context, state) {
        final analysis = state.analysis;
        if (analysis == null) {
          return Scaffold(
            appBar: AppHeaderBar(
              title: strings.tr('إدارة السيرة الذاتية', 'Resume Management'),
            ),
            body: BrandEmptyState(
              image: BrandImages.personExcited,
              title: strings.tr(
                'لا توجد سيرة ذاتية محفوظة حاليًا',
                'No Saved Resume Currently',
              ),
              message: state.status == ResumeMatchingStatus.error
                  ? state.errorMessage
                  : null,
              action: Column(
                children: [
                  PrimaryButton(
                    label: strings.tr(
                      'رفع سيرة ذاتية (PDF)',
                      'Upload Resume (PDF)',
                    ),
                    onPressed: () => context.push(AppRoutes.uploadCv),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => context.push(AppRoutes.cvBuilder),
                    child: Text(strings.tr('اعمل CV جديد', 'Build a new CV')),
                  ),
                ],
              ),
            ),
          );
        }

        final dateStr = analysis.analyzedAt != null
            ? analysis.analyzedAt!.toLocal().toString().split(' ').first
            : strings.tr('اليوم', 'Today');

        return Scaffold(
          body: BrandScrollPage(
            children: [
              BrandPageHeader(
                title: strings.tr('إدارة السيرة الذاتية', 'Resume Management'),
                subtitle: strings.tr(
                  'سيرتك هي أول خطوة، خليها دايمًا محدّثة.',
                  'Your CV is the first step. Keep it up to date.',
                ),
                image: BrandImages.personReady,
              ),
              BrandPageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.status == ResumeMatchingStatus.error &&
                        state.errorMessage != null) ...[
                      AppStatusBanner(
                        message: state.errorMessage!,
                        type: BannerType.error,
                      ),
                      const SizedBox(height: 14),
                    ],
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.softBlue(context),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.picture_as_pdf_rounded,
                                color: AppColors.brandInk(context),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    analysis.fileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    strings.tr(
                                      'اتحللت يوم $dateStr',
                                      'Analyzed on $dateStr',
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softGreen(context),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      strings.tr(
                                        'تحليل مكتمل',
                                        'Analysis Complete',
                                      ),
                                      style: TextStyle(
                                        color:
                                            AppThemeColors.of(context).success,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SectionTitle(strings.tr('إدارة الملف', 'File Actions')),
                    const SizedBox(height: 10),
                    SectionTileGroup(
                      children: [
                        SectionTileCard(
                          icon: Icons.analytics_outlined,
                          title: strings.tr(
                            'عرض نتيجة التحليل',
                            'View Analysis Results',
                          ),
                          subtitle: strings.tr(
                            'قوتها ${analysis.matchPercentage}%، وفيها ${analysis.matchedSkills.length} مهارة',
                            '${analysis.matchPercentage}% strength, ${analysis.matchedSkills.length} skills',
                          ),
                          onTap: () =>
                              context.push(AppRoutes.cvAnalysisResults),
                        ),
                        SectionTileCard(
                          icon: Icons.edit_document,
                          title: strings.tr('اعمل CV جديد', 'Build a new CV'),
                          subtitle: strings.tr(
                            'قوالب مناسبة لأنظمة ATS، وتنزّله PDF',
                            'ATS-friendly templates, saved as PDF',
                          ),
                          onTap: () => context.push(AppRoutes.cvBuilder),
                        ),
                        SectionTileCard(
                          icon: Icons.refresh_rounded,
                          title: strings.tr(
                              'إعادة تحليل السيرة', 'Re-analyze Resume'),
                          subtitle: strings.tr(
                            'هنطلب منك ملف PDF تاني لو قفلت التطبيق',
                            'You will pick the PDF again if the app was closed',
                          ),
                          onTap: () => _reanalyzeCv(context),
                        ),
                        SectionTileCard(
                          icon: Icons.upload_file_rounded,
                          title: strings.tr(
                            'استبدال السيرة الذاتية',
                            'Replace Resume',
                          ),
                          subtitle: strings.tr(
                            'اختيار ملف PDF جديد',
                            'Pick a new PDF file',
                          ),
                          onTap: () => _replaceCv(context),
                        ),
                        SectionTileCard(
                          icon: Icons.delete_outline_rounded,
                          iconColor: AppThemeColors.of(context).danger,
                          title:
                              strings.tr('حذف السيرة الذاتية', 'Delete Resume'),
                          subtitle: strings.tr(
                            'إزالة بيانات التحليل من الحساب',
                            'Remove saved analysis data from your account',
                          ),
                          onTap: () => _confirmDelete(context),
                        ),
                      ],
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

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_header_bar.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../cubit/resume_matching_cubit.dart';
import '../../cubit/resume_matching_state.dart';

/// 09 — Upload CV (PDF) screen.
class UploadCvPage extends StatefulWidget {
  const UploadCvPage({super.key});

  @override
  State<UploadCvPage> createState() => _UploadCvPageState();
}

class _UploadCvPageState extends State<UploadCvPage> {
  String? _selectedFileName;

  Future<void> _pickPdf() async {
    final cubit = context.read<ResumeMatchingCubit>();
    final picked = await cubit.pickPdfFile();
    if (!mounted || !picked) return;
    final currentName = cubit.selectedFileName;
    setState(() {
      _selectedFileName = currentName ?? 'resume.pdf';
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      appBar: AppHeaderBar(
        title: strings.tr('رفع السيرة الذاتية', 'Upload Resume'),
      ),
      body: SafeArea(
        child: BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
          builder: (context, state) {
            final hasChosenFile = _selectedFileName != null;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.status == ResumeMatchingStatus.error &&
                            state.errorMessage != null) ...[
                          AppStatusBanner(
                            message: state.errorMessage!,
                            type: BannerType.error,
                          ),
                          const SizedBox(height: 16),
                        ],
                        _PickFileCard(
                          fileName: _selectedFileName,
                          onTap: state.isLoading ? null : _pickPdf,
                        ),
                        const SizedBox(height: 26),
                        SectionTitle(
                          strings.tr('3 خطوات وتوصل', 'Three Steps to Go'),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _StepColumn(
                              number: '1',
                              text: strings.tr('نقرا سيرتك', 'Read your CV'),
                              height: 48,
                              color: AppColors.softNeutral(context),
                              textColor: AppColors.brandInk(context),
                            ),
                            const SizedBox(width: 12),
                            _StepColumn(
                              number: '2',
                              text: strings.tr(
                                'نطلّع نقط قوتك',
                                'Find your strengths',
                              ),
                              height: 74,
                              color: AppColors.primaryDark,
                              textColor: Colors.white,
                            ),
                            const SizedBox(width: 12),
                            _StepColumn(
                              number: '3',
                              text: strings.tr(
                                'نلاقي وظيفتك',
                                'Match your job',
                              ),
                              height: 100,
                              color: AppColors.accent,
                              textColor: AppColors.ink,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    children: [
                      GradientPrimaryButton(
                        label: hasChosenFile
                            ? strings.tr('حلّل سيرتي', 'Analyze My CV')
                            : strings.tr(
                                'اختار ملف PDF الأول',
                                'Select a PDF File First',
                              ),
                        isLoading: state.isLoading,
                        onPressed: hasChosenFile
                            ? () => context.push(AppRoutes.cvAnalysisLoading)
                            : null,
                      ),
                      if (!hasChosenFile)
                        TextButton(
                          onPressed: () => context.push(AppRoutes.cvBuilder),
                          child: Text(
                            strings.tr(
                              'ما عندكش CV؟ اعمل واحد',
                              'No CV yet? Build one',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PickFileCard extends StatelessWidget {
  const _PickFileCard({required this.fileName, required this.onTap});

  final String? fileName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final colors = AppThemeColors.of(context);
    final hasFile = fileName != null;

    return Material(
      color: AppColors.panel(context),
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            children: [
              PersonInCircle(
                image: hasFile
                    ? BrandImages.personHappy
                    : BrandImages.personMobile,
                size: 168,
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: hasFile
                            ? AppColors.softGreen(context)
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        hasFile
                            ? Icons.picture_as_pdf_rounded
                            : Icons.file_upload_outlined,
                        size: 28,
                        color: hasFile ? colors.success : colors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName ??
                                strings.tr(
                                  'اختار ملف سيرتك',
                                  'Choose your CV file',
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            hasFile
                                ? strings.tr(
                                    'الملف جاهز. دوس لو عايز تغيّره.',
                                    'File selected. Tap to replace it.',
                                  )
                                : strings.tr(
                                    'PDF لحد 10 ميجابايت',
                                    'PDF up to 10 MB',
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepColumn extends StatelessWidget {
  const _StepColumn({
    required this.number,
    required this.text,
    required this.height,
    required this.color,
    required this.textColor,
  });

  final String number;
  final String text;
  final double height;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              number,
              style: TextStyle(
                color: textColor,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(13) * 1.5 * 2,
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

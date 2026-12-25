import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../cubit/cv_builder_cubit.dart';
import '../../models/cv_document.dart';
import '../../services/cv_pdf.dart';
import '../widgets/cv_page_frame.dart';
import '../widgets/cv_preview.dart';
import '../widgets/cv_texts.dart';

/// Preview of the CV in each template, what is left to fix, and the download.
class CvTemplatePage extends StatefulWidget {
  const CvTemplatePage({super.key});

  @override
  State<CvTemplatePage> createState() => _CvTemplatePageState();
}

class _CvTemplatePageState extends State<CvTemplatePage> {
  bool _isSaving = false;

  Future<void> _download(CvDocument cv) async {
    final strings = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);
    String? message;
    try {
      final name = cv.name.replaceAll(RegExp('[^A-Za-z0-9]+'), '_');
      final path = await FilePicker.platform.saveFile(
        fileName: '${name}_CV.pdf',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: Uint8List.fromList(buildCvPdf(cv)),
      );
      if (path != null) {
        message = strings.tr('الـ CV اتحفظ.', 'Your CV was saved.');
      }
    } catch (error) {
      debugPrint('[CvBuilder] save: ${error.runtimeType}');
      message = strings.tr(
        'ما قدرناش نحفظ الملف. جرّب مكان تاني.',
        'Could not save the file. Try another folder.',
      );
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return BlocBuilder<CvBuilderCubit, CvBuilderState>(
      builder: (context, state) {
        final cv = state.cv ?? const CvDocument();
        final issues = cv.issues;
        return CvPageFrame(
          title: strings.tr('القالب', 'Template'),
          buttonLabel: strings.tr('نزّل PDF', 'Download PDF'),
          isLoading: _isSaving,
          onPressed: issues.isEmpty ? () => _download(cv) : null,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.softNeutral(context),
                borderRadius: BorderRadius.circular(24),
              ),
              child: CvPreview(cv: cv),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final template in CvTemplate.values)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(
                      cvTemplateLabel(strings, template),
                      style: TextStyle(
                        color: template == cv.template ? Colors.white : null,
                      ),
                    ),
                    selected: template == cv.template,
                    onSelected: (_) => context
                        .read<CvBuilderCubit>()
                        .save(cv.copyWith(template: template)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (issues.isEmpty) ...[
              CheckRow(
                label: strings.tr(
                  'عمود واحد ونص بيتقري آليًا',
                  'One column with readable text',
                ),
                isMet: true,
              ),
              CheckRow(
                label: strings.tr(
                  'عناوين أقسام معروفة',
                  'Standard section headings',
                ),
                isMet: true,
              ),
              for (final skill in _commonSkillsMissingFrom(cv))
                CheckRow(
                  label: strings.tr(
                    'لو بتعرف $skill ضيفها، مطلوبة في مجالك',
                    'Add $skill if you know it: jobs like yours ask for it',
                  ),
                  isMet: false,
                ),
            ] else ...[
              SectionTitle(strings.tr('قبل ما تنزّله', 'Before you download')),
              const SizedBox(height: 4),
              for (final (issue, part) in issues)
                InkWell(
                  onTap: () => context.push(AppRoutes.cvPart, extra: part),
                  child: CheckRow(
                    label: cvIssueText(strings, issue, part),
                    isMet: false,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  /// Skills that the CV analysis found missing and that are still not there.
  Iterable<String> _commonSkillsMissingFrom(CvDocument cv) {
    final analysis = context.read<ResumeMatchingCubit>().state.analysis;
    final skills = cv.skills.join('\n').toLowerCase();
    return (analysis?.missingSkills ?? const <String>[])
        .where((skill) => !skills.contains(skill.toLowerCase()))
        .take(3);
  }
}

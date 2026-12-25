import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/section_tile_card.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../cubit/cv_builder_cubit.dart';
import '../../models/cv_document.dart';
import '../widgets/cv_page_frame.dart';
import '../widgets/cv_texts.dart';

/// Start of the CV builder, then the list of parts to fill.
class CvBuilderPage extends StatefulWidget {
  const CvBuilderPage({super.key});

  @override
  State<CvBuilderPage> createState() => _CvBuilderPageState();
}

class _CvBuilderPageState extends State<CvBuilderPage> {
  /// Why the chosen PDF could not be read.
  String? _fileError;

  @override
  void initState() {
    super.initState();
    context.read<CvBuilderCubit>().load();
  }

  /// Uses the PDF that was picked since the app opened, or asks for one.
  Future<void> _startFromPdf() async {
    final builder = context.read<CvBuilderCubit>();
    final resume = context.read<ResumeMatchingCubit>();
    setState(() => _fileError = null);
    if (resume.selectedText == null && !await resume.pickPdfFile()) {
      if (mounted) setState(() => _fileError = resume.state.errorMessage);
      return;
    }
    final text = resume.selectedText;
    if (text != null) await builder.importCv(text);
  }

  Future<void> _confirmRestart() async {
    final strings = AppStrings.of(context);
    final cubit = context.read<CvBuilderCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.tr('تبدأ من الأول؟', 'Start over?')),
        content: Text(
          strings.tr(
            'كل اللي كتبته في الـ CV ده هيتمسح.',
            'Everything you wrote in this CV will be deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.tr('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              strings.tr('امسح وابدأ', 'Delete and start'),
              style: TextStyle(color: AppThemeColors.of(context).danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.delete();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CvBuilderCubit, CvBuilderState>(
      builder: (context, state) {
        final cv = state.cv;
        return cv == null ? _buildStart(state) : _buildParts(cv);
      },
    );
  }

  Widget _buildStart(CvBuilderState state) {
    final strings = AppStrings.of(context);
    final hasText = context.read<ResumeMatchingCubit>().selectedText != null;
    final error = _fileError ??
        (state.error == null ? null : cvErrorText(strings, state.error!));

    return CvPageFrame(
      title: strings.tr('اعمل CV', 'Build a CV'),
      children: [
        PersonPanel(
          image: BrandImages.personReady,
          child: Text(
            strings.tr(
              'سيرة مرتبة تقراها أنظمة ATS والمدير',
              'A clear CV for ATS systems and for people',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.6,
            ),
          ),
        ),
        const SizedBox(height: 22),
        if (error != null) ...[
          AppStatusBanner(message: error),
          const SizedBox(height: 16),
        ],
        if (state.isImporting)
          BrandPanel(
            circleSize: 150,
            child: Text(
              strings.tr(
                'بننقل بياناتك من السيرة، ثواني...',
                'Copying your details from the CV...',
              ),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else ...[
          SectionTitle(strings.tr('هتبدأ منين؟', 'Where do you start?')),
          const SizedBox(height: 10),
          SectionTileGroup(
            children: [
              SectionTileCard(
                icon: Icons.description_outlined,
                title: hasText
                    ? strings.tr('من سيرتي اللي رفعتها', 'From my uploaded CV')
                    : strings.tr('من سيرة PDF عندي', 'From a PDF I have'),
                subtitle: strings.tr(
                  'بننقل بياناتك، وإنت تراجعها وتكمّلها',
                  'We copy your details, and you check them',
                ),
                onTap: _startFromPdf,
              ),
              SectionTileCard(
                icon: Icons.edit_outlined,
                title: strings.tr('من الأول', 'From scratch'),
                subtitle: strings.tr(
                  'قسم قسم، وتقدر تكتب بالعربي',
                  'Part by part, in Arabic or English',
                ),
                onTap: context.read<CvBuilderCubit>().startEmpty,
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        Text(
          strings.tr(
            'الـ CV بيطلع بالإنجليزي، وبيتحفظ على موبايلك بس. اللي بتطلب من '
                'الـ AI يصيغه بيروح لـ Gemini من جوجل.',
            'The CV is in English and is kept on this phone only. What you ask '
                'the AI to word goes to Google Gemini.',
          ),
          style: TextStyle(
            fontSize: 13,
            height: 1.7,
            color: AppColors.muted(context),
          ),
        ),
      ],
    );
  }

  Widget _buildParts(CvDocument cv) {
    final strings = AppStrings.of(context);
    final filled = CvPart.values.where(cv.isFilled).length;

    return CvPageFrame(
      title: strings.tr('الـ CV بتاعك', 'Your CV'),
      trailing: BrandIconButton(
        icon: Icons.restart_alt_rounded,
        tooltip: strings.tr('ابدأ من الأول', 'Start over'),
        onPressed: _confirmRestart,
      ),
      buttonLabel: strings.tr('اختار القالب', 'Choose a template'),
      onPressed: () => context.push(AppRoutes.cvTemplate),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: filled / CvPart.values.length,
            minHeight: 9,
            color: AppColors.accent,
            backgroundColor: AppColors.softBlue(context),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          strings.tr(
            'جاهز $filled من ${CvPart.values.length}',
            '$filled of ${CvPart.values.length} parts ready',
          ),
          style: TextStyle(fontSize: 13, color: AppColors.muted(context)),
        ),
        const SizedBox(height: 8),
        for (final part in CvPart.values) _PartRow(part: part, cv: cv),
      ],
    );
  }
}

class _PartRow extends StatelessWidget {
  const _PartRow({required this.part, required this.cv});

  final CvPart part;
  final CvDocument cv;

  IconData get _icon => switch (part) {
        CvPart.basics => Icons.person_outline_rounded,
        CvPart.experience => Icons.work_outline_rounded,
        CvPart.education => Icons.school_outlined,
        CvPart.skills => Icons.construction_rounded,
        CvPart.projects => Icons.folder_outlined,
        CvPart.languages => Icons.translate_rounded,
        CvPart.summary => Icons.notes_rounded,
      };

  String _subtitle(AppStrings strings) {
    if (cv.isFilled(part)) {
      return switch (part) {
        CvPart.basics => cv.name,
        CvPart.skills => cv.skills.join(', '),
        CvPart.languages => [...cv.languages, ...cv.certificates].join(', '),
        CvPart.summary => cv.summary,
        _ => cv
            .entriesOf(part)
            .map((entry) => entry.title)
            .where((title) => title.isNotEmpty)
            .join(', '),
      };
    }
    return switch (part) {
      CvPart.projects => strings.tr(
          'اختياري، وبيفرق للخريج الجديد',
          'Optional, and it helps new graduates',
        ),
      CvPart.summary => strings.tr(
          'سيبها للآخر، والـ AI يكتبها من بياناتك',
          'Leave it last: the AI writes it from your CV',
        ),
      _ => strings.tr('لسه فاضي', 'Empty'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isFilled = cv.isFilled(part);
    return InkWell(
      onTap: () => context.push(AppRoutes.cvPart, extra: part),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppThemeColors.of(context).border),
          ),
        ),
        child: Row(
          children: [
            Icon(_icon, color: AppColors.brandInk(context)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cvPartLabel(strings, part),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle(strings),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.muted(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isFilled ? AppColors.panel(context) : AppColors.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isFilled ? Icons.check_rounded : Icons.add_rounded,
                size: 18,
                color: isFilled ? Colors.white : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/section_tile_card.dart';
import '../../cubit/cv_builder_cubit.dart';
import '../../models/cv_document.dart';
import '../widgets/cv_page_frame.dart';
import '../widgets/cv_texts.dart';
import '../widgets/cv_wording_field.dart';

/// One part of the CV. What is written is saved when the page closes.
class CvPartPage extends StatelessWidget {
  const CvPartPage({super.key, required this.part});

  final CvPart part;

  @override
  Widget build(BuildContext context) => switch (part) {
        CvPart.basics => const _BasicsPage(),
        CvPart.skills || CvPart.languages => _ListsPage(part: part),
        CvPart.summary => const _SummaryPage(),
        _ => _EntriesPage(part: part),
      };
}

class _BasicsPage extends StatefulWidget {
  const _BasicsPage();

  @override
  State<_BasicsPage> createState() => _BasicsPageState();
}

class _BasicsPageState extends State<_BasicsPage> {
  late final CvBuilderCubit _cubit = context.read<CvBuilderCubit>();
  late final _name = TextEditingController(text: _cubit.cv.name);
  late final _jobTitle = TextEditingController(text: _cubit.cv.jobTitle);
  late final _email = TextEditingController(text: _cubit.cv.email);
  late final _phone = TextEditingController(text: _cubit.cv.phone);
  late final _city = TextEditingController(text: _cubit.cv.city);
  late final _link = TextEditingController(text: _cubit.cv.link);

  @override
  void dispose() {
    for (final controller in [_name, _jobTitle, _email, _phone, _city, _link]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() => _cubit.save(
        _cubit.cv.copyWith(
          name: _name.text.trim(),
          jobTitle: _jobTitle.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          city: _city.text.trim(),
          link: _link.text.trim(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return _SaveOnClose(
      onSave: _save,
      child: CvPageFrame(
        title: cvPartLabel(strings, CvPart.basics),
        buttonLabel: strings.tr('تمام', 'Done'),
        onPressed: () => context.pop(),
        children: [
          CustomTextField(
            controller: _name,
            label: strings.tr('اسمك بالإنجليزي', 'Full name'),
            hint: 'Mona Adel',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _jobTitle,
            label: strings.tr('المسمى الوظيفي', 'Job title'),
            hint: 'Accountant',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _phone,
            label: strings.tr('رقم الموبايل', 'Phone'),
            hint: '0100 000 0000',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _email,
            label: strings.tr('الإيميل', 'Email'),
            hint: 'name@example.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _city,
            label: strings.tr('المدينة', 'City'),
            hint: 'Cairo, Egypt',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _link,
            label: strings.tr(
              'LinkedIn أو موقعك (اختياري)',
              'LinkedIn or website (optional)',
            ),
            hint: 'linkedin.com/in/name',
            keyboardType: TextInputType.url,
          ),
        ],
      ),
    );
  }
}

/// Skills, or languages and certificates: one item on each line.
class _ListsPage extends StatefulWidget {
  const _ListsPage({required this.part});

  final CvPart part;

  @override
  State<_ListsPage> createState() => _ListsPageState();
}

class _ListsPageState extends State<_ListsPage> {
  late final CvBuilderCubit _cubit = context.read<CvBuilderCubit>();
  bool get _isSkills => widget.part == CvPart.skills;
  late final _first = TextEditingController(
    text: (_isSkills ? _cubit.cv.skills : _cubit.cv.languages).join('\n'),
  );
  late final _certificates =
      TextEditingController(text: _cubit.cv.certificates.join('\n'));

  @override
  void dispose() {
    _first.dispose();
    _certificates.dispose();
    super.dispose();
  }

  void _save() => _cubit.save(
        _isSkills
            ? _cubit.cv.copyWith(skills: _linesOf(_first))
            : _cubit.cv.copyWith(
                languages: _linesOf(_first),
                certificates: _linesOf(_certificates),
              ),
      );

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final toEnglish = strings.tr('رتّبها بالإنجليزي', 'Tidy up in English');
    return _SaveOnClose(
      onSave: _save,
      child: CvPageFrame(
        title: cvPartLabel(strings, widget.part),
        buttonLabel: strings.tr('تمام', 'Done'),
        onPressed: () => context.pop(),
        children: [
          CvWordingField(
            controller: _first,
            label: _isSkills
                ? strings.tr('كل مهارة في سطر', 'One skill on each line')
                : strings.tr('كل لغة في سطر', 'One language on each line'),
            hint: _isSkills
                ? strings.tr('Excel\nمراجعة حسابات', 'Excel\nAuditing')
                : 'Arabic (native)\nEnglish (good)',
            buttonLabel: toEnglish,
            onSuggest: (notes, avoid) => _cubit.suggest(
              part: widget.part.name,
              notes: notes,
              avoid: avoid,
            ),
          ),
          if (!_isSkills) ...[
            const SizedBox(height: 28),
            CvWordingField(
              controller: _certificates,
              label: strings.tr(
                'كل شهادة في سطر (اختياري)',
                'One certificate on each line (optional)',
              ),
              hint: strings.tr(
                'اسم الشهادة، الجهة، السنة',
                'Name, issuer, year',
              ),
              buttonLabel: toEnglish,
              onSuggest: (notes, avoid) => _cubit.suggest(
                part: 'certificates',
                notes: notes,
                avoid: avoid,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryPage extends StatefulWidget {
  const _SummaryPage();

  @override
  State<_SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<_SummaryPage> {
  late final CvBuilderCubit _cubit = context.read<CvBuilderCubit>();
  late final _summary = TextEditingController(text: _cubit.cv.summary);

  @override
  void dispose() {
    _summary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return _SaveOnClose(
      onSave: () => _cubit.save(
        _cubit.cv.copyWith(summary: _linesOf(_summary).join(' ')),
      ),
      child: CvPageFrame(
        title: cvPartLabel(strings, CvPart.summary),
        buttonLabel: strings.tr('تمام', 'Done'),
        onPressed: () => context.pop(),
        children: [
          CvWordingField(
            controller: _summary,
            label: strings.tr('مين إنت في جملتين؟', 'You in two sentences'),
            hint: strings.tr(
              'اكتبها بنفسك، أو سيبها فاضية وخلي الـ AI يكتبها من بياناتك',
              'Write it, or leave it empty and let the AI use your CV',
            ),
            buttonLabel: strings.tr('اكتبها من بياناتي', 'Write it from my CV'),
            isTextRequired: false,
            onSuggest: (notes, avoid) => _cubit.suggest(
              part: CvPart.summary.name,
              notes: notes,
              avoid: avoid,
            ),
          ),
        ],
      ),
    );
  }
}

/// The jobs, degrees or projects, with the newest first.
class _EntriesPage extends StatelessWidget {
  const _EntriesPage({required this.part});

  final CvPart part;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    void open(int? index) =>
        context.push(AppRoutes.cvEntry, extra: (part: part, index: index));

    return BlocBuilder<CvBuilderCubit, CvBuilderState>(
      builder: (context, state) {
        final entries = state.cv?.entriesOf(part) ?? const <CvEntry>[];
        return CvPageFrame(
          title: cvPartLabel(strings, part),
          buttonLabel: strings.tr('تمام', 'Done'),
          onPressed: () => context.pop(),
          children: [
            Text(
              strings.tr('الأحدث يبقى الأول.', 'Put the newest first.'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            for (final (index, entry) in entries.indexed)
              Row(
                children: [
                  Expanded(
                    child: SectionTileCard(
                      icon: Icons.edit_outlined,
                      title: entry.title.isEmpty ? entry.place : entry.title,
                      subtitle: [entry.place, entry.dates]
                          .where((text) => text.isNotEmpty)
                          .join('\n'),
                      onTap: () => open(index),
                    ),
                  ),
                  if (index > 0)
                    IconButton(
                      tooltip: strings.tr('طلّعها لفوق', 'Move up'),
                      onPressed: () => context
                          .read<CvBuilderCubit>()
                          .moveEntryUp(part, index),
                      icon: const Icon(Icons.arrow_upward_rounded),
                    ),
                ],
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => open(null),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                switch (part) {
                  CvPart.education => strings.tr('ضيف دراسة', 'Add a degree'),
                  CvPart.projects => strings.tr('ضيف مشروع', 'Add a project'),
                  _ => strings.tr('ضيف شغلانة أو تدريب', 'Add a job'),
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One job, degree or project.
class CvEntryPage extends StatefulWidget {
  const CvEntryPage({super.key, required this.part, required this.index});

  final CvPart part;

  /// Null for a new entry.
  final int? index;

  @override
  State<CvEntryPage> createState() => _CvEntryPageState();
}

class _CvEntryPageState extends State<CvEntryPage> {
  late final CvBuilderCubit _cubit = context.read<CvBuilderCubit>();
  late final CvEntry _entry = widget.index == null
      ? const CvEntry()
      : _cubit.cv.entriesOf(widget.part)[widget.index!];
  late final _title = TextEditingController(text: _entry.title);
  late final _place = TextEditingController(text: _entry.place);
  late final _dates = TextEditingController(text: _entry.dates);
  late final _link = TextEditingController(text: _entry.link);
  late final _points = TextEditingController(text: _entry.points.join('\n'));

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _dates.dispose();
    _link.dispose();
    _points.dispose();
    super.dispose();
  }

  void _save() {
    final entry = CvEntry(
      title: _title.text.trim(),
      place: _place.text.trim(),
      dates: _dates.text.trim(),
      link: _link.text.trim(),
      points: _linesOf(_points),
    );
    if (entry != _entry) _cubit.saveEntry(widget.part, widget.index, entry);
  }

  /// An entry with nothing in it is removed when the page closes.
  void _delete() {
    for (final controller in [_title, _place, _dates, _link, _points]) {
      controller.clear();
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final (title, titleHint, place, placeHint) = switch (widget.part) {
      CvPart.education => (
          strings.tr('الشهادة', 'Degree'),
          'B.Com. in Accounting',
          strings.tr('الجامعة أو المدرسة', 'University or school'),
          'Cairo University',
        ),
      CvPart.projects => (
          strings.tr('اسم المشروع', 'Project name'),
          'Sales dashboard',
          strings.tr('كان لإيه؟', 'What was it for?'),
          'Graduation project',
        ),
      _ => (
          strings.tr('المسمى الوظيفي', 'Job title'),
          'Accountant',
          strings.tr('الشركة والمدينة', 'Company and city'),
          'Al Nour Trading, Cairo',
        ),
    };

    return _SaveOnClose(
      onSave: _save,
      child: CvPageFrame(
        title: cvPartLabel(strings, widget.part),
        trailing: widget.index == null
            ? null
            : IconButton(
                tooltip: strings.tr('امسح', 'Delete'),
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
        buttonLabel: strings.tr('تمام', 'Done'),
        onPressed: () => context.pop(),
        children: [
          CustomTextField(
            controller: _title,
            label: title,
            hint: titleHint,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _place,
            label: place,
            hint: placeHint,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _dates,
            label: strings.tr('من إمتى لإمتى', 'Dates'),
            hint: widget.part == CvPart.education
                ? '2019 - 2023'
                : 'Mar 2024 - Present',
          ),
          if (widget.part == CvPart.projects) ...[
            const SizedBox(height: 14),
            CustomTextField(
              controller: _link,
              label: strings.tr(
                'لينك المشروع (اختياري)',
                'Project link (optional)',
              ),
              hint: 'github.com/name/project',
              keyboardType: TextInputType.url,
            ),
          ],
          const SizedBox(height: 22),
          CvWordingField(
            controller: _points,
            label: widget.part == CvPart.education
                ? strings.tr('التقدير أو أهم المواد', 'Grade or main courses')
                : strings.tr('عملت إيه؟', 'What did you do?'),
            hint: strings.tr(
              'اكتب بالعربي عادي، وكل سطر نقطة لوحدها',
              'One point on each line, in Arabic or English',
            ),
            buttonLabel:
                strings.tr('اقترح صياغة بالإنجليزي', 'Suggest wording'),
            onSuggest: (notes, avoid) => _cubit.suggest(
              part: widget.part.name,
              notes: notes,
              title: _title.text.trim(),
              place: _place.text.trim(),
              avoid: avoid,
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveOnClose extends StatelessWidget {
  const _SaveOnClose({required this.onSave, required this.child});

  final VoidCallback onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) onSave();
      },
      child: child,
    );
  }
}

List<String> _linesOf(TextEditingController controller) => controller.text
    .split('\n')
    .map((line) => line.trim())
    .where((line) => line.isNotEmpty)
    .toList();

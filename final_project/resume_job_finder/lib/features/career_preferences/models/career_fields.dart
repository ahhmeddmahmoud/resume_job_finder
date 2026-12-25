import '../../../core/localization/app_strings.dart';

/// The fields a person can choose. The English name is the stored value.
const List<({String name, String arabic})> careerFields = [
  (name: 'Accounting & Finance', arabic: 'محاسبة ومالية'),
  (name: 'Sales & Marketing', arabic: 'مبيعات وتسويق'),
  (name: 'Customer Service', arabic: 'خدمة عملاء'),
  (name: 'Education', arabic: 'تعليم وتدريب'),
  (name: 'Healthcare', arabic: 'طب وصحة'),
  (name: 'Engineering', arabic: 'هندسة'),
  (name: 'Software & IT', arabic: 'برمجة وتكنولوجيا'),
  (name: 'Design & Media', arabic: 'تصميم وإعلام'),
  (name: 'HR & Administration', arabic: 'موارد بشرية وإدارة'),
  (name: 'Legal', arabic: 'قانون'),
  (name: 'Tourism & Hospitality', arabic: 'سياحة وضيافة'),
  (name: 'Transport & Logistics', arabic: 'نقل ولوجستيات'),
  (name: 'Crafts & Maintenance', arabic: 'حرف وصيانة'),
  (name: 'Other', arabic: 'مجال تاني'),
];

String localizeCareerField(
  AppStrings strings,
  ({String name, String arabic}) field,
) =>
    strings.tr(field.arabic, field.name);

/// Programming tracks saved by earlier versions, when they were the only ones.
const Set<String> _oldProgrammingTracks = {
  'Flutter',
  'Frontend',
  'Backend',
  'Full-stack',
  'Data / AI',
  'Mobile',
};

String currentCareerField(String saved) =>
    _oldProgrammingTracks.contains(saved) ? 'Software & IT' : saved;

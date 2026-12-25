import 'cv_document.dart';

enum CvBlockType {
  name,
  role,
  contact,
  heading,
  entry,
  place,
  paragraph,
  bullet,
}

/// One line or paragraph of the page. The preview and the PDF draw the same
/// blocks, so that they cannot differ.
class CvBlock {
  const CvBlock(this.type, this.text, {this.trailing = '', this.link = ''});

  final CvBlockType type;
  final String text;

  /// Dates at the end of the line.
  final String trailing;

  /// Address that opens from a short name next to [text].
  final String link;
}

/// The address with its scheme, which people rarely type.
String cvLinkUrl(String link) => link.contains('://') ? link : 'https://$link';

/// A short name for the site of [link]. It is a word and not only an icon,
/// because applicant tracking systems cannot read icons.
String cvLinkLabel(String link) {
  final host = Uri.tryParse(cvLinkUrl(link))?.host.replaceFirst('www.', '');
  return switch (host) {
    'github.com' => 'GitHub',
    'gitlab.com' => 'GitLab',
    'behance.net' => 'Behance',
    'play.google.com' => 'Google Play',
    'apps.apple.com' => 'App Store',
    final String site when RegExp(r'^[\w-]+(\.[\w-]+)+$').hasMatch(site) =>
      site,
    _ => 'Link',
  };
}

/// Size, color (RGB) and free space above one type of block, in PDF points.
typedef CvTextLook = ({double size, bool isBold, int color, double above});

/// The look of a template. All of them have one column, the usual headings and
/// real text, because that is what applicant tracking systems read best.
class CvLook {
  const CvLook._({
    required this.isSerif,
    required this.isCentered,
    required this.hasShadedHeadings,
    required this.hasHeadingLines,
    required this.hasTopLine,
    required this.text,
  });

  factory CvLook.of(CvTemplate template) => switch (template) {
        CvTemplate.classic => _classic,
        CvTemplate.modern => _modern,
        CvTemplate.firstStep => _firstStep,
      };

  static const double pageWidth = 595;
  static const double pageHeight = 842;
  static const double marginX = 50;
  static const double marginY = 46;
  static const double bulletIndent = 14;
  static const int brandColor = 0x14294D;
  static const int shadeColor = 0xEEF1F5;
  static const int black = 0x111111;
  static const int gray = 0x444444;
  static const int linkColor = 0x1F4A8C;

  final bool isSerif;

  /// The name and the contact line are centered.
  final bool isCentered;
  final bool hasShadedHeadings;
  final bool hasHeadingLines;

  /// A thick line under the contact details.
  final bool hasTopLine;
  final Map<CvBlockType, CvTextLook> text;

  static const CvLook _classic = CvLook._(
    isSerif: true,
    isCentered: true,
    hasShadedHeadings: false,
    hasHeadingLines: true,
    hasTopLine: false,
    text: {
      CvBlockType.name: (size: 25, isBold: true, color: black, above: 0),
      CvBlockType.role: (size: 13, isBold: false, color: gray, above: 2),
      CvBlockType.contact: (size: 11.5, isBold: false, color: black, above: 5),
      CvBlockType.heading: (size: 13.5, isBold: true, color: black, above: 14),
      CvBlockType.entry: (size: 12, isBold: true, color: black, above: 7),
      CvBlockType.place: (size: 11.5, isBold: false, color: gray, above: 2),
      CvBlockType.paragraph: (
        size: 11.5,
        isBold: false,
        color: black,
        above: 6
      ),
      CvBlockType.bullet: (size: 11.5, isBold: false, color: black, above: 3),
    },
  );

  static const CvLook _modern = CvLook._(
    isSerif: false,
    isCentered: false,
    hasShadedHeadings: false,
    hasHeadingLines: false,
    hasTopLine: true,
    text: {
      CvBlockType.name: (size: 26, isBold: true, color: brandColor, above: 0),
      CvBlockType.role: (size: 14, isBold: false, color: 0x3A5484, above: 3),
      CvBlockType.contact: (size: 10.5, isBold: false, color: black, above: 6),
      CvBlockType.heading: (
        size: 13.5,
        isBold: true,
        color: brandColor,
        above: 15
      ),
      CvBlockType.entry: (size: 11, isBold: true, color: black, above: 7),
      CvBlockType.place: (size: 10.5, isBold: false, color: gray, above: 2),
      CvBlockType.paragraph: (
        size: 10.5,
        isBold: false,
        color: black,
        above: 5
      ),
      CvBlockType.bullet: (size: 10.5, isBold: false, color: black, above: 3),
    },
  );

  static const CvLook _firstStep = CvLook._(
    isSerif: false,
    isCentered: false,
    hasShadedHeadings: true,
    hasHeadingLines: false,
    hasTopLine: false,
    text: {
      CvBlockType.name: (size: 22, isBold: true, color: black, above: 0),
      CvBlockType.role: (size: 13, isBold: false, color: gray, above: 2),
      CvBlockType.contact: (size: 10.5, isBold: false, color: black, above: 5),
      CvBlockType.heading: (size: 11.5, isBold: true, color: black, above: 17),
      CvBlockType.entry: (size: 11, isBold: true, color: black, above: 7),
      CvBlockType.place: (size: 10.5, isBold: false, color: gray, above: 2),
      CvBlockType.paragraph: (
        size: 10.5,
        isBold: false,
        color: black,
        above: 7
      ),
      CvBlockType.bullet: (size: 10.5, isBold: false, color: black, above: 3),
    },
  );
}

/// The CV as a list of blocks, with the parts in the order of its template.
List<CvBlock> cvBlocks(CvDocument cv) {
  List<CvBlock> entries(String heading, List<CvEntry> list) => [
        if (list.isNotEmpty) CvBlock(CvBlockType.heading, heading),
        for (final entry in list) ...[
          CvBlock(
            CvBlockType.entry,
            entry.title,
            trailing: entry.dates,
            link: entry.link,
          ),
          if (entry.place.isNotEmpty) CvBlock(CvBlockType.place, entry.place),
          for (final point in entry.points) CvBlock(CvBlockType.bullet, point),
        ],
      ];
  List<CvBlock> paragraph(String heading, String text) => [
        if (text.isNotEmpty) ...[
          CvBlock(CvBlockType.heading, heading),
          CvBlock(CvBlockType.paragraph, text),
        ],
      ];

  final isFirstStep = cv.template == CvTemplate.firstStep;
  final summary = paragraph('Summary', cv.summary);
  final skills = paragraph('Skills', cv.skills.join(', '));
  final experience = entries(
    isFirstStep ? 'Training and Experience' : 'Experience',
    cv.experience,
  );
  final projects = entries('Projects', cv.projects);
  final education = entries('Education', cv.education);

  return [
    CvBlock(CvBlockType.name, cv.name),
    if (cv.jobTitle.isNotEmpty) CvBlock(CvBlockType.role, cv.jobTitle),
    CvBlock(
      CvBlockType.contact,
      [cv.city, cv.phone, cv.email, cv.link]
          .where((item) => item.isNotEmpty)
          .join(' | '),
    ),
    ...summary,
    ...switch (cv.template) {
      CvTemplate.classic => [
          ...experience,
          ...projects,
          ...education,
          ...skills,
        ],
      CvTemplate.modern => [
          ...skills,
          ...experience,
          ...projects,
          ...education,
        ],
      CvTemplate.firstStep => [
          ...education,
          ...projects,
          ...skills,
          ...experience,
        ],
    },
    if (cv.certificates.isNotEmpty) ...[
      const CvBlock(CvBlockType.heading, 'Certificates'),
      for (final item in cv.certificates) CvBlock(CvBlockType.bullet, item),
    ],
    ...paragraph('Languages', cv.languages.join(', ')),
  ];
}

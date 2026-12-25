import 'package:equatable/equatable.dart';

/// The parts of a CV, in the order the person fills them.
enum CvPart {
  basics,
  experience,
  education,
  skills,
  projects,
  languages,
  summary,
}

enum CvTemplate { classic, modern, firstStep }

/// Why a CV is not ready to be sent.
enum CvIssue {
  nameMissing,
  contactMissing,
  empty,
  titleMissing,
  arabicText,
  unfilledBrackets,
}

/// One job, degree or project.
class CvEntry extends Equatable {
  const CvEntry({
    this.title = '',
    this.place = '',
    this.dates = '',
    this.link = '',
    this.points = const [],
  });

  factory CvEntry.fromJson(Map<String, dynamic> json) => CvEntry(
        title: json['title'] as String? ?? '',
        place: json['place'] as String? ?? '',
        dates: json['dates'] as String? ?? '',
        link: json['link'] as String? ?? '',
        points: _strings(json['points']),
      );

  final String title;
  final String place;
  final String dates;

  /// Where a project can be seen, such as GitHub or a store page.
  final String link;
  final List<String> points;

  bool get isEmpty =>
      title.isEmpty &&
      place.isEmpty &&
      dates.isEmpty &&
      link.isEmpty &&
      points.isEmpty;

  Map<String, dynamic> toJson() => {
        'title': title,
        'place': place,
        'dates': dates,
        'link': link,
        'points': points,
      };

  @override
  List<Object?> get props => [title, place, dates, link, points];
}

/// Everything the person wrote in the CV builder.
class CvDocument extends Equatable {
  const CvDocument({
    this.name = '',
    this.jobTitle = '',
    this.email = '',
    this.phone = '',
    this.city = '',
    this.link = '',
    this.summary = '',
    this.experience = const [],
    this.education = const [],
    this.projects = const [],
    this.skills = const [],
    this.languages = const [],
    this.certificates = const [],
    this.template = CvTemplate.modern,
  });

  factory CvDocument.fromJson(Map<String, dynamic> json) => CvDocument(
        name: json['name'] as String? ?? '',
        jobTitle: json['jobTitle'] as String? ?? '',
        email: json['email'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        city: json['city'] as String? ?? '',
        link: json['link'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        experience: _entries(json['experience']),
        education: _entries(json['education']),
        projects: _entries(json['projects']),
        skills: _strings(json['skills']),
        languages: _strings(json['languages']),
        certificates: _strings(json['certificates']),
        template: CvTemplate.values.asNameMap()[json['template']] ??
            CvTemplate.modern,
      );

  final String name;
  final String jobTitle;
  final String email;
  final String phone;
  final String city;
  final String link;
  final String summary;
  final List<CvEntry> experience;
  final List<CvEntry> education;
  final List<CvEntry> projects;
  final List<String> skills;
  final List<String> languages;
  final List<String> certificates;
  final CvTemplate template;

  static final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');
  static final RegExp _brackets = RegExp(r'\[[^\]]*\]');

  /// Entries of the parts that have them, and an empty list for the others.
  List<CvEntry> entriesOf(CvPart part) => switch (part) {
        CvPart.experience => experience,
        CvPart.education => education,
        CvPart.projects => projects,
        _ => const [],
      };

  bool isFilled(CvPart part) => switch (part) {
        CvPart.basics => name.isNotEmpty && (email + phone).isNotEmpty,
        CvPart.skills => skills.isNotEmpty,
        CvPart.languages => languages.isNotEmpty || certificates.isNotEmpty,
        CvPart.summary => summary.isNotEmpty,
        _ => entriesOf(part).any((entry) => entry.title.isNotEmpty),
      };

  /// Whether [skill] shares a word with the skills of the CV, so that "Bloc" is
  /// found in "BLoC / Cubit". A missed match is worse here than a loose one.
  bool mentionsSkill(String skill) {
    Set<String> words(String text) => RegExp(r'[a-z0-9+#]{2,}')
        .allMatches(text.toLowerCase())
        .map((match) => match[0]!)
        .toSet();
    return words(skill).intersection(words(skills.join(' '))).isNotEmpty;
  }

  /// What must be fixed before the CV can be downloaded, and where.
  List<(CvIssue, CvPart)> get issues => [
        if (name.isEmpty) (CvIssue.nameMissing, CvPart.basics),
        if ((email + phone).isEmpty) (CvIssue.contactMissing, CvPart.basics),
        if (experience.isEmpty && education.isEmpty && projects.isEmpty)
          (CvIssue.empty, CvPart.experience),
        for (final part in CvPart.values) ...[
          if (entriesOf(part).any((entry) => entry.title.isEmpty))
            (CvIssue.titleMissing, part),
          if (_arabic.hasMatch(_textOf(part))) (CvIssue.arabicText, part),
          if (_brackets.hasMatch(_textOf(part)))
            (CvIssue.unfilledBrackets, part),
        ],
      ];

  String _textOf(CvPart part) => switch (part) {
        CvPart.basics => [name, jobTitle, email, phone, city, link],
        CvPart.skills => skills,
        CvPart.languages => [...languages, ...certificates],
        CvPart.summary => [summary],
        _ => [
            for (final entry in entriesOf(part)) ...[
              entry.title,
              entry.place,
              entry.dates,
              entry.link,
              ...entry.points,
            ],
          ],
      }
          .join('\n');

  CvDocument copyWith({
    String? name,
    String? jobTitle,
    String? email,
    String? phone,
    String? city,
    String? link,
    String? summary,
    List<String>? skills,
    List<String>? languages,
    List<String>? certificates,
    CvTemplate? template,
  }) {
    return CvDocument(
      name: name ?? this.name,
      jobTitle: jobTitle ?? this.jobTitle,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      link: link ?? this.link,
      summary: summary ?? this.summary,
      experience: experience,
      education: education,
      projects: projects,
      skills: skills ?? this.skills,
      languages: languages ?? this.languages,
      certificates: certificates ?? this.certificates,
      template: template ?? this.template,
    );
  }

  CvDocument withEntries(CvPart part, List<CvEntry> entries) {
    return CvDocument(
      name: name,
      jobTitle: jobTitle,
      email: email,
      phone: phone,
      city: city,
      link: link,
      summary: summary,
      experience: part == CvPart.experience ? entries : experience,
      education: part == CvPart.education ? entries : education,
      projects: part == CvPart.projects ? entries : projects,
      skills: skills,
      languages: languages,
      certificates: certificates,
      template: template,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'jobTitle': jobTitle,
        'email': email,
        'phone': phone,
        'city': city,
        'link': link,
        ...toFactsJson(),
        'template': template.name,
      };

  /// The CV without the name and the contact details, for the AI summary.
  Map<String, dynamic> toFactsJson() => {
        'summary': summary,
        'experience': [for (final entry in experience) entry.toJson()],
        'education': [for (final entry in education) entry.toJson()],
        'projects': [for (final entry in projects) entry.toJson()],
        'skills': skills,
        'languages': languages,
        'certificates': certificates,
      };

  @override
  List<Object?> get props => [
        name,
        jobTitle,
        email,
        phone,
        city,
        link,
        summary,
        experience,
        education,
        projects,
        skills,
        languages,
        certificates,
        template,
      ];
}

List<String> _strings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

List<CvEntry> _entries(Object? value) => value is List
    ? [
        for (final item in value.whereType<Map<String, dynamic>>())
          CvEntry.fromJson(item),
      ]
    : const [];

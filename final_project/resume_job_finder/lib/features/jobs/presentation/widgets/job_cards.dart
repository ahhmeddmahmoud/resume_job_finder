import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';

/// Translates common work types and Egyptian locations; keeps other values.
String localizeWorkType(AppStrings strings, String raw) {
  return switch (raw.trim().toLowerCase()) {
    'remote' => strings.tr('عن بُعد', 'Remote'),
    'full-time' || 'fulltime' => strings.tr('دوام كامل', 'Full-time'),
    'part-time' || 'parttime' => strings.tr('دوام جزئي', 'Part-time'),
    'hybrid' => strings.tr('هجين', 'Hybrid'),
    'contractor' || 'contract' => strings.tr('عقد', 'Contract'),
    'internship' || 'intern' => strings.tr('تدريب', 'Internship'),
    'freelance' => strings.tr('عمل حر', 'Freelance'),
    'cairo' => strings.tr('القاهرة', 'Cairo'),
    'giza' => strings.tr('الجيزة', 'Giza'),
    'alexandria' => strings.tr('الإسكندرية', 'Alexandria'),
    'egypt' => strings.tr('مصر', 'Egypt'),
    _ => raw,
  };
}

/// Company, location and work type in one line, without repeated values.
String jobMetaLine(AppStrings strings, JobMatchModel job) {
  final parts = <String>[];
  for (final part in [
    job.companyType,
    localizeWorkType(strings, job.location),
    localizeWorkType(strings, job.workType),
  ]) {
    final value = part.trim();
    if (value.isNotEmpty &&
        !parts.any((p) => p.toLowerCase() == value.toLowerCase())) {
      parts.add(value);
    }
  }
  return parts.join(strings.tr('، ', ', '));
}

/// Illustrative cover photo. The same job title always gets the same photo.
String jobCoverImage(String title) {
  const covers = [
    BrandImages.jobTeam,
    BrandImages.jobFocus,
    BrandImages.jobLaptop,
  ];
  final seed = title.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  return covers[seed % covers.length];
}

/// Cover photo with the real company logo on top when it is available.
class JobCover extends StatelessWidget {
  const JobCover({super.key, required this.title, this.logoUrl});

  final String title;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final hasLogo = logoUrl != null && logoUrl!.isNotEmpty;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(jobCoverImage(title), fit: BoxFit.cover),
          if (hasLogo)
            PositionedDirectional(
              start: 6,
              bottom: 6,
              child: Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Image.network(
                  logoUrl!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.business_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rising bars followed by the match percentage, or a note when there is none.
class MatchLabel extends StatelessWidget {
  const MatchLabel({
    super.key,
    required this.percentage,
    this.showWord = true,
    this.needsExperience = false,
  });

  final int? percentage;
  final bool showWord;

  /// Says that the job asks for more experience than the person has.
  final bool needsExperience;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final percentage = this.percentage;
    if (percentage == null) {
      return Text(
        strings.tr('التوافق مش محسوب', 'Match not calculated'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.muted(context), fontSize: 12),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MatchBars(percentage: percentage, height: 22),
        const SizedBox(width: 8),
        Text(
          '$percentage%',
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: AppColors.brandInk(context),
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (showWord) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              needsExperience
                  ? strings.tr('محتاجة خبرة', 'needs experience')
                  : strings.tr('توافق', 'match'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.muted(context), fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.isSaved, required this.onPressed});

  final bool isSaved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return IconButton(
      tooltip: isSaved
          ? strings.tr('إزالة من المحفوظة', 'Remove from saved')
          : strings.tr('حفظ الوظيفة', 'Save job'),
      onPressed: onPressed,
      icon: Icon(
        isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: AppColors.brandInk(context),
      ),
    );
  }
}

/// Company logo, or its first letter when there is no logo.
class CompanyTile extends StatelessWidget {
  const CompanyTile({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 50,
  });

  final String name;
  final String? logoUrl;
  final double size;

  static const _light = [
    (Color(0xFFFFE5DB), Color(0xFF8E3415)),
    (Color(0xFFE0F0FF), Color(0xFF1A5A96)),
    (Color(0xFFECEEF2), Color(0xFF3B4252)),
    (Color(0xFFF3EBDD), Color(0xFF6B4E16)),
  ];
  static const _dark = [
    (Color(0xFF4A2A22), Color(0xFFFFC2AC)),
    (Color(0xFF1D3A5C), Color(0xFFA9D4FF)),
    (Color(0xFF26334C), Color(0xFFD5DCEA)),
    (Color(0xFF3E3320), Color(0xFFEBD3A0)),
  ];

  @override
  Widget build(BuildContext context) {
    final label = name.trim();
    final palette = AppColors.isDark(context) ? _dark : _light;
    final seed = label.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    final (background, foreground) = palette[seed % palette.length];

    final letter = Container(
      color: background,
      alignment: Alignment.center,
      child: label.isEmpty
          ? Icon(Icons.business_rounded, size: size * 0.48, color: foreground)
          : Text(
              String.fromCharCode(label.runes.first).toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: foreground,
                fontSize: size * 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
    final url = logoUrl?.trim() ?? '';

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: SizedBox(
          width: size,
          height: size,
          child: url.isEmpty
              ? letter
              : ColoredBox(
                  color: Colors.white,
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => letter,
                  ),
                ),
        ),
      ),
    );
  }
}

/// How many of the listed requirements the CV has; empty when unknown.
String jobHaveLine(AppStrings strings, JobMatchModel job) {
  final have = job.matchedSkills.length;
  final total = have + job.missingSkills.length;
  if (job.matchPercentage == null || total == 0) return '';
  final line = strings.tr('عندك $have من $total', 'You have $have of $total');
  if (job.missingExperienceYears <= 0) return line;
  return strings.tr('$line، ومحتاجة خبرة', '$line, needs experience');
}

/// One job in a list: company, title, what the CV covers and the match.
class JobRowCard extends StatelessWidget {
  const JobRowCard({
    super.key,
    required this.job,
    required this.onTap,
    this.isSaved = false,
    this.onBookmarkTap,
  });

  final JobMatchModel job;
  final VoidCallback onTap;
  final bool isSaved;

  /// The save button is hidden when this is null.
  final VoidCallback? onBookmarkTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final meta = jobMetaLine(strings, job);
    final have = jobHaveLine(strings, job);
    final percentage = job.matchPercentage;
    final company = job.companyType.trim();

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppThemeColors.of(context).border),
            ),
          ),
          child: Row(
            children: [
              CompanyTile(
                name: company.isEmpty ? job.title : company,
                logoUrl: job.logoUrl,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.muted(context),
                          fontSize: 13,
                          height: 1.7,
                        ),
                      ),
                    if (have.isNotEmpty)
                      Text(
                        have,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.brandInk(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.7,
                        ),
                      ),
                    if (percentage == null) const MatchLabel(percentage: null),
                  ],
                ),
              ),
              if (percentage != null) ...[
                const SizedBox(width: 10),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MatchBars(percentage: percentage, height: 20),
                    const SizedBox(height: 4),
                    Text(
                      '$percentage%',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
              if (onBookmarkTap != null)
                _SaveButton(isSaved: isSaved, onPressed: onBookmarkTap!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Large photo card for the best match.
class JobFeaturedCard extends StatelessWidget {
  const JobFeaturedCard({
    super.key,
    required this.job,
    required this.isSaved,
    required this.onBookmarkTap,
    required this.onTap,
  });

  final JobMatchModel job;
  final bool isSaved;
  final VoidCallback onBookmarkTap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final meta = jobMetaLine(strings, job);
    final percentage = job.matchPercentage;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 158,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    JobCover(title: job.title, logoUrl: job.logoUrl),
                    // Being first in the list is not enough to call it a match.
                    if (percentage != null && percentage >= 50)
                      PositionedDirectional(
                        top: 12,
                        start: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Text(
                            strings.tr('الأقرب ليك', 'Your best match'),
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: BrandIconButton(
                        icon: isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        tooltip: isSaved
                            ? strings.tr(
                                'إزالة من المحفوظة',
                                'Remove from saved',
                              )
                            : strings.tr('حفظ الوظيفة', 'Save job'),
                        onPressed: onBookmarkTap,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            job.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                          if (meta.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.onBrandMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (percentage != null) ...[
                      const SizedBox(width: 12),
                      Column(
                        children: [
                          MatchBars(
                            percentage: percentage,
                            height: 32,
                            activeColor: AppColors.accent,
                            inactiveColor: AppColors.primaryDark,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$percentage%',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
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

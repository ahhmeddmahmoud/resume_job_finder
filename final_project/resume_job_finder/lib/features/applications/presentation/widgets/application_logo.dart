import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../jobs/cubit/saved_jobs_cubit.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../models/job_application_model.dart';

/// Company logo of an application.
///
/// Applications do not store the logo, so it is read from the same job in the
/// matched or saved jobs. The company's first letter is shown when it is gone.
class ApplicationLogo extends StatelessWidget {
  const ApplicationLogo({
    super.key,
    required this.application,
    required this.name,
    this.size = 50,
  });

  final JobApplicationModel application;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final matched =
        context.watch<ResumeMatchingCubit>().state.analysis?.recommendedJobs ??
            const [];
    final saved = context.watch<SavedJobsCubit>().state.savedJobs;

    String? logoUrl;
    for (final job in [...matched, ...saved]) {
      final isSameJob = application.jobId != null && job.id != null
          ? application.jobId == job.id
          : application.jobTitle == job.title &&
              application.companyType == job.companyType;
      if (isSameJob && (job.logoUrl?.trim().isNotEmpty ?? false)) {
        logoUrl = job.logoUrl;
        break;
      }
    }
    return CompanyTile(name: name, logoUrl: logoUrl, size: size);
  }
}

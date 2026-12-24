import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/jsearch_config.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../../resume_matching/models/resume_analysis_model.dart';
import '../../resume_matching/services/local_resume_analyzer.dart';
import '../services/job_experience.dart';

/// Loads real jobs from JSearch v5 and keeps results in memory for this session.
class JSearchJobsRepository {
  static const int _maxCacheEntries = 40;

  JSearchJobsRepository({
    http.Client? client,
    String? apiKey,
    this.searchCountryWhenEmpty = false,
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey;

  /// Searches the whole country once when the preferred city has no results.
  /// This uses a second API request.
  final bool searchCountryWhenEmpty;

  final http.Client _client;
  final String? _apiKey;
  final Map<String, List<JobMatchModel>> _cache = {};

  Future<List<JobMatchModel>> fetchJobs({
    required ResumeAnalysisModel analysis,
    required CareerPreferencesModel? preferences,
    required List<JobMatchModel> fallbackJobs,
    bool forceRefresh = false,
  }) async {
    final apiKey = (_apiKey ?? jsearchApiKey).trim();
    if (apiKey.isEmpty) {
      debugPrint(
        '[JSearchJobsRepository] JSEARCH_API_KEY is empty; using local jobs.',
      );
      return fallbackJobs;
    }

    final searchLocation = _resolveSearchLocation(preferences?.preferredCity);
    final query = _buildQuery(analysis, preferences, searchLocation.city);
    final cacheKey = _buildCacheKey(query, analysis, preferences);
    if (!forceRefresh) {
      final cached = _cache[cacheKey];
      if (cached != null) return cached;
    }

    try {
      var rawJobs = await _requestRawJobs(
        query: query,
        countryCode: searchLocation.countryCode,
        apiKey: apiKey,
      );
      final country = _countryNames[searchLocation.countryCode] ?? 'Egypt';
      final countryQuery = _buildQuery(analysis, preferences, country);
      if (rawJobs.isEmpty && searchCountryWhenEmpty && countryQuery != query) {
        rawJobs = await _requestRawJobs(
          query: countryQuery,
          countryCode: searchLocation.countryCode,
          apiKey: apiKey,
        );
      }
      if (rawJobs.isEmpty) {
        return fallbackJobs;
      }

      final jobs = rawJobs
          .map((raw) => _mapJob(
                raw,
                skills: analysis.skills,
                targetRole: analysis.bestJobTitle,
                candidateYears: math.max(
                  analysis.experienceYears,
                  preferences?.experienceYears ?? 0,
                ),
              ))
          .whereType<JobMatchModel>()
          .toList()
        ..sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));

      if (jobs.isEmpty) return fallbackJobs;
      if (_cache.length >= _maxCacheEntries && !_cache.containsKey(cacheKey)) {
        _cache.remove(_cache.keys.first);
      }
      _cache[cacheKey] = jobs;
      return jobs;
    } catch (error) {
      debugPrint('[JSearchJobsRepository] Falling back to local jobs: $error');
      return fallbackJobs;
    }
  }

  static const _countryNames = {
    'eg': 'Egypt',
    'sa': 'Saudi Arabia',
    'ae': 'United Arab Emirates',
  };

  /// Keeps the English part of a mixed title, which JSearch matches best:
  /// "مطور Flutter (Mobile)" becomes "Flutter Mobile".
  String _searchableRole(String title) {
    final words = RegExp(r'[A-Za-z][A-Za-z0-9+#./-]*')
        .allMatches(title)
        .map((match) => match.group(0)!)
        .take(4)
        .toList();
    return words.isEmpty ? title : words.join(' ');
  }

  String _buildQuery(
    ResumeAnalysisModel analysis,
    CareerPreferencesModel? preferences,
    String searchCity,
  ) {
    final role = _searchableRole(_clean(analysis.bestJobTitle));
    final location = searchCity.isEmpty ? 'Egypt' : searchCity;
    final skills = analysis.skills.take(3).toList();
    final cvTerm = role.isNotEmpty ? role : skills.join(' ');
    final preferredTrack = _clean(preferences?.track);
    final roleOrSkills = cvTerm.isEmpty ? preferredTrack : cvTerm;

    return roleOrSkills.isEmpty
        ? 'Software Developer in Egypt'
        : '$roleOrSkills in $location';
  }

  String _buildCacheKey(
    String query,
    ResumeAnalysisModel analysis,
    CareerPreferencesModel? preferences,
  ) {
    final normalizedQuery =
        query.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    final sortedSkills =
        analysis.skills.map((s) => s.toLowerCase().trim()).toList()..sort();
    final fingerprint = [
      analysis.bestJobTitle.toLowerCase().trim(),
      analysis.experienceYears.toString(),
      ...sortedSkills,
      preferences?.track.toLowerCase().trim() ?? '',
      preferences?.experienceLevel.toLowerCase().trim() ?? '',
      preferences?.experienceYears.toString() ?? '',
      preferences?.workType.toLowerCase().trim() ?? '',
      preferences?.preferredCity.toLowerCase().trim() ?? '',
    ].join('|');
    return '$normalizedQuery|$fingerprint';
  }

  Future<List<Map<String, dynamic>>> _requestRawJobs({
    required String query,
    required String countryCode,
    required String apiKey,
  }) async {
    final host = jsearchHost.trim().isEmpty
        ? 'jsearch.p.rapidapi.com'
        : jsearchHost.trim();
    final uri = Uri.https(host, '/search-v2', {
      'query': query,
      'country': countryCode,
      'num_pages': '1',
    });

    final response = await _client.get(uri, headers: {
      'X-RapidAPI-Key': apiKey,
      'X-RapidAPI-Host': host,
    }).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('JSearch returned HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      debugPrint(
        '[JSearchJobsRepository] Invalid response JSON; using local jobs.',
      );
      return const [];
    }

    final rawData = decoded['data'];
    final rawJobs = rawData is Map
        ? rawData['jobs']
        : (rawData is List ? rawData : decoded['jobs']);
    if (rawJobs is! List || rawJobs.isEmpty) {
      debugPrint(
        '[JSearchJobsRepository] No jobs found for "$query".',
      );
      return const [];
    }

    return rawJobs
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  ({String city, String countryCode}) _resolveSearchLocation(String? value) {
    final city = _clean(value);
    if (city.isEmpty) return (city: 'Egypt', countryCode: 'eg');

    const locations = <String, ({String city, String countryCode})>{
      'مصر': (city: 'Egypt', countryCode: 'eg'),
      'egypt': (city: 'Egypt', countryCode: 'eg'),
      'القاهرة': (city: 'Cairo', countryCode: 'eg'),
      'cairo': (city: 'Cairo', countryCode: 'eg'),
      'الإسكندرية': (city: 'Alexandria', countryCode: 'eg'),
      'الاسكندرية': (city: 'Alexandria', countryCode: 'eg'),
      'alexandria': (city: 'Alexandria', countryCode: 'eg'),
      'الجيزة': (city: 'Giza', countryCode: 'eg'),
      'giza': (city: 'Giza', countryCode: 'eg'),
      'المنصورة': (city: 'Mansoura', countryCode: 'eg'),
      'mansoura': (city: 'Mansoura', countryCode: 'eg'),
      'السعودية': (city: 'Saudi Arabia', countryCode: 'sa'),
      'saudi arabia': (city: 'Saudi Arabia', countryCode: 'sa'),
      'الرياض': (city: 'Riyadh', countryCode: 'sa'),
      'riyadh': (city: 'Riyadh', countryCode: 'sa'),
      'جدة': (city: 'Jeddah', countryCode: 'sa'),
      'jeddah': (city: 'Jeddah', countryCode: 'sa'),
      'مكة': (city: 'Mecca', countryCode: 'sa'),
      'mecca': (city: 'Mecca', countryCode: 'sa'),
      'المدينة': (city: 'Medina', countryCode: 'sa'),
      'medina': (city: 'Medina', countryCode: 'sa'),
      'الدمام': (city: 'Dammam', countryCode: 'sa'),
      'dammam': (city: 'Dammam', countryCode: 'sa'),
      'الإمارات': (city: 'United Arab Emirates', countryCode: 'ae'),
      'الامارات': (city: 'United Arab Emirates', countryCode: 'ae'),
      'uae': (city: 'United Arab Emirates', countryCode: 'ae'),
      'united arab emirates': (city: 'United Arab Emirates', countryCode: 'ae'),
      'دبي': (city: 'Dubai', countryCode: 'ae'),
      'dubai': (city: 'Dubai', countryCode: 'ae'),
      'أبوظبي': (city: 'Abu Dhabi', countryCode: 'ae'),
      'ابوظبي': (city: 'Abu Dhabi', countryCode: 'ae'),
      'abu dhabi': (city: 'Abu Dhabi', countryCode: 'ae'),
      'الشارقة': (city: 'Sharjah', countryCode: 'ae'),
      'sharjah': (city: 'Sharjah', countryCode: 'ae'),
    };

    return locations[city.toLowerCase()] ?? (city: city, countryCode: 'eg');
  }

  JobMatchModel? _mapJob(
    Map<String, dynamic> raw, {
    required List<String> skills,
    required String targetRole,
    required int candidateYears,
  }) {
    final rawTitle = _nonEmptyString(raw['job_title']);
    if (rawTitle == null) return null;
    // Some publishers leave stray quotes around the title.
    const junk = r'["“”„‟«»″\s\u200E\u200F\u202A-\u202E\u2066-\u2069]+';
    final title = rawTitle.replaceAll(RegExp('^$junk|$junk\$'), '');
    if (title.isEmpty) return null;

    final company = _nonEmptyString(raw['employer_name']) ??
        _nonEmptyString(raw['job_publisher']) ??
        '';
    final remote = raw['job_is_remote'] == true;
    final location = _extractLocation(raw, isRemote: remote);
    final employmentType = _extractEmploymentType(raw, isRemote: remote);
    final applyUrl = _extractApplyUrl(raw);
    final description = _nonEmptyString(raw['job_description']) ?? '';

    final match = computeMatchBreakdown(
      title: title,
      description: description,
      skills: skills,
      targetRole: targetRole,
    );

    final requiredYears = JobExperience.requiredYears(
      title: title,
      description: description,
    );
    final missingYears = JobExperience.missingYears(
      required: requiredYears,
      candidate: candidateYears,
    );

    return JobMatchModel(
      id: _nonEmptyString(raw['job_id']) ?? _nonEmptyString(raw['job_uid']),
      title: title,
      companyType: company,
      location: location,
      workType: employmentType,
      matchPercentage: JobExperience.adjustScore(
        match.score,
        missingYears: missingYears,
      ),
      matchReason: '',
      missingSkills: match.missingSkills,
      matchedSkills: match.matchedSkills,
      logoUrl: _nonEmptyString(raw['employer_logo']),
      description: description,
      applyUrl: applyUrl,
      isRemote: remote,
      isRealJob: true,
      requiredExperienceYears: requiredYears,
      missingExperienceYears: missingYears,
    );
  }

  String _extractLocation(
    Map<String, dynamic> raw, {
    required bool isRemote,
  }) {
    final direct = _nonEmptyString(raw['job_location']);
    if (direct != null) {
      // JSearch may append the publisher: "Cairo • via Bayt.com".
      final place = direct.split('•').first.trim();
      if (place.isNotEmpty) return place;
    }

    final joined = [
      _nonEmptyString(raw['job_city']),
      _nonEmptyString(raw['job_country']),
    ].whereType<String>().join(', ');

    if (joined.isNotEmpty) return joined;
    return isRemote ? 'Remote' : 'Egypt';
  }

  String _extractEmploymentType(
    Map<String, dynamic> raw, {
    required bool isRemote,
  }) {
    final direct = _nonEmptyString(raw['job_employment_type']);
    if (direct != null) return direct;

    final types = raw['job_employment_types'];
    if (types is List && types.isNotEmpty) {
      final first = _nonEmptyString(types.first);
      if (first != null) return first;
    }
    return isRemote ? 'Remote' : '';
  }

  String? _extractApplyUrl(Map<String, dynamic> raw) {
    final direct = _nonEmptyString(raw['job_apply_link']);
    if (direct != null) return direct;

    final applyOptions = raw['apply_options'];
    if (applyOptions is List &&
        applyOptions.isNotEmpty &&
        applyOptions.first is Map) {
      return _nonEmptyString((applyOptions.first as Map)['apply_link']);
    }
    return null;
  }

  @visibleForTesting
  ({int score, List<String> matchedSkills, List<String> missingSkills})
      computeMatchBreakdown({
    required String title,
    required String description,
    required List<String> skills,
    required String targetRole,
  }) {
    final searchable = '$title $description';
    final requiredSkills = LocalResumeAnalyzer.skillKeywords.entries
        .where((entry) =>
            entry.value.any((term) => _containsSkill(searchable, term)))
        .map((entry) => entry.key)
        .toList();
    final normalizedCvSkills = _canonicalSkills(skills);
    final matched = requiredSkills.where(normalizedCvSkills.contains).toList();
    final missing = requiredSkills
        .where((skill) => !normalizedCvSkills.contains(skill))
        .toList();

    final roleWords = targetRole
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 2)
        .toList();
    final titleLower = title.toLowerCase();
    final roleScore =
        roleWords.any((word) => titleLower.contains(word)) ? 40 : 0;
    final skillScore = requiredSkills.isEmpty
        ? 0
        : (matched.length * 60 / requiredSkills.length).round();

    return (
      score: (roleScore + skillScore).clamp(0, 100),
      matchedSkills: matched,
      missingSkills: missing,
    );
  }

  Set<String> _canonicalSkills(List<String> skills) {
    // The AI may combine skills, such as "Flutter & Dart" or
    // "REST API integration", so look for whole terms inside each one.
    final normalized =
        skills.map((skill) => skill.trim().toLowerCase()).toSet();
    return LocalResumeAnalyzer.skillKeywords.entries
        .where((entry) =>
            normalized.contains(entry.key.toLowerCase()) ||
            entry.value.any((term) =>
                normalized.any((skill) => _containsSkill(skill, term))))
        .map((entry) => entry.key)
        .toSet();
  }

  String? _nonEmptyString(dynamic item) {
    if (item is String && item.trim().isNotEmpty) return item.trim();
    return null;
  }

  String _clean(String? value) => value?.trim() ?? '';

  bool _containsSkill(String text, String skill) {
    final normalized = skill.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    final pattern = RegExp(
      '(?<![a-z0-9])${RegExp.escape(normalized)}(?![a-z0-9])',
      caseSensitive: false,
    );
    return pattern.hasMatch(text);
  }

  void close() => _client.close();
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/jsearch_config.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../../resume_matching/models/resume_analysis_model.dart';

/// Loads real jobs from JSearch v5 and keeps results in memory for this session.
class JSearchJobsRepository {
  JSearchJobsRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, List<JobMatchModel>> _cache = {};

  Future<List<JobMatchModel>> fetchJobs({
    required ResumeAnalysisModel analysis,
    required CareerPreferencesModel? preferences,
    required List<JobMatchModel> fallbackJobs,
  }) async {
    final apiKey = jsearchApiKey.trim();
    if (apiKey.isEmpty) {
      debugPrint(
        '[JSearchJobsRepository] JSEARCH_API_KEY is empty; using local jobs.',
      );
      return fallbackJobs;
    }

    final query = _buildQuery(analysis, preferences);
    final cacheKey = _buildCacheKey(query, analysis, preferences);
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    try {
      var rawJobs = await _requestRawJobs(query: query, apiKey: apiKey);
      final widerQuery = _buildWiderQuery(analysis);
      if (rawJobs.isEmpty && widerQuery != query) {
        rawJobs = await _requestRawJobs(query: widerQuery, apiKey: apiKey);
      }
      // Fallback jobs are not cached, so the next refresh searches again.
      if (rawJobs.isEmpty) return fallbackJobs;

      final jobs = rawJobs
          .map((raw) => _mapJob(
                raw,
                skills: analysis.skills,
                targetRole: analysis.bestJobTitle,
                preferences: preferences,
              ))
          .whereType<JobMatchModel>()
          .toList()
        ..sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));

      if (jobs.isEmpty) return fallbackJobs;
      _cache[cacheKey] = jobs;
      return jobs;
    } catch (error) {
      debugPrint('[JSearchJobsRepository] Falling back to local jobs: $error');
      return fallbackJobs;
    }
  }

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

  /// Second attempt when the first search finds nothing: all of Egypt.
  String _buildWiderQuery(ResumeAnalysisModel analysis) {
    final role = _searchableRole(_clean(analysis.bestJobTitle));
    return '${role.isEmpty ? 'Software Developer' : role} in Egypt';
  }

  String _buildQuery(
    ResumeAnalysisModel analysis,
    CareerPreferencesModel? preferences,
  ) {
    final role = _searchableRole(_clean(analysis.bestJobTitle));
    final city = _clean(preferences?.preferredCity);
    final location = city.isEmpty ? 'Egypt' : city;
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
    ].join('|');
    return '$normalizedQuery|$fingerprint';
  }

  Future<List<Map<String, dynamic>>> _requestRawJobs({
    required String query,
    required String apiKey,
  }) async {
    final host = jsearchHost.trim().isEmpty
        ? 'jsearch.p.rapidapi.com'
        : jsearchHost.trim();
    final uri = Uri.https(host, '/search-v2', {
      'query': query,
      'country': 'eg',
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

  JobMatchModel? _mapJob(
    Map<String, dynamic> raw, {
    required List<String> skills,
    required String targetRole,
    required CareerPreferencesModel? preferences,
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

    final match = _computeMatchBreakdown(
      title: title,
      description: description,
      skills: skills,
      targetRole: targetRole,
      preferences: preferences,
    );

    return JobMatchModel(
      id: _nonEmptyString(raw['job_id']) ?? _nonEmptyString(raw['job_uid']),
      title: title,
      companyType: company,
      location: location,
      workType: employmentType,
      matchPercentage: match.score,
      matchReason: '',
      missingSkills: match.missingSkills,
      matchedSkills: match.matchedSkills,
      logoUrl: _nonEmptyString(raw['employer_logo']),
      description: description,
      applyUrl: applyUrl,
      isRemote: remote,
      isRealJob: true,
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

  ({int score, List<String> matchedSkills, List<String> missingSkills})
      _computeMatchBreakdown({
    required String title,
    required String description,
    required List<String> skills,
    required String targetRole,
    required CareerPreferencesModel? preferences,
  }) {
    final searchable = '$title $description'.toLowerCase();
    final matched =
        skills.where((skill) => _containsSkill(searchable, skill)).toList();

    final preferenceTerms = <String>{
      targetRole,
      if (preferences?.track.trim().isNotEmpty == true) preferences!.track,
      if (preferences?.workType.trim().isNotEmpty == true)
        preferences!.workType,
    }.where((term) => term.trim().isNotEmpty).toList();

    final preferenceMatches = preferenceTerms
        .where((term) => _containsSkill(searchable, term))
        .toList();

    final roleWords = targetRole
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 2)
        .toList();
    final titleLower = title.toLowerCase();
    final roleScore =
        roleWords.any((word) => titleLower.contains(word)) ? 40 : 0;
    final skillScore =
        skills.isEmpty ? 0 : (matched.length * 60 / skills.length).round();
    final preferenceBonus = preferenceMatches.length * 5;

    return (
      score: (roleScore + skillScore + preferenceBonus).clamp(0, 100),
      matchedSkills: {...matched, ...preferenceMatches}.toList(),
      missingSkills: skills.where((skill) => !matched.contains(skill)).toList(),
    );
  }

  String? _nonEmptyString(dynamic item) {
    if (item is String && item.trim().isNotEmpty) return item.trim();
    return null;
  }

  String _clean(String? value) => value?.trim() ?? '';

  bool _containsSkill(String text, String skill) {
    final normalized = skill.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return text.contains(normalized);
  }

  void close() => _client.close();
}

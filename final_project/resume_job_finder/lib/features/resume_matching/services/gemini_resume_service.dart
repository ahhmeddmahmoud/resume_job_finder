import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../../../core/config/gemini_config.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../models/resume_analysis_model.dart';
import 'local_resume_analyzer.dart';

/// Calls Gemini AI with a model fallback chain to analyze a CV and match jobs.
/// Falls back automatically to [LocalResumeAnalyzer] if all Gemini calls fail.
class GeminiResumeService {
  GeminiResumeService({
    String? apiKey,
    List<String>? modelFallbackChain,
    LocalResumeAnalyzer? localAnalyzer,
  })  : _apiKey = apiKey ?? geminiApiKey,
        _models = modelFallbackChain ?? geminiModelFallbackChain,
        _localAnalyzer = localAnalyzer ?? const LocalResumeAnalyzer();

  final String _apiKey;
  final List<String> _models;
  final LocalResumeAnalyzer _localAnalyzer;
  String? _preferredModel;

  Future<ResumeAnalysisModel> analyzeResume({
    required String fileName,
    required String resumeText,
    CareerPreferencesModel? preferences,
  }) async {
    if (_apiKey.trim().isEmpty) {
      debugPrint(
        '[GeminiResumeService] GEMINI_API_KEY is empty; using the local analyzer.',
      );
      return _localAnalyzer.analyze(
        fileName: fileName,
        resumeText: resumeText,
        preferences: preferences,
      );
    }

    final prompt = _buildPrompt(
      resumeText: resumeText,
      preferences: preferences,
    );

    final orderedModels = <String>[
      if (_preferredModel != null) _preferredModel!,
      ..._models.where((m) => m != _preferredModel),
    ];

    Object? lastError;
    const totalTimeout = Duration(seconds: 40);
    const attemptTimeout = Duration(seconds: 15);
    final stopwatch = Stopwatch()..start();
    // Models that were only busy get more tries after a short wait.
    final overloaded = <String>[];
    for (var round = 0; round < 3; round++) {
      final candidates = round == 0 ? orderedModels : [...overloaded];
      if (candidates.isEmpty) break;
      if (round > 0) {
        final wait = Duration(seconds: 3 * round);
        if (stopwatch.elapsed + wait >= totalTimeout) break;
        await Future<void>.delayed(wait);
        overloaded.clear();
      }
      for (final modelName in candidates) {
        final remaining = totalTimeout - stopwatch.elapsed;
        if (remaining <= Duration.zero) break;
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: _apiKey,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
            ),
          );

          final response =
              await model.generateContent([Content.text(prompt)]).timeout(
            remaining < attemptTimeout ? remaining : attemptTimeout,
          );
          final rawText = response.text?.trim();
          if (rawText == null || rawText.isEmpty) {
            throw FormatException('استجابة فارغة من النموذج $modelName');
          }

          final decoded = _decodeJson(rawText);
          _preferredModel = modelName;
          final analysis = ResumeAnalysisModel.fromJson(
            {
              ...decoded,
              'isLocalFallback': false,
              'usedModel': modelName,
            },
            fileName: fileName,
          );
          if (analysis.skills.isEmpty && resumeText.trim().isNotEmpty) {
            final localAnalysis = _localAnalyzer.analyze(
              fileName: fileName,
              resumeText: resumeText,
              preferences: preferences,
            );
            if (localAnalysis.skills.isNotEmpty) return localAnalysis;
          }
          return analysis;
        } catch (e, stackTrace) {
          lastError = e;
          if (_isOverloaded(e)) overloaded.add(modelName);
          debugPrint(
            '[GeminiResumeService] Model "$modelName" failed: $e\n$stackTrace',
          );
          if (stopwatch.elapsed >= totalTimeout) break;
        }
      }
    }

    debugPrint(
      '[GeminiResumeService] All Gemini models (${orderedModels.join(', ')}) failed. '
      'Last error: $lastError. Switching to LocalResumeAnalyzer.',
    );
    return _localAnalyzer.analyze(
      fileName: fileName,
      resumeText: resumeText,
      preferences: preferences,
    );
  }

  /// Gemini answers 503 when a model is busy. It usually clears in seconds.
  bool _isOverloaded(Object error) {
    final message = error.toString();
    return message.contains('[503]') || message.contains('UNAVAILABLE');
  }

  Map<String, dynamic> _decodeJson(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('تنسيق JSON غير صالح من Gemini.');
    }
    return decoded;
  }

  String _buildPrompt({
    required String resumeText,
    CareerPreferencesModel? preferences,
  }) {
    final prefsSection = preferences == null
        ? 'لم يحدد المستخدم تفضيلات مهنية بعد.'
        : '''
- التخصص المطلوب: ${preferences.track}
- مستوى الخبرة: ${preferences.experienceLevel}
- سنوات الخبرة: ${preferences.experienceYears}
- نوع العمل المفضل: ${preferences.workType}
- المدينة المفضلة: ${preferences.preferredCity}
''';

    return '''
أنت خبير توظيف ومحلل سير ذاتية تقنية.
قم بتحليل نص السيرة الذاتية التالي ومطابقته مع تفضيلات المستخدم، وأعد النتيجة بصيغة JSON فقط بدون أي نص إضافي أو Markdown.

تفضيلات المستخدم:
$prefsSection

نص السيرة الذاتية:
"""
$resumeText
"""

أعد كائن JSON بالبنية التالية تمامًا:
{
  "bestJobTitle": "Short English job title",
  "experienceYears": 2,
  "matchPercentage": 85,
  "skillsScore": 0,
  "experienceScore": 0,
  "clarityScore": 0,
  "summary": "ملخص احترافي قصير عن المرشح بالعربية (سطران كحد أقصى)",
  "skills": ["Skill 1", "Skill 2"],
  "matchedSkills": ["Skill 1", "Skill 2"],
  "strengths": ["نقطة قوة 1", "نقطة قوة 2"],
  "missingSkills": ["مهارة ناقصة 1", "مهارة ناقصة 2"],
  "recommendedJobs": [
    {
      "title": "Job Title",
      "companyType": "نوع الشركة أو القطاع",
      "location": "المدينة أو Remote",
      "workType": "Full-time / Remote / Hybrid",
      "matchPercentage": 88,
      "matchReason": "سبب التوافق بالعربية بشكل مختصر وواضح",
      "missingSkills": ["مهارة ناقصة إن وجدت"]
    }
  ]
}

الشروط:
- استخرج التخصص الأساسي من السيرة نفسها (المسمى والخبرة والمشاريع والمهارات). استخدم تفضيلات المستخدم لترتيب النتائج فقط، ولا تجعلها تستبدل تخصصًا واضحًا في السيرة.
- اكتب bestJobTitle بالإنجليزية فقط، بمسمى قصير وشائع من كلمتين إلى ثلاث (مثل "Backend Developer")، بدون أقواس أو مستوى خبرة، لأنه يُستخدم في البحث عن الوظائف.
- أدرج في skills المهارات المذكورة فعليًا في السيرة فقط، ولا تخترع مهارات غير موجودة.
- قيّم الدرجات الثلاث التالية من 0 إلى 100 بناءً على هذه السيرة فعليًا، وكن واقعيًا وغير مجامل:
  - skillsScore: مدى تغطية مهارات السيرة لما يتطلبه المسمى bestJobTitle.
  - experienceScore: قوة الخبرة العملية والمشاريع مقارنة بمستوى الخبرة المطلوب.
  - clarityScore: وضوح نص السيرة وترتيب أقسامه واكتمال معلوماته. لا تحكم على التصميم أو الشكل لأنك ترى النص فقط.
- أعد من 4 إلى 6 وظائف في recommendedJobs مرتبة تنازليًا حسب matchPercentage (من 0 إلى 100).
- اعتمد فقط على المعلومات الموجودة في السيرة الذاتية وتفضيلات المستخدم.
''';
  }
}

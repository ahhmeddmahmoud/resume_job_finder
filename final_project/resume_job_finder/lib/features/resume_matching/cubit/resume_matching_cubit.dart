import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../../jobs/data/jsearch_jobs_repository.dart';
import '../data/resume_matching_repository.dart';
import '../models/resume_analysis_model.dart';
import '../services/gemini_resume_service.dart';
import '../services/pdf_text_extractor_service.dart';
import 'resume_matching_state.dart';

class ResumeMatchingCubit extends Cubit<ResumeMatchingState> {
  ResumeMatchingCubit({
    required PdfTextExtractorService pdfExtractor,
    required GeminiResumeService geminiService,
    required ResumeMatchingRepository repository,
    required JSearchJobsRepository jobsRepository,
    required FirebaseAuth firebaseAuth,
    required LocalStorageService storage,
  })  : _pdfExtractor = pdfExtractor,
        _geminiService = geminiService,
        _repository = repository,
        _jobsRepository = jobsRepository,
        _firebaseAuth = firebaseAuth,
        _storage = storage,
        super(const ResumeMatchingState()) {
    _activeUid = _firebaseAuth.currentUser?.uid;
    _authSubscription = _firebaseAuth.authStateChanges().listen(_onAuthChanged);
  }

  final PdfTextExtractorService _pdfExtractor;
  final GeminiResumeService _geminiService;
  final ResumeMatchingRepository _repository;
  final JSearchJobsRepository _jobsRepository;
  final FirebaseAuth _firebaseAuth;
  final LocalStorageService _storage;
  StreamSubscription<User?>? _authSubscription;
  String? _activeUid;

  PickedPdfResult? _lastPickedPdf;
  String? get selectedFileName => _lastPickedPdf?.fileName;

  String _tr(String ar, String en) =>
      AppStrings.forLocaleCode(_storage.localeCode).tr(ar, en);

  bool _isStaleSession(String? uid) =>
      isClosed || _firebaseAuth.currentUser?.uid != uid;

  void _onAuthChanged(User? user) {
    final uid = user?.uid;
    if (uid == _activeUid) return;
    _activeUid = uid;
    _lastPickedPdf = null;
    emit(const ResumeMatchingState());
    if (uid != null) unawaited(loadLatestAnalysis());
  }

  Future<void> loadLatestAnalysis() async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      if (!isClosed) emit(const ResumeMatchingState());
      return;
    }
    try {
      final latest = await _repository.getLatestAnalysisResult();
      if (_isStaleSession(uid) || latest == null) return;
      emit(
        ResumeMatchingState(
          status: ResumeMatchingStatus.loaded,
          analysis: latest,
          progressPercent: 100,
          currentStepIndex: 3,
        ),
      );
    } catch (_) {
      // Ignore initial cache load errors.
    }
  }

  /// Picks a PDF, extracts text locally, and returns true if a valid file was picked.
  Future<bool> pickPdfFile() async {
    final uid = _firebaseAuth.currentUser?.uid;
    _emitStep(_tr('جارٍ قراءة ملف PDF محليًا...', 'Reading the PDF locally...'),
        18, 0);

    try {
      final picked = await _pdfExtractor.pickAndExtractPdfText();
      if (_isStaleSession(uid)) return false;

      if (picked == null) {
        _restoreIdleState();
        return false;
      }

      _lastPickedPdf = picked;
      _restoreIdleState();
      return true;
    } on FormatException catch (e) {
      if (_isStaleSession(uid)) return false;
      _emitError(_storage.localeCode == 'ar'
          ? e.message
          : 'Could not read this PDF. Choose a readable, text-based PDF under 10 MB.');
      return false;
    } catch (e) {
      if (_isStaleSession(uid)) return false;
      _emitError(_tr('تعذر قراءة ملف PDF. حاول اختيار الملف مرة أخرى.',
          'Could not read the PDF. Please select it again.'));
      return false;
    }
  }

  /// Re-fetches live jobs for the current analysis (pull-to-refresh).
  Future<void> refreshJobs() async {
    final current = state.analysis;
    final uid = _firebaseAuth.currentUser?.uid;
    if (current == null) return;
    try {
      final preferences = await _repository.getUserCareerPreferences();
      if (_isStaleSession(uid)) return;

      final jobs = await _jobsRepository.fetchJobs(
        analysis: current,
        preferences: preferences,
        fallbackJobs: current.recommendedJobs,
        forceRefresh: true,
      );
      if (_isStaleSession(uid)) return;

      final updated = current.copyWith(recommendedJobs: jobs);
      emit(state.copyWith(analysis: updated));
      final saved = await _repository.saveAnalysisResult(updated);
      if (!isClosed) {
        emit(state.copyWith(saveWarning: !saved));
      }
    } catch (_) {
      if (!_isStaleSession(uid)) {
        emit(state.copyWith(
          errorMessage: _tr(
            'تعذر تحديث الوظائف. تعرض القائمة النتائج السابقة.',
            'Could not refresh jobs. The previous results are still shown.',
          ),
        ));
      }
    }
  }

  /// Runs the CV analysis, live job search, and persistence pipeline.
  Future<void> runAnalysisPipeline() async {
    final activePdf = await _ensurePickedPdf();
    if (activePdf == null) return;

    final uid = _firebaseAuth.currentUser?.uid;
    try {
      _emitStep(
          _tr('تجهيز نص السيرة الذاتية...', 'Preparing resume text...'), 24, 0);
      final preferences = await _repository.getUserCareerPreferences();
      if (_isStaleSession(uid)) return;

      final enriched = await _analyzeAndEnrich(activePdf, preferences, uid);
      if (enriched == null || _isStaleSession(uid)) return;

      _emitStep(
          _tr('حفظ النتائج في Cloud Firestore...',
              'Saving results to Cloud Firestore...'),
          92,
          3);
      final saved = await _repository.saveAnalysisResult(enriched);
      if (_isStaleSession(uid)) return;

      emit(
        ResumeMatchingState(
          status: ResumeMatchingStatus.loaded,
          analysis: enriched,
          progressPercent: 100,
          currentStepIndex: 3,
          saveWarning: !saved,
        ),
      );
    } catch (e) {
      if (_isStaleSession(uid)) return;
      _emitError(_tr('تعذر تحليل السيرة الذاتية. حاول مرة أخرى.',
          'Resume analysis failed. Please try again.'));
    }
  }

  Future<PickedPdfResult?> _ensurePickedPdf() async {
    if (_lastPickedPdf != null) return _lastPickedPdf;
    final ok = await pickPdfFile();
    if (!ok) return null;
    return _lastPickedPdf;
  }

  Future<ResumeAnalysisModel?> _analyzeAndEnrich(
    PickedPdfResult activePdf,
    CareerPreferencesModel? preferences,
    String? uid,
  ) async {
    _emitStep(
      _tr(
        'تحليل المهارات والتخصص باستخدام Gemini أو المحلل المحلي...',
        'Analyzing skills and job track with Gemini or the local analyzer...',
      ),
      48,
      1,
    );
    final analysis = await _geminiService.analyzeResume(
      fileName: activePdf.fileName,
      resumeText: activePdf.extractedText,
      preferences: preferences,
    );
    if (_isStaleSession(uid)) return null;

    _emitStep(
        _tr('البحث عن وظائف مناسبة عبر JSearch...',
            'Searching for suitable jobs with JSearch...'),
        70,
        2);
    final jobs = await _jobsRepository.fetchJobs(
      analysis: analysis,
      preferences: preferences,
      fallbackJobs: analysis.recommendedJobs,
    );
    if (_isStaleSession(uid)) return null;

    return analysis.copyWith(recommendedJobs: jobs);
  }

  void _emitStep(String message, int progressPercent, int stepIndex) {
    emit(
      state.copyWith(
        status: ResumeMatchingStatus.loading,
        loadingMessage: message,
        progressPercent: progressPercent,
        currentStepIndex: stepIndex,
        errorMessage: null,
        clearErrorMessage: true,
      ),
    );
  }

  void _restoreIdleState() {
    emit(
      state.copyWith(
        status: state.analysis != null
            ? ResumeMatchingStatus.loaded
            : ResumeMatchingStatus.initial,
        loadingMessage: null,
        progressPercent: 0,
        currentStepIndex: 0,
        errorMessage: null,
        clearErrorMessage: true,
      ),
    );
  }

  void _emitError(String message) {
    emit(
      state.copyWith(
        status: ResumeMatchingStatus.error,
        loadingMessage: null,
        errorMessage: message,
      ),
    );
  }

  Future<void> pickAndAnalyzeResume() async {
    final ok = await pickPdfFile();
    if (!ok) return;
    await runAnalysisPipeline();
  }

  Future<bool> deleteCv() async {
    final uid = _firebaseAuth.currentUser?.uid;
    _lastPickedPdf = null;
    try {
      await _repository.clearAnalysisResult();
      if (_isStaleSession(uid)) return false;
      emit(
        const ResumeMatchingState(
          status: ResumeMatchingStatus.initial,
          progressPercent: 0,
          currentStepIndex: 0,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    await super.close();
  }
}

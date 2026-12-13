import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  })  : _pdfExtractor = pdfExtractor,
        _geminiService = geminiService,
        _repository = repository,
        _jobsRepository = jobsRepository,
        _firebaseAuth = firebaseAuth,
        super(const ResumeMatchingState()) {
    _activeUid = _firebaseAuth.currentUser?.uid;
    _authSubscription = _firebaseAuth.authStateChanges().listen(_onAuthChanged);
  }

  final PdfTextExtractorService _pdfExtractor;
  final GeminiResumeService _geminiService;
  final ResumeMatchingRepository _repository;
  final JSearchJobsRepository _jobsRepository;
  final FirebaseAuth _firebaseAuth;
  StreamSubscription<User?>? _authSubscription;
  String? _activeUid;

  PickedPdfResult? _lastPickedPdf;
  String? get selectedFileName => _lastPickedPdf?.fileName;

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
    _emitStep('جارٍ قراءة ملف PDF محليًا...', 18, 0);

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
      _emitError(e.message);
      return false;
    } catch (e) {
      if (_isStaleSession(uid)) return false;
      _emitError(e.toString().replaceFirst('Exception: ', ''));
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
      // Keep the old jobs if the refresh fails.
    }
  }

  /// Runs the CV analysis, live job search, and persistence pipeline.
  Future<void> runAnalysisPipeline() async {
    final activePdf = await _ensurePickedPdf();
    if (activePdf == null) return;

    final uid = _firebaseAuth.currentUser?.uid;
    try {
      _emitStep('تجهيز نص السيرة الذاتية...', 24, 0);
      final preferences = await _repository.getUserCareerPreferences();
      if (_isStaleSession(uid)) return;

      final enriched = await _analyzeAndEnrich(activePdf, preferences, uid);
      if (enriched == null || _isStaleSession(uid)) return;

      _emitStep('حفظ النتائج في Cloud Firestore...', 92, 3);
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
      _emitError(e.toString().replaceFirst('Exception: ', ''));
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
      'تحليل المهارات والتخصص باستخدام Gemini أو المحلل المحلي...',
      48,
      1,
    );
    final analysis = await _geminiService.analyzeResume(
      fileName: activePdf.fileName,
      resumeText: activePdf.extractedText,
      preferences: preferences,
    );
    if (_isStaleSession(uid)) return null;

    _emitStep('البحث عن وظائف مناسبة عبر JSearch...', 70, 2);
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

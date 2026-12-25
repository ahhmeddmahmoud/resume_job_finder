import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/network/backend_client.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../../jobs/data/job_search_repository.dart';
import '../data/resume_matching_repository.dart';
import '../models/resume_analysis_model.dart';
import '../services/pdf_text_extractor_service.dart';
import '../services/resume_analysis_service.dart';
import 'resume_matching_state.dart';

class ResumeMatchingCubit extends Cubit<ResumeMatchingState> {
  ResumeMatchingCubit({
    required PdfTextExtractorService pdfExtractor,
    required ResumeAnalysisService analysisService,
    required ResumeMatchingRepository repository,
    required JobSearchRepository jobsRepository,
    required FirebaseAuth firebaseAuth,
    required LocalStorageService storage,
  })  : _pdfExtractor = pdfExtractor,
        _analysisService = analysisService,
        _repository = repository,
        _jobsRepository = jobsRepository,
        _firebaseAuth = firebaseAuth,
        _storage = storage,
        super(const ResumeMatchingState()) {
    _activeUid = _firebaseAuth.currentUser?.uid;
    _authSubscription = _firebaseAuth.authStateChanges().listen(_onAuthChanged);
  }

  final PdfTextExtractorService _pdfExtractor;
  final ResumeAnalysisService _analysisService;
  final ResumeMatchingRepository _repository;
  final JobSearchRepository _jobsRepository;
  final FirebaseAuth _firebaseAuth;
  final LocalStorageService _storage;
  StreamSubscription<User?>? _authSubscription;
  String? _activeUid;

  PickedPdfResult? _lastPickedPdf;
  String? get selectedFileName => _lastPickedPdf?.fileName;

  /// Text of the PDF, only until the app closes.
  String? get selectedText => _lastPickedPdf?.extractedText;

  AppStrings get _strings => AppStrings.forLocaleCode(_storage.localeCode);

  String _tr(String ar, String en) => _strings.tr(ar, en);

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
      );
      if (_isStaleSession(uid)) return;

      final updated = current.copyWith(recommendedJobs: jobs);
      emit(state.copyWith(analysis: updated, clearErrorMessage: true));
      final saved = await _repository.saveAnalysisResult(updated);
      if (!isClosed) {
        emit(state.copyWith(saveWarning: !saved));
      }
    } catch (error) {
      if (!_isStaleSession(uid)) {
        emit(state.copyWith(
          errorMessage: _strings.serverError(
            error is BackendException ? error.code : BackendException.badAnswer,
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

      final analysis = await _analyze(activePdf, preferences);
      if (_isStaleSession(uid)) return;

      // The analysis is still worth showing when the job search fails.
      String? jobsError;
      var enriched = analysis;
      try {
        enriched = analysis.copyWith(
          recommendedJobs: await _findJobs(analysis, preferences),
        );
      } on BackendException catch (error) {
        jobsError = _strings.serverError(error.code);
      }
      if (_isStaleSession(uid)) return;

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
          errorMessage: jobsError,
          saveWarning: !saved,
        ),
      );
    } on BackendException catch (error) {
      if (_isStaleSession(uid)) return;
      _emitError(_strings.serverError(error.code));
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

  Future<ResumeAnalysisModel> _analyze(
    PickedPdfResult activePdf,
    CareerPreferencesModel? preferences,
  ) {
    _emitStep(
      _tr('تحليل المهارات والتخصص...', 'Analyzing skills and profession...'),
      48,
      1,
    );
    return _analysisService.analyzeResume(
      fileName: activePdf.fileName,
      resumeText: activePdf.extractedText,
      languageCode: _storage.localeCode,
      preferences: preferences,
    );
  }

  Future<List<JobMatchModel>> _findJobs(
    ResumeAnalysisModel analysis,
    CareerPreferencesModel? preferences,
  ) {
    _emitStep(
      _tr('البحث عن وظائف مناسبة...', 'Searching for suitable jobs...'),
      70,
      2,
    );
    return _jobsRepository.fetchJobs(
      analysis: analysis,
      preferences: preferences,
    );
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

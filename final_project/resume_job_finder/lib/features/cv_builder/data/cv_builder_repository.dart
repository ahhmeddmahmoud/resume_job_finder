import '../../../core/network/backend_client.dart';
import '../../../core/storage/local_storage_service.dart';
import '../models/cv_document.dart';

/// Keeps the CV on this phone, and asks the JobMatch server for AI help.
class CvBuilderRepository {
  const CvBuilderRepository(this._backend, this._storage);

  final BackendClient _backend;
  final LocalStorageService _storage;

  CvDocument? load() {
    final json = _storage.cvDocumentJson;
    return json == null ? null : CvDocument.fromJson(json);
  }

  Future<void> save(CvDocument cv) => _storage.saveCvDocumentJson(cv.toJson());

  Future<void> delete() => _storage.clearCvDocumentJson();

  /// An empty CV with what the account already knows.
  CvDocument startEmpty() {
    final name = _storage.userName ?? '';
    final isLatin = RegExp(r"^[A-Za-z .'-]+$").hasMatch(name);
    return CvDocument(
      name: isLatin ? name : '',
      email: _storage.userEmail ?? '',
    );
  }

  /// Splits the text of an existing CV into parts. Throws a [BackendException].
  Future<CvDocument> importCv(String resumeText) async {
    final answer = await _backend.post('/v1/cv/import', {
      'resumeText': resumeText,
    });
    return CvDocument.fromJson(answer);
  }

  /// Suggests English wording for [notes]. Throws a [BackendException].
  Future<List<String>> suggest({
    required String part,
    String notes = '',
    String title = '',
    String place = '',
    List<String> avoid = const [],
    CvDocument? cv,
  }) async {
    final answer = await _backend.post('/v1/cv/wording', {
      'part': part,
      'notes': notes,
      'title': title,
      'place': place,
      'avoid': avoid,
      if (cv != null) 'cv': cv.toFactsJson(),
    });
    final lines = answer['lines'];
    if (lines is! List || lines.isEmpty) {
      throw const BackendException(BackendException.badAnswer);
    }
    return lines.whereType<String>().toList();
  }
}

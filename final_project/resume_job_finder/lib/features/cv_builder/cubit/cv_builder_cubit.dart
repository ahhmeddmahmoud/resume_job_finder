import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/backend_client.dart';
import '../data/cv_builder_repository.dart';
import '../models/cv_document.dart';

class CvBuilderState extends Equatable {
  const CvBuilderState({this.cv, this.isImporting = false, this.error});

  /// Null until the person starts a CV.
  final CvDocument? cv;
  final bool isImporting;

  /// Code of the last import that failed.
  final String? error;

  @override
  List<Object?> get props => [cv, isImporting, error];
}

/// The CV being written. Every change is saved on the phone at once.
class CvBuilderCubit extends Cubit<CvBuilderState> {
  CvBuilderCubit(this._repository) : super(const CvBuilderState());

  final CvBuilderRepository _repository;

  CvDocument get cv => state.cv ?? const CvDocument();

  void load() => emit(CvBuilderState(cv: _repository.load()));

  Future<void> startEmpty() => save(_repository.startEmpty());

  Future<void> save(CvDocument cv) async {
    emit(CvBuilderState(cv: cv));
    await _repository.save(cv);
  }

  Future<void> delete() async {
    emit(const CvBuilderState());
    await _repository.delete();
  }

  Future<void> importCv(String resumeText) async {
    if (state.isImporting) return;
    emit(const CvBuilderState(isImporting: true));
    try {
      final cv = await _repository.importCv(resumeText);
      if (!isClosed) await save(cv);
    } on BackendException catch (error) {
      if (!isClosed) emit(CvBuilderState(error: error.code));
    }
  }

  /// Changes the entry at [index], adds one when it is null, and removes it
  /// when nothing is left in it.
  Future<void> saveEntry(CvPart part, int? index, CvEntry entry) {
    final entries = [...cv.entriesOf(part)];
    if (index != null) entries.removeAt(index);
    if (!entry.isEmpty) entries.insert(index ?? entries.length, entry);
    return save(cv.withEntries(part, entries));
  }

  Future<void> moveEntryUp(CvPart part, int index) {
    final entries = [...cv.entriesOf(part)];
    entries.insert(index - 1, entries.removeAt(index));
    return save(cv.withEntries(part, entries));
  }

  Future<List<String>> suggest({
    required String part,
    String notes = '',
    String title = '',
    String place = '',
    List<String> avoid = const [],
  }) {
    return _repository.suggest(
      part: part,
      notes: notes,
      title: title,
      place: place,
      avoid: avoid,
      cv: part == CvPart.summary.name ? cv : null,
    );
  }
}

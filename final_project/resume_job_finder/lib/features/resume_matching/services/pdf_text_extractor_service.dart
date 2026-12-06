import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PickedPdfResult {
  const PickedPdfResult({
    required this.fileName,
    required this.extractedText,
    this.fileSizeBytes = 0,
  });

  final String fileName;
  final String extractedText;
  final int fileSizeBytes;
}

/// Picks a PDF CV file and extracts its text locally using Syncfusion PDF.
class PdfTextExtractorService {
  static const int _maxFileBytes = 10 * 1024 * 1024;
  static const int _minTextLength = 20;

  Future<PickedPdfResult?> pickAndExtractPdfText() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    final bytes = await _readValidatedBytes(file);
    final text = _extractTextFromBytes(bytes);

    return PickedPdfResult(
      fileName: file.name,
      extractedText: text,
      fileSizeBytes: bytes.length,
    );
  }

  Future<Uint8List> _readValidatedBytes(PlatformFile file) async {
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      try {
        bytes = await File(file.path!).readAsBytes();
      } catch (_) {
        throw const FormatException(
          'تعذر الوصول إلى ملف الـ PDF المختار. حاول اختياره مرة أخرى.',
        );
      }
    }

    if (bytes == null || bytes.isEmpty) {
      throw const FormatException(
        'تعذر قراءة ملف الـ PDF المختار. تأكد من أن الملف غير تالف.',
      );
    }
    if (bytes.length > _maxFileBytes) {
      throw const FormatException(
        'حجم الملف أكبر من 10 ميجابايت. اختر ملفًا أصغر.',
      );
    }
    return bytes;
  }

  String _extractTextFromBytes(Uint8List bytes) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final text = extractor.extractText().trim();

      if (text.isEmpty || text.length < _minTextLength) {
        throw const FormatException(
          'الملف لا يحتوي على نص قابل للاستخراج (قد يكون صورة ممسوحة ضوئيًا أو فارغًا). يرجى اختيار سيرة ذاتية بصيغة PDF نصية.',
        );
      }
      return text;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException(
        'تعذر استخراج النص من ملف الـ PDF. تأكد من أن الملف غير محمي بكلمة مرور وغير تالف.',
      );
    } finally {
      document?.dispose();
    }
  }
}

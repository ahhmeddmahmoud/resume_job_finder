import 'dart:ui';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models/cv_document.dart';
import '../models/cv_layout.dart';

/// Draws a CV as an A4 PDF whose text can be selected, searched and parsed.
List<int> buildCvPdf(CvDocument cv) {
  final document = PdfDocument();
  try {
    document.pageSettings
      ..size = PdfPageSize.a4
      ..setMargins(0);
    document.documentInformation
      ..title = _printable('${cv.name} - CV')
      ..author = _printable(cv.name);
    _CvPainter(document, CvLook.of(cv.template)).draw(cvBlocks(cv));
    return document.saveSync();
  } finally {
    document.dispose();
  }
}

class _CvPainter {
  _CvPainter(this._document, this._look) : _page = _document.pages.add();

  static const double _left = CvLook.marginX;
  static const double _width = CvLook.pageWidth - 2 * CvLook.marginX;
  static const double _bottom = CvLook.pageHeight - CvLook.marginY;

  final PdfDocument _document;
  final CvLook _look;
  final Map<CvBlockType, PdfFont> _fonts = {};
  PdfPage _page;
  double _y = CvLook.marginY;

  PdfGraphics get _graphics => _page.graphics;

  void draw(List<CvBlock> blocks) => blocks.forEach(_drawBlock);

  void _drawBlock(CvBlock block) {
    final style = _look.text[block.type]!;
    final font = _fonts[block.type] ??= PdfStandardFont(
      _look.isSerif ? PdfFontFamily.timesRoman : PdfFontFamily.helvetica,
      style.size,
      style: style.isBold ? PdfFontStyle.bold : PdfFontStyle.regular,
    );
    final isBullet = block.type == CvBlockType.bullet;
    final isHeading = block.type == CvBlockType.heading;
    final isCentered = _look.isCentered &&
        const {CvBlockType.name, CvBlockType.role, CvBlockType.contact}
            .contains(block.type);

    final dates = _printable(block.trailing);
    final datesFont = dates.isEmpty ? null : _datesFont(style.size);
    final datesWidth = datesFont?.measureString(dates).width ?? 0;
    final indent = isBullet ? CvLook.bulletIndent : 0.0;
    final width = _width - indent - (datesWidth > 0 ? datesWidth + 12 : 0);

    final text = _printable(block.text);
    final format = PdfStringFormat(
      alignment: isCentered ? PdfTextAlignment.center : PdfTextAlignment.left,
      lineSpacing: 2,
    );
    final height = font
        .measureString(
          text.isEmpty ? ' ' : text,
          layoutArea: Size(width, 0),
          format: format,
        )
        .height;

    _y += style.above;
    // A heading or a job title never stays alone at the end of a page.
    final keepWithNext =
        isHeading ? 60.0 : (block.type == CvBlockType.entry ? 34.0 : 0.0);
    if (_y + height + keepWithNext > _bottom) {
      _page = _document.pages.add();
      _y = CvLook.marginY;
    }

    if (isHeading && _look.hasShadedHeadings) {
      _graphics.drawRectangle(
        brush: PdfSolidBrush(_color(CvLook.shadeColor)),
        bounds: Rect.fromLTWH(_left, _y - 4, _width, height + 6),
      );
    }
    if (isBullet) {
      _graphics.drawEllipse(
        Rect.fromLTWH(_left + 3, _y + style.size * 0.45, 3, 3),
        brush: PdfSolidBrush(_color(style.color)),
      );
    }
    final inset = isHeading && _look.hasShadedHeadings ? 7.0 : indent;
    if (text.isNotEmpty) {
      _graphics.drawString(
        text,
        font,
        brush: PdfSolidBrush(_color(style.color)),
        bounds: Rect.fromLTWH(_left + inset, _y, width, 0),
        format: format,
      );
    }
    if (datesFont != null) {
      _graphics.drawString(
        dates,
        datesFont,
        brush: PdfSolidBrush(_color(CvLook.black)),
        bounds: Rect.fromLTWH(_left + _width - datesWidth, _y, 0, 0),
      );
    }
    _y += height;

    if (isHeading && _look.hasHeadingLines) {
      _y += 2;
      _drawLine(CvLook.black, 0.8);
    }
    if (block.type == CvBlockType.contact && _look.hasTopLine) {
      _y += 9;
      _drawLine(CvLook.brandColor, 2.4);
    }
  }

  PdfFont _datesFont(double size) => PdfStandardFont(
        _look.isSerif ? PdfFontFamily.timesRoman : PdfFontFamily.helvetica,
        size - 0.5,
      );

  void _drawLine(int color, double width) => _graphics.drawLine(
        PdfPen(_color(color), width: width),
        Offset(_left, _y),
        Offset(_left + _width, _y),
      );

  static PdfColor _color(int rgb) =>
      PdfColor(rgb >> 16 & 0xFF, rgb >> 8 & 0xFF, rgb & 0xFF);
}

const Map<String, String> _plainCharacters = {
  '\u2013': '-',
  '\u2014': '-',
  '\u2018': "'",
  '\u2019': "'",
  '\u201C': '"',
  '\u201D': '"',
  '\u2022': '-',
  '\u2026': '...',
  '\u00A0': ' ',
};

/// The standard PDF fonts only have Latin letters.
String _printable(String text) => text
    .split('')
    .map((char) => _plainCharacters[char] ?? char)
    .where((char) => char.codeUnits.every((unit) => unit <= 0xFF))
    .join();

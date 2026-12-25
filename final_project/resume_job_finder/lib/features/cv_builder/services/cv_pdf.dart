import 'dart:math' as math;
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
    final datesFont = dates.isEmpty ? null : _plainFont(style.size);
    final datesWidth = datesFont?.measureString(dates).width ?? 0;
    final indent = isBullet ? CvLook.bulletIndent : 0.0;
    final label = block.link.isEmpty ? '' : _printable(cvLinkLabel(block.link));
    final labelWidth = label.isEmpty
        ? 0.0
        : _plainFont(style.size).measureString(label).width + style.size + 8;
    final width =
        _width - indent - labelWidth - (datesWidth > 0 ? datesWidth + 12 : 0);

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
    if (label.isNotEmpty) {
      final titleWidth = math.min(font.measureString(text).width, width);
      _drawLink(block.link, label, _left + titleWidth + 8, style.size);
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

  /// The name of a site with a small arrow, both open [link].
  void _drawLink(String link, String label, double x, double size) {
    final font = _plainFont(size);
    final color = _color(CvLook.linkColor);
    final labelSize = font.measureString(label);
    _graphics.drawString(
      label,
      font,
      brush: PdfSolidBrush(color),
      bounds: Rect.fromLTWH(x, _y, 0, 0),
    );

    final arrow = size * 0.45;
    final left = x + labelSize.width + 3;
    final right = left + arrow;
    final top = _y + size * 0.35;
    final pen = PdfPen(color, width: 0.9);
    _graphics
      ..drawLine(pen, Offset(left, top + arrow), Offset(right, top))
      ..drawLine(pen, Offset(left + arrow * 0.25, top), Offset(right, top))
      ..drawLine(pen, Offset(right, top), Offset(right, top + arrow * 0.75));

    _page.annotations.add(
      PdfUriAnnotation(
        bounds: Rect.fromLTRB(x, _y, right, _y + labelSize.height),
        uri: cvLinkUrl(link),
      )..border = PdfAnnotationBorder(0),
    );
  }

  PdfFont _plainFont(double size) => PdfStandardFont(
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

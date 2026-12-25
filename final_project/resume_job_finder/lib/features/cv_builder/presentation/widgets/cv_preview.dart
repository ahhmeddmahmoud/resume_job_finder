import 'package:material_ui/material_ui.dart';

import '../../models/cv_document.dart';
import '../../models/cv_layout.dart';

/// Shows the CV as it will look on paper, scaled to the width of the screen.
class CvPreview extends StatelessWidget {
  const CvPreview({super.key, required this.cv});

  final CvDocument cv;

  @override
  Widget build(BuildContext context) {
    final look = CvLook.of(cv.template);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.fitWidth,
          child: Container(
            width: CvLook.pageWidth,
            constraints: const BoxConstraints(minHeight: CvLook.pageHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: CvLook.marginX,
              vertical: CvLook.marginY,
            ),
            // Paper is white in dark mode too.
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final block in cvBlocks(cv))
                  _BlockView(block: block, look: look),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BlockView extends StatelessWidget {
  const _BlockView({required this.block, required this.look});

  final CvBlock block;
  final CvLook look;

  static Color _color(int rgb) => Color(0xFF000000 | rgb);

  @override
  Widget build(BuildContext context) {
    final style = look.text[block.type]!;
    final textStyle = TextStyle(
      fontFamily: look.isSerif ? 'serif' : 'Roboto',
      fontFamilyFallback: [look.isSerif ? 'Times New Roman' : 'Helvetica'],
      fontSize: style.size,
      height: 1.3,
      letterSpacing: 0,
      color: _color(style.color),
      fontWeight: style.isBold ? FontWeight.w700 : FontWeight.w400,
    );
    final isCentered = look.isCentered &&
        const {CvBlockType.name, CvBlockType.role, CvBlockType.contact}
            .contains(block.type);

    Widget content = Text(
      block.text,
      textAlign: isCentered ? TextAlign.center : TextAlign.left,
      style: textStyle,
    );
    if (block.type == CvBlockType.entry) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: block.link.isEmpty
                ? content
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(child: content),
                      const SizedBox(width: 8),
                      Text(
                        cvLinkLabel(block.link),
                        style: textStyle.copyWith(
                          fontSize: style.size - 0.5,
                          fontWeight: FontWeight.w400,
                          color: _color(CvLook.linkColor),
                        ),
                      ),
                      Icon(
                        Icons.arrow_outward_rounded,
                        size: style.size + 1,
                        color: _color(CvLook.linkColor),
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 12),
          Text(
            block.trailing,
            style: textStyle.copyWith(
              fontSize: style.size - 0.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      );
    } else if (block.type == CvBlockType.bullet) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: CvLook.bulletIndent,
            child: Text('•', style: textStyle),
          ),
          Expanded(child: content),
        ],
      );
    }

    final isHeading = block.type == CvBlockType.heading;
    final isLastOfTop = block.type == CvBlockType.contact && look.hasTopLine;
    if (isHeading || isLastOfTop) {
      content = Container(
        padding: isLastOfTop
            ? const EdgeInsets.only(bottom: 9)
            : look.hasShadedHeadings
                ? const EdgeInsets.symmetric(horizontal: 7, vertical: 2)
                : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: isHeading && look.hasShadedHeadings
              ? _color(CvLook.shadeColor)
              : null,
          border: Border(
            bottom: isLastOfTop
                ? BorderSide(color: _color(CvLook.brandColor), width: 2.4)
                : isHeading && look.hasHeadingLines
                    ? BorderSide(color: _color(CvLook.black), width: 0.8)
                    : BorderSide.none,
          ),
        ),
        child: content,
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: style.above),
      child: content,
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/nyan_typography.dart';
import '../../../core/theme/theme_presets.dart';

/// The small print below the text: progress, chapter, page.
///
/// The room for it is part of the text layout and fixed (32 in EPUB, a bar of
/// 20 in TXT), so the line is kept tight and stops growing with the system
/// font size where it would no longer fit.
class ReaderFooterText extends StatelessWidget {
  const ReaderFooterText(
    this.text, {
    super.key,
    required this.canvas,
    this.textAlign = TextAlign.left,
  });

  final String text;
  final Color canvas;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        style: TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: NyanTypography.small,
          fontWeight: FontWeight.w400,
          height: 1.0,
          color: readerNyanTheme(canvas).textSecondary,
        ),
      );
}

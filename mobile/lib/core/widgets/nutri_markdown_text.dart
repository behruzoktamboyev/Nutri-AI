import 'package:flutter/material.dart';

/// Lightweight, dependency-free Markdown renderer supporting headings, bold,
/// italic, inline code, bullet lists, and numbered lists.
class NutriMarkdownText extends StatelessWidget {
  const NutriMarkdownText({
    super.key,
    required this.data,
    this.baseStyle,
    this.codeBackground,
    this.bulletColor,
  });

  final String data;
  final TextStyle? baseStyle;
  final Color? codeBackground;
  final Color? bulletColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = baseStyle ??
        theme.textTheme.bodyMedium?.copyWith(
          height: 1.45,
          color: theme.colorScheme.onSurface,
        ) ??
        const TextStyle(fontSize: 14, height: 1.45);
    final accentColor = bulletColor ?? theme.colorScheme.primary;
    final codeBg =
        codeBackground ?? theme.colorScheme.surfaceContainerHighest;

    final rawLines = data.replaceAll('\r\n', '\n').split('\n');
    final widgets = <Widget>[];

    for (var i = 0; i < rawLines.length; i++) {
      final trimmed = rawLines[i].trim();
      if (trimmed.isEmpty) {
        if (widgets.isNotEmpty) {
          widgets.add(const SizedBox(height: 6));
        }
        continue;
      }

      if (trimmed == '---' || trimmed == '***') {
        widgets.add(const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Divider(height: 1),
        ));
        continue;
      }

      // Headings (# / ## / ###)
      final headingMatch = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(trimmed);
      if (headingMatch != null) {
        final level = headingMatch.group(1)!.length;
        final title = headingMatch.group(2)!;
        final fontSize = (style.fontSize ?? 14) + (4 - level) * 1.5;
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 6, bottom: 3),
            child: RichText(
              text: TextSpan(
                style: style.copyWith(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                ),
                children: _parseInline(title, style.copyWith(fontSize: fontSize, fontWeight: FontWeight.w700), codeBg),
              ),
            ),
          ),
        );
        continue;
      }

      // Bullet list (- or *)
      final bulletMatch = RegExp(r'^[-*•]\s+(.*)$').firstMatch(trimmed);
      if (bulletMatch != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: style.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: style,
                      children: _parseInline(bulletMatch.group(1)!, style, codeBg),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Numbered list (1. ...)
      final numMatch = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(trimmed);
      if (numMatch != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${numMatch.group(1)} ',
                  style: style.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: style,
                      children: _parseInline(numMatch.group(2)!, style, codeBg),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Regular paragraph line
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: RichText(
            text: TextSpan(
              style: style,
              children: _parseInline(trimmed, style, codeBg),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  List<InlineSpan> _parseInline(
    String line,
    TextStyle base,
    Color codeBackground,
  ) {
    final spans = <InlineSpan>[];
    final tokenPattern = RegExp(
      r'(\*\*[^*]+\*\*|__[^_]+__|`[^`]+`|\*[^*]+\*)',
    );
    var cursor = 0;
    for (final match in tokenPattern.allMatches(line)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: line.substring(cursor, match.start), style: base));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') || token.startsWith('__')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('`')) {
        spans.add(
          TextSpan(
            text: ' ${token.substring(1, token.length - 1)} ',
            style: base.copyWith(
              fontFamily: 'monospace',
              fontSize: (base.fontSize ?? 14) - 1,
              backgroundColor: codeBackground,
            ),
          ),
        );
      } else if (token.startsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: base.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor), style: base));
    }
    return spans;
  }
}

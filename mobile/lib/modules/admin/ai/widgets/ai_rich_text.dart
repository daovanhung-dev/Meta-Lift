import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';

/// Hiển thị nội dung Markdown gọn nhẹ của Trợ lý AI (tiêu đề, đậm, nghiêng, mã, bullet, số tabular).
class AiRichText extends StatelessWidget {
  /// Tạo widget render Markdown thuần Flutter không cần thư viện ngoài.
  const AiRichText({
    required this.content,
    this.isStreaming = false,
    super.key,
  });

  final String content;
  final bool isStreaming;

  static final RegExp _inlinePattern = RegExp(
    r'(\*\*[^*]+\*\*|`[^`]+`|\*[^*\n]+\*)',
  );
  static final RegExp _numberedPattern = RegExp(r'^(\d+)\.\s+(.*)$');

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final baseStyle = theme.typography.subhead.tabular.copyWith(
      color: colors.label,
      height: 1.48,
    );
    final rawLines = content.split('\n');
    final widgets = <Widget>[];

    for (var i = 0; i < rawLines.length; i++) {
      final trimmed = rawLines[i].trim();
      final isLast = i == rawLines.length - 1;
      if (trimmed.isEmpty) {
        if (widgets.isNotEmpty) {
          widgets.add(const SizedBox(height: 6));
        }
        continue;
      }
      if (trimmed.startsWith('### ') || trimmed.startsWith('## ')) {
        final headingText = trimmed.replaceFirst(RegExp(r'^#{2,3}\s+'), '');
        if (widgets.isNotEmpty) {
          widgets.add(const SizedBox(height: 8));
        }
        widgets.add(
          Text.rich(
            TextSpan(
              children: _buildInlineSpans(
                headingText,
                theme.typography.footnoteEmphasized.tabular.copyWith(
                  color: colors.label,
                  height: 1.35,
                ),
                colors,
                appendCursor: isStreaming && isLast,
              ),
            ),
          ),
        );
        continue;
      }

      if (trimmed.startsWith('- ') ||
          trimmed.startsWith('• ') ||
          trimmed.startsWith('* ')) {
        final bulletBody = trimmed.substring(2).trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: _buildInlineSpans(
                        bulletBody,
                        baseStyle,
                        colors,
                        appendCursor: isStreaming && isLast,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final numMatch = _numberedPattern.firstMatch(trimmed);
      if (numMatch != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    '${numMatch.group(1)}.',
                    style: theme.typography.subheadEmphasized.tabular.copyWith(
                      color: colors.accent,
                      height: 1.48,
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: _buildInlineSpans(
                        numMatch.group(2) ?? '',
                        baseStyle,
                        colors,
                        appendCursor: isStreaming && isLast,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      widgets.add(
        Text.rich(
          TextSpan(
            children: _buildInlineSpans(
              trimmed,
              baseStyle,
              colors,
              appendCursor: isStreaming && isLast,
            ),
          ),
        ),
      );
    }

    if (widgets.isEmpty && isStreaming) {
      return Text('▍', style: baseStyle.copyWith(color: colors.accent));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  List<InlineSpan> _buildInlineSpans(
    String line,
    TextStyle baseStyle,
    MlColorTokens colors, {
    required bool appendCursor,
  }) {
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _inlinePattern.allMatches(line)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: line.substring(cursor, match.start), style: baseStyle),
        );
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: ' ${token.substring(1, token.length - 1)} ',
            style: baseStyle.copyWith(
              fontFamily: MlTypography.monoFontFamily,
              fontSize: 13,
              backgroundColor: colors.fillSecondary,
            ),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else {
        spans.add(TextSpan(text: token, style: baseStyle));
      }
      cursor = match.end;
    }
    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor), style: baseStyle));
    }
    if (appendCursor) {
      spans.add(
        TextSpan(
          text: ' ▍',
          style: baseStyle.copyWith(color: colors.accent),
        ),
      );
    }
    return spans;
  }
}

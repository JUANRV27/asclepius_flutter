import 'package:flutter/material.dart';

class MarkdownMessage extends StatelessWidget {
  final String content;

  const MarkdownMessage({super.key, required this.content});

  static final _inlinePattern = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|\*[^*]+\*|\[\d+\])');
  static final _tableSepPattern = RegExp(r'^\|?(\s*:?-{2,}:?\s*\|)+\s*:?-{2,}:?\s*\|?$');
  static final _headingPattern = RegExp(r'^(#{1,3})\s+(.+)$');
  static final _bulletPattern = RegExp(r'^[-*•]\s+');
  static final _orderedPattern = RegExp(r'^\d+\.\s+');

  List<InlineSpan> _buildInlineSpans(String text, TextStyle baseStyle) {
    final spans = <InlineSpan>[];
    var lastIndex = 0;

    for (final match in _inlinePattern.allMatches(text)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: text.substring(lastIndex, match.start), style: baseStyle));
      }

      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w700, color: const Color(0xFF112824)),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: baseStyle.copyWith(
              fontFamily: 'monospace',
              fontSize: 12,
              backgroundColor: const Color(0xFFEAEFEF),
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
      } else if (token.startsWith('[') && token.endsWith(']')) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F0EC),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                token,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF173F39),
                ),
              ),
            ),
          ),
        );
      }

      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      spans.add(TextSpan(text: text.substring(lastIndex), style: baseStyle));
    }

    return spans;
  }

  Widget _richText(String text, {TextStyle? style}) {
    final baseStyle = style ??
        const TextStyle(
          color: Color(0xFF172926),
          fontSize: 13,
          height: 1.4,
        );
    return Text.rich(TextSpan(children: _buildInlineSpans(text, baseStyle)));
  }

  bool _isTableSeparator(String line) {
    final trimmed = line.trim();
    return trimmed.contains('|') && _tableSepPattern.hasMatch(trimmed);
  }

  List<String> _parseTableRow(String line) {
    var trimmed = line.trim();
    if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
    if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
    return trimmed.split('|').map((c) => c.trim()).toList();
  }

  @override
  Widget build(BuildContext context) {
    final lines = content.replaceAll('\r\n', '\n').split('\n');
    final blocks = <Widget>[];
    var i = 0;

    while (i < lines.length) {
      final trimmed = lines[i].trim();
      if (trimmed.isEmpty) {
        i += 1;
        continue;
      }

      // Markdown table
      if (trimmed.contains('|') && i + 1 < lines.length && _isTableSeparator(lines[i + 1])) {
        final headers = _parseTableRow(lines[i]);
        i += 2;
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().contains('|') && lines[i].trim().isNotEmpty) {
          rows.add(_parseTableRow(lines[i]));
          i += 1;
        }

        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  border: TableBorder.all(color: const Color(0xFFDCE5E2)),
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(color: Color(0xFFEEF4F1)),
                      children: headers
                          .map(
                            (h) => Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: _richText(
                                h,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF173F39),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    ...rows.map(
                      (row) => TableRow(
                        decoration: const BoxDecoration(color: Colors.white),
                        children: List.generate(
                          headers.length,
                          (colIdx) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: _richText(
                                colIdx < row.length ? row[colIdx] : '',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF243733),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        continue;
      }

      // Headings
      final headingMatch = _headingPattern.firstMatch(trimmed);
      if (headingMatch != null) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 2),
            child: _richText(
              headingMatch.group(2)!,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF173F39),
              ),
            ),
          ),
        );
        i += 1;
        continue;
      }

      // Bullet list
      if (_bulletPattern.hasMatch(trimmed)) {
        final items = <String>[];
        while (i < lines.length && _bulletPattern.hasMatch(lines[i].trim())) {
          items.add(lines[i].trim().replaceFirst(_bulletPattern, ''));
          i += 1;
        }
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(fontSize: 13, color: Color(0xFF173F39))),
                          Expanded(child: _richText(item)),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        );
        continue;
      }

      // Numbered list
      if (_orderedPattern.hasMatch(trimmed)) {
        final items = <String>[];
        while (i < lines.length && _orderedPattern.hasMatch(lines[i].trim())) {
          items.add(lines[i].trim().replaceFirst(_orderedPattern, ''));
          i += 1;
        }
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: items.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.key + 1}. ',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF173F39),
                        ),
                      ),
                      Expanded(child: _richText(entry.value)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        );
        continue;
      }

      // Paragraph
      final paraLines = <String>[];
      while (i < lines.length) {
        final cur = lines[i].trim();
        if (cur.isEmpty ||
            _headingPattern.hasMatch(cur) ||
            _bulletPattern.hasMatch(cur) ||
            _orderedPattern.hasMatch(cur) ||
            (cur.contains('|') && i + 1 < lines.length && _isTableSeparator(lines[i + 1]))) {
          break;
        }
        paraLines.add(cur);
        i += 1;
      }

      blocks.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: _richText(paraLines.join(' ')),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }
}

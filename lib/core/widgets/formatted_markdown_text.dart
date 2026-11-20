import 'package:flutter/material.dart';

class FormattedMarkdownText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Color? color;
  final double fontSize;
  final double lineHeight;

  const FormattedMarkdownText({
    super.key,
    required this.text,
    this.style,
    this.color,
    this.fontSize = 13.0,
    this.lineHeight = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    final defaultStyle = TextStyle(
      fontSize: fontSize,
      height: lineHeight,
      color: color ?? Theme.of(context).textTheme.bodyMedium?.color ?? Colors.black87,
    ).merge(style);

    final lines = text.split('\n');
    final List<Widget> widgets = [];

    int i = 0;
    while (i < lines.length) {
      final rawLine = lines[i].trimRight();
      final line = rawLine.trim();

      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        i++;
        continue;
      }

      // Detect Markdown Table (lines starting with |)
      if (line.startsWith('|')) {
        final tableLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          tableLines.add(lines[i].trim());
          i++;
        }

        if (tableLines.length >= 2) {
          widgets.add(_buildStyledTable(tableLines, defaultStyle, context));
        } else {
          // Fallback if only 1 line
          for (var tLine in tableLines) {
            widgets.add(_buildParagraph(tLine, defaultStyle));
          }
        }
        continue;
      }

      // Check headings
      if (line.startsWith('### ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(
              _removeMarkdownSymbols(line.substring(4)),
              style: defaultStyle.copyWith(
                fontSize: fontSize + 2,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else if (line.startsWith('## ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 4),
            child: Text(
              _removeMarkdownSymbols(line.substring(3)),
              style: defaultStyle.copyWith(
                fontSize: fontSize + 4,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else if (line.startsWith('# ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 6),
            child: Text(
              _removeMarkdownSymbols(line.substring(2)),
              style: defaultStyle.copyWith(
                fontSize: fontSize + 6,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else if (line.startsWith('- ') || line.startsWith('* ')) {
        // Bullet list
        final bulletText = line.substring(2);
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: defaultStyle.copyWith(
                    fontWeight: FontWeight.bold,
                    color: defaultStyle.color,
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: _parseInlineMarkdown(bulletText, defaultStyle),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        // Regular paragraph or line
        widgets.add(_buildParagraph(rawLine, defaultStyle));
      }

      i++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  Widget _buildParagraph(String line, TextStyle defaultStyle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: _parseInlineMarkdown(line, defaultStyle),
      ),
    );
  }

  Widget _buildStyledTable(List<String> tableLines, TextStyle baseStyle, BuildContext context) {
    final List<List<String>> rowsData = [];

    for (var rawRow in tableLines) {
      // Skip markdown divider lines like |---|---|
      if (rawRow.contains('---') || rawRow.contains(':---')) continue;

      final cells = rawRow
          .split('|')
          .map((c) => c.trim())
          .where((c) => c.isNotEmpty)
          .toList();

      if (cells.isNotEmpty) {
        rowsData.add(cells);
      }
    }

    if (rowsData.isEmpty) return const SizedBox.shrink();

    final headers = rowsData.first;
    final dataRows = rowsData.length > 1 ? rowsData.sublist(1) : <List<String>>[];

    final primaryColor = Theme.of(context).primaryColor;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(primaryColor.withOpacity(0.08)),
            dataRowMinHeight: 38,
            dataRowMaxHeight: 60,
            columnSpacing: 20,
            horizontalMargin: 14,
            headingRowHeight: 42,
            columns: headers.map((h) {
              return DataColumn(
                label: RichText(
                  text: _parseInlineMarkdown(
                    h,
                    baseStyle.copyWith(
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                      fontSize: fontSize,
                    ),
                  ),
                ),
              );
            }).toList(),
            rows: List.generate(dataRows.length, (rowIndex) {
              final row = dataRows[rowIndex];
              final isEven = rowIndex % 2 == 0;

              return DataRow(
                color: MaterialStateProperty.all(
                  isEven ? Colors.white : primaryColor.withOpacity(0.02),
                ),
                cells: List.generate(headers.length, (colIndex) {
                  final cellValue = colIndex < row.length ? row[colIndex] : '';
                  return DataCell(
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: RichText(
                        text: _parseInlineMarkdown(cellValue, baseStyle),
                      ),
                    ),
                  );
                }),
              );
            }),
          ),
        ),
      ),
    );
  }

  static String _removeMarkdownSymbols(String input) {
    return input.replaceAll('**', '').replaceAll('*', '').replaceAll('`', '');
  }

  static TextSpan _parseInlineMarkdown(String text, TextStyle baseStyle) {
    final List<InlineSpan> spans = [];
    final RegExp regExp = RegExp(r'(\*\*.*?\*\*|\*.*?\*|`.*?`)');
    int lastMatchEnd = 0;

    for (final Match match in regExp.allMatches(text)) {
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, match.start),
          style: baseStyle,
        ));
      }

      final String matchedText = match.group(0)!;
      if (matchedText.startsWith('**') && matchedText.endsWith('**')) {
        final content = matchedText.substring(2, matchedText.length - 2);
        spans.add(TextSpan(
          text: content,
          style: baseStyle.copyWith(fontWeight: FontWeight.bold),
        ));
      } else if (matchedText.startsWith('*') && matchedText.endsWith('*')) {
        final content = matchedText.substring(1, matchedText.length - 1);
        spans.add(TextSpan(
          text: content,
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ));
      } else if (matchedText.startsWith('`') && matchedText.endsWith('`')) {
        final content = matchedText.substring(1, matchedText.length - 1);
        spans.add(TextSpan(
          text: content,
          style: baseStyle.copyWith(
            fontFamily: 'monospace',
            backgroundColor: Colors.black12,
          ),
        ));
      }

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: baseStyle,
      ));
    }

    return TextSpan(children: spans);
  }
}

import 'package:html/parser.dart' as html_parser;

/// Turns HTML from the admin's rich-text editor into plain text.
///
/// `<br>` and paragraph ends become line breaks, tags are dropped and every
/// character entity (`&mdash;`, `&laquo;`, `&#8212;`, …) is decoded, so the
/// app never shows raw codes like `&mdash;`.
String htmlToPlainText(String html, {String paragraphBreak = '\n\n'}) {
  final withBreaks = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '$paragraphBreak</p>');
  final text = html_parser.parseFragment(withBreaks).text ?? '';
  return text
      .replaceAll(' ', ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

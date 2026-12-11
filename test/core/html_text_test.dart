import 'package:flutter_test/flutter_test.dart';
import 'package:jaidem/core/utils/helpers/html_text.dart';

void main() {
  test('decodes dashes and other entities from the rich-text editor', () {
    expect(
      htmlToPlainText('<p>Жайдем &mdash; жаштар, 2024&ndash;2025 &laquo;Бизнес&raquo;&nbsp;&amp; &#8212;</p>'),
      'Жайдем — жаштар, 2024–2025 «Бизнес» & —',
    );
  });

  test('keeps line and paragraph breaks', () {
    expect(htmlToPlainText('<p>Бир<br>эки</p><p>үч</p>'), 'Бир\nэки\n\nүч');
    expect(htmlToPlainText('<p>a</p><p>b</p>', paragraphBreak: '\n'), 'a\nb');
  });

  test('leaves plain text alone', () {
    expect(htmlToPlainText('  a < b, c > d  '), 'a < b, c > d');
  });
}

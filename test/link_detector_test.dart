import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/utils/link_detector.dart';

void main() {
  test('detects links in text order and trims trailing punctuation', () {
    final links = LinkDetector.findLinks(
      'See https://example.com, and https://example.com/a_(b).',
    );

    expect(links.map((link) => link.url), [
      'https://example.com',
      'https://example.com/a_(b)',
    ]);
    expect(links[0].start, 4);
    expect(links[0].end, 4 + 'https://example.com'.length);
  });

  test('ignores invalid urls', () {
    expect(LinkDetector.findLinks('not a link'), isEmpty);
    expect(LinkDetector.findLinks('ftp://example.com'), isEmpty);
  });

  test('finds the link at an offset', () {
    const text = 'see https://example.com now';
    final link = LinkDetector.linkAt(text, 10);

    expect(link?.url, 'https://example.com');
    expect(LinkDetector.linkAt(text, 0), isNull);
    expect(LinkDetector.linkAt(text, text.length - 1), isNull);
  });
}

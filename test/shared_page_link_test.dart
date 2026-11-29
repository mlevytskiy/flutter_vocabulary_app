import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/clone/shared_page_link.dart';

void main() {
  const host = 'https://vocab-photo-api.vocabphotoapi.workers.dev';
  String? parse(Object? v) => sharedPageIdFromLink(v, baseUrl: host);

  test('every accepted form returns the same id', () {
    const forms = [
      '$host/s/abc-123',
      '$host/s/abc-123/',
      '$host/s/abc-123?x=1',
      '$host/s/abc-123#top',
      'HTTPS://VOCAB-PHOTO-API.VOCABPHOTOAPI.WORKERS.DEV/s/abc-123',
      '  $host/s/abc-123  ',
      'vocabapp://open/s/abc-123',
      'vocabapp://open/s/abc-123/',
      'VOCABAPP://open/s/abc-123?a=b',
    ];
    for (final f in forms) {
      expect(parse(f), 'abc-123', reason: f);
      expect(parse(Uri.parse(f.trim())), 'abc-123', reason: f);
    }
  });

  test('anything else returns null', () {
    final bad = [
      'https://evil.example.com/s/abc',
      'http://vocab-photo-api.vocabphotoapi.workers.dev/s/abc',
      'https://vocab-photo-api.vocabphotoapi.workers.dev.evil.com/s/abc',
      '$host/x/abc',
      '$host/s/',
      '$host/s/abc/changes',
      '$host/s/${'a' * 65}',
      '$host/s/ab_c',
      '$host/s/ab%20c',
      'vocabapp://other/s/abc',
      'vocabapp://open/x/abc',
      'hello world',
      '',
      null,
      42,
    ];
    for (final b in bad) {
      expect(parse(b), isNull, reason: '$b');
    }
    expect(parse('$host/s/${'a' * 64}'), 'a' * 64);
  });
}

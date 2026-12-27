import 'package:aswani/shared/widgets/place_photo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, Object> record(String name, String id) => {
    'names': [name],
    'author': 'Photographer',
    'license': 'CC BY 4.0',
    'url': 'https://example.org/$id',
    'source': 'https://example.org/source',
  };

  test('matches bilingual titles, rejects partial and ambiguous names', () {
    final catalog = PhotoCatalog([
      record('Kitchener’s Island', 'one'),
      record('جزيرة الفنتين', 'two'),
      record('Museum', 'a'),
      record('museum', 'b'),
    ], false);
    expect(catalog.match("Kitchener's island")?.url, endsWith('one'));
    expect(catalog.match('جَزيرة الفنتين')?.url, endsWith('two'));
    expect(catalog.match('island'), isNull);
    expect(catalog.match('Museum'), isNull);
    expect(catalog.match('unknown'), isNull);
  });
}

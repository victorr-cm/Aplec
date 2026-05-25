import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/utils/category_utils.dart';

void main() {
  group('translateCategoryName', () {
    test('translates known names to English', () {
      expect(translateCategoryName('música', 'en'), 'Music');
      expect(translateCategoryName('teatre', 'en'), 'Theatre');
      expect(translateCategoryName('dansa', 'en'), 'Dance');
      expect(translateCategoryName('cinema', 'en'), 'Cinema');
      expect(translateCategoryName('exposicions', 'en'), 'Exhibitions');
      expect(translateCategoryName('museus', 'en'), 'Museums');
      expect(translateCategoryName('literatura', 'en'), 'Literature');
      expect(translateCategoryName('tradicions', 'en'), 'Traditions');
      expect(translateCategoryName('infantil', 'en'), "Children's");
      expect(translateCategoryName('gastronomia', 'en'), 'Gastronomy');
      expect(translateCategoryName('esports', 'en'), 'Sports');
      expect(translateCategoryName('natura', 'en'), 'Nature');
      expect(translateCategoryName('altres', 'en'), 'Other');
    });

    test('translates known names to Spanish', () {
      expect(translateCategoryName('música', 'es'), 'Música');
      expect(translateCategoryName('teatre', 'es'), 'Teatro');
      expect(translateCategoryName('esports', 'es'), 'Deportes');
      expect(translateCategoryName('natura', 'es'), 'Naturaleza');
      expect(translateCategoryName('gastronomia', 'es'), 'Gastronomía');
    });

    test('returns Catalan for ca locale', () {
      expect(translateCategoryName('música', 'ca'), 'Música');
      expect(translateCategoryName('teatre', 'ca'), 'Teatre');
      expect(translateCategoryName('dansa', 'ca'), 'Dansa');
    });

    test('unknown name falls back to the original string', () {
      expect(translateCategoryName('nova_categoria', 'en'), 'nova_categoria');
      expect(translateCategoryName('unknown', 'ca'), 'unknown');
    });

    test('is case-insensitive', () {
      expect(translateCategoryName('Música', 'en'), 'Music');
      expect(translateCategoryName('TEATRE', 'en'), 'Theatre');
      expect(translateCategoryName('Esports', 'es'), 'Deportes');
    });

    test('handles unaccented musica variant from API', () {
      expect(translateCategoryName('musica', 'en'), 'Music');
      expect(translateCategoryName('musica', 'es'), 'Música');
    });
  });
}

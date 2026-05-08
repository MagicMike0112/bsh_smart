import 'package:flutter_test/flutter_test.dart';
import 'package:smart_food_home/services/shopping_category_classifier.dart';

void main() {
  group('Chinese fallback keyword readiness', () {
    test('normalize keeps meaningful chinese food tokens', () {
      final n1 = ShoppingCategoryTextPreprocessor.normalizeName('新鲜 苹果');
      final n2 = ShoppingCategoryTextPreprocessor.normalizeName('鸡胸肉');
      final n3 = ShoppingCategoryTextPreprocessor.normalizeName('牛奶 1L');
      expect(n1.contains('苹果'), isTrue);
      expect(n2.contains('鸡胸肉') || n2.contains('鸡肉'), isTrue);
      expect(n3.contains('牛奶'), isTrue);
    });
  });
}

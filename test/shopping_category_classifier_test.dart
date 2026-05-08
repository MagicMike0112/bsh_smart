import 'package:flutter_test/flutter_test.dart';
import 'package:smart_food_home/services/shopping_category_classifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ShoppingCategoryTextPreprocessor', () {
    test('normalizes english words and strips punctuation/noise', () {
      final value = ShoppingCategoryTextPreprocessor.normalizeName(
        'Organic Milk 2L (Low Fat)',
      );
      expect(value, 'milk 2l');
    });

    test('supports chinese punctuation and words', () {
      final value = ShoppingCategoryTextPreprocessor.normalizeName(
        '新鲜 苹果，500g！',
      );
      expect(value, '苹果 500g');
    });

    test('supports german umlauts', () {
      final value = ShoppingCategoryTextPreprocessor.normalizeName(
        'Frische Käse 250g',
      );
      expect(value, 'frische käse 250g');
    });

    test('tokenizes chinese chars for model input', () {
      final tokens = ShoppingCategoryTextPreprocessor.tokenizeForModel('苹果 牛奶');
      expect(tokens, ['苹果', '苹', '果', '牛奶', '牛', '奶']);
    });
  });

  group('ShoppingCategoryClassifier', () {
    test('returns null safely when model cannot be initialized', () async {
      final classifier = ShoppingCategoryClassifier(
        modelPath: 'assets/ml/non_existing_model.tflite',
        vocabPath: 'assets/ml/non_existing_vocab.json',
      );
      final result = await classifier.predict('milk');
      expect(result, isNull);
    });
  });
}
